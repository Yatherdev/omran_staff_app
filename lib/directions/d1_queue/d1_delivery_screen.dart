// اتجاه ١ — التسليم: قايمة تحقق قبل التسليم، وتصوير التسليم، وقرار الرصيد الناقص.
//
// staff_record_delivery بتطلب: الطلب «جاهز للتسليم»، وصورة واحدة على مرحلة
// `handover`، ومدة ضمان من ٦ شهور لـ٥ سنين. الشاشة دي بتنفّذ التلاتة:
// تصوير + ملاحظة المرحلة (create_order_stage) وبعدها التسليم نفسه.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/manager/manager_more_repository.dart';
import '../../presentation/staff/production/production_repository.dart';
import '../../presentation/staff/staff_controls.dart';
import '../../presentation/staff/staff_photo_upload.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_retry.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1DeliveryScreen extends ConsumerStatefulWidget {
  const D1DeliveryScreen({super.key, required this.orderId});

  final String orderId;

  @override
  ConsumerState<D1DeliveryScreen> createState() => _D1DeliveryScreenState();
}

class _D1DeliveryScreenState extends ConsumerState<D1DeliveryScreen> {
  bool _busy = false;

  /// مدة الضمان اللي الموظف اختارها — إجبارية قبل أي تسليم.
  /// null = لسه ما اختارش (والافتراضي بييجي من العقد).
  int? _warranty;

