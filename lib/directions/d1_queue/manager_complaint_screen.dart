// اتجاه ١ — شكوى واحدة: إيه المشكلة، على أنهي طلب، والرد بيقول إيه.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_labels.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerComplaintScreen extends ConsumerStatefulWidget {
  const D1ManagerComplaintScreen({super.key, this.complaintId = ''});

  final String complaintId;

  @override
  ConsumerState<D1ManagerComplaintScreen> createState() =>
      _D1ManagerComplaintScreenState();
}

class _D1ManagerComplaintScreenState
    extends ConsumerState<D1ManagerComplaintScreen> {
  /// الشكوى بتتحرك بحالة واحدة بس في المرة — مفيش دوس مزدوج.
  bool _busy = false;

  /// ملاحظة إلزامية لما الشكوى تتحل (القاعدة بترفض من غير ملاحظة).
  Future<String?> _askNote(String title, String hint) async {
    final controller = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 1,
          maxLines: 3,
          decoration: InputDecoration(hintText: hint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('تم'),
          ),
        ],
      ),
    );
    return note;
  }

  Future<void> _setStatus(String id, String status, {String? note}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await staffUpdateComplaint(
        complaintId: id,
        status: status,
        note: note,
      );
      ref.invalidate(employeeComplaintsProvider);
      if (mounted) {
        staffToast(context, 'حالة الشكوى اتغيرت', kind: StaffToastKind.ok);
      }
    } catch (e) {
      if (mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resolve(String id) async {
    final note = await _askNote(
        'الشكوى اتحلت', 'اكتب اللي اتعمل — الملاحظة إجبارية');
    if (note == null || note.isEmpty) return;
    await _setStatus(id, 'resolved', note: note);
  }

  Future<void> _close(String id) async {
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('اقفل الشكوى'),
        content: const Text(
            'القفل من غير تأكيد العميل مسموح بعد ٣ أيام من آخر رد للفريق، '
            'وبيتسجل «اتقفلت من غير تأكيد». لو العميل أكد الحل، سجّلها '
            '«اتحلت» الأول.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('اقفلها'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _setStatus(id, 'closed');
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(employeeComplaintsProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'شكوى', subtitle: 'التفاصيل والرد'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(employeeComplaintsProvider),
        ),
        data: (rows) {
          if (rows.isEmpty) {
            return const D1Empty(title: 'مفيش شكاوى', message: 'مفيش شكاوى مفتوحة.');
          }
          final c = rows.firstWhere(
            (r) => '${r['id']}' == widget.complaintId,
            orElse: () => rows.first,
          );
          final complaintId = '${c['id']}';
          final status = '${c['status'] ?? ''}';
          final photos = (c['photo_paths'] as List?) ?? const [];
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
                            complaintKindAr('${c['kind'] ?? ''}'),
                            style: StaffText.of(context)
                                .s(16, FontWeight.w700, AppColors.heading),
                          ),
                          const SizedBox(height: 8),
                          D1Row(
                              label: 'الطلب',
                              value: '${c['order_number'] ?? '—'}',
                              ltr: true),
                          D1Row(
                              label: 'التاريخ',
                              value: formatDateArOr('${c['created_at'] ?? ''}')),
                          D1Row(
                              label: 'الحالة',
                              value: d1StatusAr('${c['status'] ?? ''}')),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    const D1SectionTitle(title: 'الشكوى', hint: 'كلام العميل'),
                    D1Card(
                      child: Text(
                        '${c['description'] ?? ''}'.trim().isEmpty
                            ? 'العميل مكتبش وصف — الصور هي اللي بتوضح.'
                            : '${c['description']}',
                        style: StaffText.of(context)
                            .s(13, FontWeight.w400, AppColors.staffQuietText),
                      ),
                    ),
                    if (photos.isNotEmpty) ...[
                      const SizedBox(height: D1.gap),
                      const D1SectionTitle(
                          title: 'صور الشكوى', hint: 'اللي العميل رفعها'),
                      D1PhotoStrip(
                        paths: [for (final p in photos) '$p'],
                        onTap: (i) => staffToast(
                            context, 'بتفتح صورة ${formatNumberAr(i + 1)}',
                            kind: StaffToastKind.info),
                      ),
                    ],
                    const SizedBox(height: D1.gap),
                    const D1SectionTitle(
                        title: 'حالة الشكوى', hint: 'الخطوة اللي بعدها'),
                    D1Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            d1StatusAr(status),
                            style: StaffText.of(context)
                                .s(13, FontWeight.w600, AppColors.heading),
                          ),
                          const SizedBox(height: 8),
                          D1RunButton(
                            label: 'جاري العمل عليها',
                            filled: false,
                            done: 'الشكوى بقت جاري العمل عليها',
                            enabled: !_busy && status != 'in_progress',
                            run: () => _setStatus(complaintId, 'in_progress'),
                          ),
                          const SizedBox(height: 8),
                          D1RunButton(
                            label: 'اتحلت',
                            filled: true,
                            done: 'الشكوى اتحلت',
                            enabled: !_busy && status != 'resolved',
                            run: () => _resolve(complaintId),
                          ),
                          const SizedBox(height: 8),
                          D1RunButton(
                            label: 'اقفلها',
                            filled: false,
                            done: 'الشكوى اتقفلت',
                            enabled: !_busy && status != 'closed',
                            run: () => _close(complaintId),
                          ),
                        ],
                      ),
                    ),
                    if ('${c['staff_note'] ?? ''}'.trim().isNotEmpty) ...[
                      const SizedBox(height: D1.gap),
                      const D1SectionTitle(title: 'ملاحظة الفريق', hint: 'اتكتبت قبل كده'),
                      D1Card(
                        child: Text(
                          '${c['staff_note']}',
                          style: StaffText.of(context)
                              .s(13, FontWeight.w400, AppColors.staffQuietText),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
