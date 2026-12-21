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
import '../../presentation/staff/production/production_repository.dart';
import '../../presentation/staff/staff_photo_upload.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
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

  String get _today {
    final d = DateTime.now();
    return '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }

  /// تسجيل التسليم نفسه.
  Future<void> _record(int? warrantyMonths) async {
    setState(() => _busy = true);
    try {
      await staffRecordDelivery(widget.orderId, warrantyMonths: warrantyMonths);
      ref.invalidate(orderFlowProvider(widget.orderId));
      ref.invalidate(employeeOrderDetailProvider(widget.orderId));
      ref.invalidate(orderPhotoCountProvider(widget.orderId));
      if (mounted) {
        staffToast(context, 'التسليم اتسجل', kind: StaffToastKind.ok);
      }
    } catch (e) {
      if (mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// تصوير التسليم + ملاحظة المرحلة، وبعدها التسليم.
  Future<void> _captureAndRecord(int? warrantyMonths) async {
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

      await staffRecordDelivery(widget.orderId, warrantyMonths: warrantyMonths);
      ref.invalidate(orderFlowProvider(widget.orderId));
      ref.invalidate(employeeOrderDetailProvider(widget.orderId));
      if (mounted) {
        staffToast(context, 'التسليم اتسجل', kind: StaffToastKind.ok);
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
          onRetry: () => ref.invalidate(employeeOrderDetailProvider(widget.orderId)),
        ),
        data: (d) {
          final o = d.order;
          final remaining = o.total - o.paid;
          final unitCount = units.valueOrNull?.units.length ?? 0;
          final warrantyOk = (d.warrantyMonths ?? 0) >= 6 &&
              (d.warrantyMonths ?? 0) <= 60;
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
                    ? 'مدة الضمان لازم ٦ شهور لـ٥ سنين'
                    : canCapture
                        ? 'التسليم بيتسجل بصورة على مرحلة التسليم'
                        : remaining > 0
                            ? 'الرصيد الناقص بيتطلب مراجعته بعد التسجيل'
                            : 'كل الشروط تمام — سجّل التسليم',
                onPressed: canRecord
                    ? () => _record(d.warrantyMonths)
                    : canCapture
                        ? () => _captureAndRecord(d.warrantyMonths)
                        : null,
              ),
            ],
          );
        },
      ),
    );
  }
}