  String get _today {
    final d = DateTime.now();
    return '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }

  /// تسجيل التسليم نفسه. لو فيه رصيد ناقص، طلب مراجعة المدير بيتبعت في نفس
  /// اللحظة — مش زرار منفصل، عشان المراجعة ما تنسيش.
  Future<void> _record(int? warrantyMonths, {double remaining = 0}) async {
    setState(() => _busy = true);
    try {
      final deliveryId =
          await staffRecordDelivery(widget.orderId, warrantyMonths: warrantyMonths);
      ref.invalidate(orderFlowProvider(widget.orderId));
      ref.invalidate(employeeOrderDetailProvider(widget.orderId));
      ref.invalidate(orderPhotoCountProvider(widget.orderId));

      var reviewSent = false;
      if (remaining > 0) {
        reviewSent = await _requestReview(deliveryId, remaining);
      }
      if (mounted) {
        staffToast(
            context,
            reviewSent
                ? 'التسليم اتسجل، وطلب المراجعة اتبعت للمدير'
                : 'التسليم اتسجل',
            kind: StaffToastKind.ok);
      }
    } catch (e) {
      // إعادة المحاولة بتعيد تسجيل التسليم بنفس بياناته؛ القاعدة بترفض
      // التكرار بـalready_recorded لو التسليم كان اتسجل فعلًا.
      ref.read(pendingWriteProvider.notifier).set((
        label: 'تسجيل تسليم',
        run: () => staffRecordDelivery(widget.orderId,
            warrantyMonths: warrantyMonths),
      ));
      if (mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// طلب مراجعة المدير للرصيد الناقص — بياخد الإذن والسبب من الموظف.
  Future<bool> _requestReview(String? deliveryId, double remaining) async {
    if (deliveryId == null || deliveryId.isEmpty) return false;
    final managers = <Map<String, dynamic>>[
      for (final m in ref.read(managerStaffProvider).valueOrNull ??
          const <Map<String, dynamic>>[])
        if ((m['roles'] as List? ?? const [])
            .any((r) => r == 'owner' || r == 'management'))
          m,
    ];
    if (managers.isEmpty) {
      if (mounted) {
        staffToast(context, 'مفيش مدير متاح للمراجعة — كلّم المدير',
            kind: StaffToastKind.error);
      }
      return false;
    }
    if (!mounted) return false;
    final answer = await showModalBottomSheet<(String, String)>(
      context: context,
      isScrollControlled: true,
      builder: (_) => D1UnpaidReviewSheet(managers: managers, outstanding: remaining),
    );
    if (answer == null) return false;
    await staffRequestDeliveryReview(
      deliveryId: deliveryId,
      outstanding: remaining,
      authoriserId: answer.$1,
      reason: answer.$2,
    );
    return true;
  }

  /// تصوير التسليم + ملاحظة المرحلة، وبعدها التسليم.
  Future<void> _captureAndRecord(int? warrantyMonths, {double remaining = 0}) async {
    setState(() => _busy = true);
    try {
      final path = await StaffPhotoUpload.pickAndUpload(
        bucket: 'order-stage-photos',
        folder: widget.orderId,
      );
      if (path == null) return;
      if (!mounted) return;
      final note = await _askNote();
      if (note == null || note.trim().isEmpty) return;

      await createOrderStage(
        requestId: widget.orderId,
        stageKey: 'handover',
        happenedOn: _today,
        noteAr: note.trim(),
        storagePaths: [path],
      );
      ref.invalidate(orderPhotoCountProvider(widget.orderId));
      ref.invalidate(productionOrderProvider(widget.orderId));

      final deliveryId =
          await staffRecordDelivery(widget.orderId, warrantyMonths: warrantyMonths);
      ref.invalidate(orderFlowProvider(widget.orderId));
      ref.invalidate(employeeOrderDetailProvider(widget.orderId));
      var reviewSent = false;
      if (remaining > 0) {
        reviewSent = await _requestReview(deliveryId, remaining);
      }
      if (mounted) {
        staffToast(
            context,
            reviewSent
                ? 'التسليم اتسجل، وطلب المراجعة اتبعت للمدير'
                : 'التسليم اتسجل',
            kind: StaffToastKind.ok);
      }
    } catch (e) {
      if (mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// ملاحظة مرحلة التسليم — مطلوبة في الداتابيز.
  Future<String?> _askNote() async {
    final controller = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ملاحظة التسليم'),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 1,
          maxLines: 2,
          decoration: const InputDecoration(
            hintText: 'مثال: اتسلّم في الورشة بحضور العميل',
          ),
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

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(employeeOrderDetailProvider(widget.orderId));
    final units = ref.watch(employeeOrderUnitsProvider(widget.orderId));
    final photoCount = ref.watch(orderPhotoCountProvider(widget.orderId)).valueOrNull;
    // صفر أو مش معروف = مفيش صورة تسليم.
    final noPhotos = photoCount == null || photoCount <= 0;

    return D1Scaffold(
      appBar: const StaffAppBar(title: 'التسليم'),
      body: detail.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(employeeOrderDetailProvider(widget.orderId)),
        ),
        data: (d) {
          final o = d.order;
          final remaining = o.total - o.paid;
          final unitCount = units.valueOrNull?.units.length ?? 0;
          // الضمان إجباري: الافتراضي من العقد لو من الست اختيارات،
          // والموظف يقدر يغيّره. مفيش تسليم من غير مدة ضمان.
          final contractMonths = d.warrantyMonths;
          final warranty = _warranty ??
              (contractMonths != null && kWarrantyChoices.contains(contractMonths)
                  ? contractMonths
                  : null);
          final warrantyOk = warranty != null;
          final checks = <(String, bool)>[
            ('العقد متوقّع', d.contractSigned),
            ('الوحدات مسجلة', unitCount > 0),
            ('الضمان متحدد', warrantyOk),
            ('صورة التسليم مرفوعة', !noPhotos),
            ('الرصيد مكمّل', remaining <= 0),
          ];
          // الزرار بيشتغل في حالتين بس: صورة موجودة → تسجيل، أو مفيش صورة
          // → تصوير وملاحظة وبعدها تسجيل. الرصيد الناقص بيمنع (مراجعة المدير).
          // شروط الداتابيز الحقيقية للتسليم: صورة على مرحلة التسليم + ضمان
          // في المدى. الرصيد الناقص **مش** بيمنع التسليم في التطبيق الأصلي:
          // التسليم بيتسجل، وبعده بيطلب مراجعة المدير — فمش بنقفل الزرار بيه.
          final canRecord = !noPhotos && warrantyOk && !_busy;
          final canCapture = noPhotos && warrantyOk && !_busy;

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  children: [
                    const D1SectionTitle(title: 'قبل ما تسلّم', hint: '٥ شروط'),
                    D1Card(
                      child: Column(
                        children: [
                          for (final c in checks)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                children: [
                                  Icon(
                                    c.$2 ? Icons.check_circle : Icons.radio_button_unchecked,
                                    size: 16,
                                    color: c.$2 ? AppColors.staffOkText : AppColors.staffLabel,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(c.$1,
                                        style: StaffText.of(context).s(13, FontWeight.w400,
                                            AppColors.heading)),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    const D1SectionTitle(
                        title: 'الضمان', hint: 'إجباري — بيبدأ من يوم التسليم'),
                    D1Card(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final m in kWarrantyChoices)
                            StaffChip(
                              label: warrantyLabelAr(m),
                              selected: warranty == m,
                              onTap: () => setState(() => _warranty = m),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    const D1SectionTitle(title: 'الفلوس وقت التسليم'),
                    D1Card(
                      child: Column(
                        children: [
                          D1Row(label: 'المدفوع', value: formatEgpAr(o.paid)),
                          D1Row(
                            label: 'الناقص',
                            value: remaining > 0 ? formatEgpAr(remaining) : 'خلص',
                            strong: true,
                          ),
                        ],
                      ),
                    ),
                    if (remaining > 0) ...[
                      const SizedBox(height: D1.gap),
                      D1Card(
                        child: Row(
                          children: [
                            Icon(Icons.warning_amber_outlined,
                                size: 16, color: AppColors.staffBadText),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'تسليم برصيد ناقص محتاج مراجعة المدير الأول، وبعدها قرارك إنت.',
                                style: StaffText.of(context)
                                    .s(12, FontWeight.w400, AppColors.staffLabel),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              D1NextAction(
                // نص الزرار بيقول اللي هيحصل فعلًا، ومش بيدّعي إنه جاهز.
                cta: _busy
                    ? 'بيتسجل…'
                    : canCapture
                        ? 'صوّر وسجّل'
                        : canRecord
                            ? 'سجّل التسليم'
                            : 'مش جاهز',
                action: canCapture
                    ? 'صوّر التسليم الأول'
                    : canRecord
                        ? 'سجّل التسليم'
                        : 'كمّل الشروط الناقصة',
                reason: !warrantyOk
                    ? 'اختار مدة الضمان الأول — إجبارية على كل طلب'
                    : canCapture
                        ? 'التسليم بيتسجل بصورة على مرحلة التسليم'
                        : remaining > 0
                            ? 'الرصيد الناقص بيتطلب مراجعته بعد التسجيل'
                            : 'كل الشروط تمام — سجّل التسليم',
                onPressed: canRecord
                    ? () => _record(warranty, remaining: remaining)
                    : canCapture
                        ? () => _captureAndRecord(warranty,
                            remaining: remaining)
                        : null,
              ),
            ],
          );
        },
      ),
    );
  }
}

/// شيت «مين أذن بالباقي وليه» — بيتبعت مع طلب المراجعة، مش بيتخمّن.
class D1UnpaidReviewSheet extends StatefulWidget {
  const D1UnpaidReviewSheet({required this.managers, required this.outstanding});

  final List<Map<String, dynamic>> managers;
  final double outstanding;

  @override
  State<D1UnpaidReviewSheet> createState() => D1UnpaidReviewSheetState();
}

class D1UnpaidReviewSheetState extends State<D1UnpaidReviewSheet> {
  final _reason = TextEditingController();
  String? _authoriserId;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ok = _authoriserId != null && _reason.text.trim().isNotEmpty;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('مراجعة المدير — الباقي ${formatEgpAr(widget.outstanding)}',
              style: StaffText.of(context).s(15, FontWeight.w700, AppColors.heading)),
          const SizedBox(height: 4),
          Text('اكتب مين أذن بالتسليم قبل التحصيل وليه.',
              style: StaffText.of(context).s(12, FontWeight.w400, AppColors.staffLabel)),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _authoriserId,
            decoration: const InputDecoration(hintText: 'الإذن من'),
            items: [
              for (final m in widget.managers)
                DropdownMenuItem(
                  value: m['profile_id'].toString(),
                  child: Text(m['name']?.toString() ?? ''),
                ),
            ],
            onChanged: (v) => setState(() => _authoriserId = v),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _reason,
            maxLines: 2,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(hintText: 'سبب التسليم قبل التحصيل'),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: ok
                ? () => Navigator.of(context)
                    .pop((_authoriserId!, _reason.text.trim()))
                : null,
            child: const Text('ابعت للمدير'),
          ),
        ],
      ),
    );
  }
}

/// اختيارات الضمان الستة (قرار أحمد): ٦ شهور / ١ / ٢ / ٣ / ٤ / ٥ سنين.
const List<int> kWarrantyChoices = [6, 12, 24, 36, 48, 60];

/// اسم المدة بالعربي كما هي في القرار.
String warrantyLabelAr(int months) => switch (months) {
      6 => '٦ شهور',
      12 => 'سنة',
      24 => 'سنتين',
      36 => '٣ سنين',
      48 => '٤ سنين',
      _ => '٥ سنين',
    };
