// اتجاه ١ — حجز واحد: مين، إمتى، فين، ومستني إيه مني.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/auth/staff_session.dart';
import '../../presentation/staff/manager/manager_followup_repository.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerBookingDetailScreen extends ConsumerWidget {
  const D1ManagerBookingDetailScreen({super.key, this.bookingId = ''});

  final String bookingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerBookingsProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'حجز', subtitle: 'التفاصيل والموعد'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(managerBookingsProvider),
        ),
        data: (rows) {
          if (rows.isEmpty) {
            return const D1Empty(title: 'مفيش حجوزات', message: 'مفيش مواعيد متسجلة.');
          }
          final b = rows.firstWhere(
            (r) => '${r['id']}' == bookingId,
            orElse: () => rows.first,
          );
          final at = DateTime.tryParse('${b['scheduled_at'] ?? ''}');
          final kind = '${b['kind'] ?? ''}';
          final isInspection = kind == 'inspection';
          final done = '${b['status'] ?? ''}' == 'done';
          // الأزرار مربوطة بالصلاحيات: اللي مش من حقه الفعل مايشوفهوش.
          final session = staffSessionNow(ref);
          final canConfirm = session?.can('confirm_booking') ?? false;
          final canCancel = session?.can('cancel_booking') ?? false;
          final canComplete = session?.can('complete_booking') ?? false;
          final address = '${b['address_ar'] ?? ''}'.trim();
          final customerNote = '${b['note'] ?? ''}'.trim();
          final staffNote = '${b['staff_note'] ?? ''}'.trim();
          final outcome = '${b['outcome_note'] ?? ''}'.trim();
          final needsInspection = b['needs_inspection'] == true;
          final inspectionNote = '${b['inspection_note'] ?? ''}'.trim();
          // الميعاد اللي الموظف اقترحه على العميل، مستني رد.
          final proposedDate = '${b['proposed_date'] ?? ''}'.trim();
          final proposedTime = '${b['proposed_time'] ?? ''}'.trim();
          final proposalPending =
              isInspection && proposedDate.isNotEmpty && !_closedStatus('${b['status'] ?? ''}');
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  children: [
                    D1Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${b['customer_name'] ?? 'عميل'}',
                            style: StaffText.of(context)
                                .s(16, FontWeight.w700, AppColors.heading),
                          ),
                          const SizedBox(height: 8),
                          D1Row(label: 'النوع', value: d1BookingKindAr(kind)),
                          D1Row(
                            label: 'الموعد',
                            value: at == null
                                ? '—'
                                : '${formatDateAr(at.toIso8601String())} · ${formatTimeAr(at.toIso8601String())}',
                          ),
                          D1Row(label: 'الطلب', value: '${b['order_number'] ?? '—'}'),
                          D1Row(label: 'الحالة', value: d1StatusAr('${b['status'] ?? ''}')),
                          if (address.isNotEmpty)
                            D1Row(label: 'العنوان', value: address),
                          if (customerNote.isNotEmpty)
                            D1Row(label: 'ملاحظة العميل', value: customerNote),
                          if (staffNote.isNotEmpty)
                            D1Row(label: 'ملاحظة الورشة', value: staffNote),
                          if (proposalPending)
                            D1Row(
                              label: 'ميعاد مقترح',
                              value: proposedTime.isEmpty
                                  ? proposedDate
                                  : '$proposedDate · $proposedTime',
                              strong: true,
                            ),
                          if (isInspection && outcome.isNotEmpty)
                            D1Row(label: 'نتيجة المعاينة', value: outcome, strong: true),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    // ليه الطلب مستني: الطلب محتاج معاينة والسبب مكتوب.
                    if (isInspection && (needsInspection || inspectionNote.isNotEmpty)) ...[
                      const D1SectionTitle(title: 'الطلب', hint: 'ليه مستني'),
                      D1Card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            D1Row(
                              label: 'محتاج معاينة',
                              value: needsInspection ? 'أيوه' : 'لأ',
                              strong: needsInspection,
                            ),
                            if (inspectionNote.isNotEmpty)
                              D1Row(label: 'السبب', value: inspectionNote),
                          ],
                        ),
                      ),
                      const SizedBox(height: D1.gap),
                    ],
                    const D1SectionTitle(title: 'قبل الموعد', hint: 'اللي لازم يتأكد'),
                    D1Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          _Check(text: 'الفريق عارف العنوان'),
                          _Check(text: 'العميل أكّد الميعاد'),
                          _Check(text: 'العدد والأدوات اتظبطوا'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                decoration: const BoxDecoration(
                  color: AppColors.staffCard,
                  border: Border(top: BorderSide(color: AppColors.staffBorder)),
                ),
                padding: const EdgeInsets.fromLTRB(D1.gutter, 10, D1.gutter, 12),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // اقتراح ميعاد: العميل هو اللي بيوافق أو يقترح غيره،
                      // والاقتراح بيظهر له في التطبيق.
                      if (isInspection &&
                          canComplete &&
                          !_closedStatus(b['status'])) ...[
                        SizedBox(
                          width: double.infinity,
                          child: D1RunButton(
                            label: proposalPending
                                ? 'اقترح ميعاد تاني'
                                : 'اقترح ميعاد للمعاينة',
                            filled: false,
                            done: 'الميعاد اتبعت للعميل',
                            run: () async {
                              final now = DateTime.now();
                              final date = await showDatePicker(
                                context: context,
                                initialDate: now.add(const Duration(days: 1)),
                                firstDate: now,
                                lastDate: now.add(const Duration(days: 60)),
                                helpText: 'ميعاد المعاينة',
                              );
                              if (date == null) return;
                              if (!context.mounted) return;
                              final time = await showTimePicker(
                                context: context,
                                initialTime: const TimeOfDay(hour: 10, minute: 0),
                                helpText: 'الساعة كام؟',
                              );
                              if (time == null) return;
                              await staffProposeInspectionTime(
                                bookingId: '${b['id'] ?? ''}',
                                date: date,
                                hour: time.hour,
                                minute: time.minute,
                              );
                              ref.invalidate(managerBookingsProvider);
                            },
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      // المعاينة ليها فعلها: «خلصت» هو اللي بيقفل الطلب،
                      // وهو اللي مش موجود في التطبيق قبل كده.
                      if (isInspection && !_closedStatus(b['status'])) ...[
                        SizedBox(
                          width: double.infinity,
                          child: D1RunButton(
                            label: 'سجّل نتيجة المعاينة',
                            done: 'المعاينة اتسجلت',
                            run: () async {
                              final notes = await _askOutcomeNotes(context);
                              if (notes == null) return;
                              await staffCompleteInspection(
                                bookingId: '${b['id'] ?? ''}',
                                notes: notes,
                              );
                              ref.invalidate(managerBookingsProvider);
                            },
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      Row(
                        children: [
                          // الأساسي (تأكيد) يمين، والإلغاء شمال. والحجز الملغي
                          // أو اللي خلص مفيش فيه أزرار، والمؤكد مفيش فيه تأكيد تاني.
                          // أي حجز غير المعاينة بيتقفل من هنا — عشان مايفضلش
                          // «مؤكد» للأبد بعد ما يتنفذ.
                          if (!isInspection &&
                              canComplete &&
                              !_closedStatus(b['status'])) ...[
                            Expanded(
                              child: D1RunButton(
                                label: 'خلص',
                                done: 'الحجز اتقفل',
                                filled: true,
                                run: () async {
                                  final notes = await _askOutcomeNotes(context);
                                  if (notes == null) return;
                                  await staffCompleteBooking(
                                    bookingId: '${b['id'] ?? ''}',
                                    notes: notes,
                                  );
                                  ref.invalidate(managerBookingsProvider);
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          if (canConfirm &&
                              b['status'] != 'confirmed' &&
                              !_closedStatus(b['status']))
                            Expanded(
                              child: D1RunButton(
                                label: 'أكّد الحجز',
                                done: 'الحجز اتأكد',
                                filled: !isInspection,
                                run: () async {
                                  await staffConfirmBooking(
                                    bookingId: '${b['id'] ?? ''}',
                                    confirm: true,
                                  );
                                  ref.invalidate(managerBookingsProvider);
                                },
                              ),
                            ),
                          if (b['status'] != 'confirmed' &&
                              !_closedStatus(b['status']) &&
                              !_closedStatus(b['status']))
                            const SizedBox(width: 8),
                          if (canCancel && !_closedStatus(b['status']))
                            Expanded(
                              child: D1RunButton(
                                label: 'ألغي الحجز',
                                filled: false,
                                done: 'الحجز اتلغى',
                                run: () async {
                                  await staffConfirmBooking(
                                    bookingId: '${b['id'] ?? ''}',
                                    confirm: false,
                                  );
                                  ref.invalidate(managerBookingsProvider);
                                },
                              ),
                            ),
                        ],
                      ),
                      if (isInspection && done && outcome.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'اتسجلت: $outcome',
                          style: StaffText.of(context)
                              .s(11.5, FontWeight.w400, AppColors.staffQuietText),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// نتيجة الزيارة — اختيارية، والعميل بيشوفها. رجوع بـnull معناه المستخدم قفل.
  static Future<String?> _askOutcomeNotes(BuildContext context) async {
    final controller = TextEditingController();
    final notes = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('نتيجة المعاينة'),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(
            hintText: 'اللي اتشاف في المكان — العميل هيشوفه',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('إلغاء'),
          ),
          // الملاحظة مش إجبارية في القاعدة، بس الزرار مش بيتداس من غير كلمة
          // عشان «تمت» تتحفظ ومعاها سببها.
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('تمت المعاينة'),
          ),
        ],
      ),
    );
    return notes;
  }
}

class _Check extends StatelessWidget {
  const _Check({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(Icons.check_circle_outline, size: 16, color: AppColors.staffOkText),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: StaffText.of(context).s(13, FontWeight.w400, AppColors.heading),
            ),
          ),
        ],
      ),
    );
  }
}

/// الحالتين اللي مفيش بعدهم إجراء: خلص أو اتلغى.
bool _closedStatus(dynamic status) =>
    status == 'done' || status == 'cancelled';
