// اتجاه ١ — التأخير: التاريخ الجديد وأثره على وعد العميل.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/production/production_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ProductionDelayScreen extends ConsumerStatefulWidget {
  const D1ProductionDelayScreen({super.key, required this.orderId});

  final String orderId;

  @override
  ConsumerState<D1ProductionDelayScreen> createState() =>
      _D1ProductionDelayScreenState();
}

class _D1ProductionDelayScreenState
    extends ConsumerState<D1ProductionDelayScreen> {
  DateTime? _date;
  bool _busy = false;
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now.add(const Duration(days: 7)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      helpText: 'التاريخ الجديد للتسليم',
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  /// الحفظ: بيحدّث المرحلة الأخيرة — نفس اللي الشاشة القديمة بتعمله.
  Future<void> _save(String? stageId) async {
    final date = _date;
    final reason = _reason.text.trim();
    if (date == null || reason.isEmpty || stageId == null || _busy) return;
    setState(() => _busy = true);
    try {
      await updateStageSchedule(
        stageId: stageId,
        expectedOn: date.toIso8601String().substring(0, 10),
        delayReason: reason,
      );
      ref.invalidate(productionOrderProvider(widget.orderId));
      if (!mounted) return;
      staffToastOk(context, 'التأخير اتسجل — العميل بيشوف الموعد الجديد');
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      staffToast(context, 'فشل: ${staffErrorMessage(e)}',
          kind: StaffToastKind.error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = ref.watch(productionOrderProvider(widget.orderId));
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'تسجيل تأخير'),
      body: order.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () =>
              ref.invalidate(productionOrderProvider(widget.orderId)),
        ),
        data: (m) => Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                children: [
                  D1Card(
                    child: Column(
                      children: [
                        // 'order' هو صف الطلب نفسه؛ اسم العميل في الجذر
                        // وموعد التسليم جوه 'contract' — قبل كده كانوا
                        // بيتقروا من 'order' فبيطلعوا فاضيين.
                        D1Row(label: 'الطلب', value: (((m['order'] as Map?) ?? const {})['order_number'] ?? '').toString(), ltr: true),
                        D1Row(label: 'العميل', value: (m['customer_name'] ?? '—').toString()),
                        D1Row(label: 'التسليم الحالي',
                            value: (((m['contract'] as Map?) ?? const {})['delivery_date'] ?? 'مش محدد').toString(), strong: true),
                      ],
                    ),
                  ),
                  const SizedBox(height: D1.gap),
                  const SizedBox(height: D1.gap),
                  const D1SectionTitle(title: 'سبب التأخير'),
                  D1Card(
                    child: TextField(
                      controller: _reason,
                      minLines: 1,
                      maxLines: 3,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        hintText: 'مثال: الخامة اتأخرت من المورد',
                      ),
                    ),
                  ),
                  const D1SectionTitle(title: 'اللي هيحصل'),
                  D1Card(
                    child: Column(
                      children: [
                        D1Row(
                          label: 'تاريخ جديد',
                          value: _date == null
                              ? 'بتختاره إنت'
                              : formatDateAr(
                                  _date!.toIso8601String().substring(0, 10)),
                          strong: _date != null,
                        ),
                        D1Row(
                          label: 'سبب التأخير',
                          value: _reason.text.trim().isEmpty
                              ? 'لازم تكتبه'
                              : _reason.text.trim(),
                        ),
                        D1Row(label: 'العقد', value: 'مايتغيرش — التاريخ على المرحلة بس'),
                        D1Row(label: 'العميل', value: 'بيشوف الموعد الجديد'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            D1NextAction(
              cta: _date == null ? 'اختار التاريخ' : 'احفظ التأخير',
              action: _date == null
                  ? 'حدّد التاريخ الجديد'
                  : 'سجّل التأخير لحد ${formatDateAr(_date!.toIso8601String().substring(0, 10))}',
              reason: _reason.text.trim().isEmpty
                  ? 'السبب مطلوب — العميل بيقراه'
                  : 'عشان العميل يعرف قبل الموعد مش بعده',
              onPressed: _busy
                  ? null
                  : () {
                      if (_date == null) {
                        _pickDate();
                        return;
                      }
                      if (_reason.text.trim().isEmpty) return;
                      final stages = (m['stages'] as List?) ?? const [];
                      final last = stages.isEmpty
                          ? null
                          : (stages.last as Map)['id']?.toString();
                      _save(last);
                    },
            ),
          ],
        ),
      ),
    );
  }
}
