// اتجاه ١ — إعادة تصنيع: الضمان بيكمل من التسليم الأول.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/production/production_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ProductionRemakeScreen extends ConsumerStatefulWidget {
  const D1ProductionRemakeScreen({super.key, required this.orderId});

  final String orderId;

  @override
  ConsumerState<D1ProductionRemakeScreen> createState() =>
      _D1ProductionRemakeScreenState();
}

class _D1ProductionRemakeScreenState
    extends ConsumerState<D1ProductionRemakeScreen> {
  String? _backTo;
  bool _busy = false;
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  /// إعادة التصنيع = تسجيل مرحلة سابقة بملاحظة الإعادة (نفس الشاشة القديمة).
  Future<void> _save() async {
    final reason = _reason.text.trim();
    if (_backTo == null || reason.isEmpty || _busy) return;
    setState(() => _busy = true);
    try {
      await createOrderStage(
        requestId: widget.orderId,
        stageKey: _backTo!,
        happenedOn: DateTime.now().toIso8601String().substring(0, 10),
        noteAr: 'إعادة تصنيع: $reason',
        storagePaths: const <String>[],
      );
      ref.invalidate(productionOrderProvider(widget.orderId));
      if (!mounted) return;
      staffToastOk(context, 'إعادة التصنيع اتسجلت');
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
      appBar: const StaffAppBar(title: 'إعادة تصنيع'),
      body: order.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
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
                        D1Row(label: 'الطلب', value: (((m['order'] as Map?) ?? const {})['order_number'] ?? '').toString(), ltr: true),
                        D1Row(label: 'العميل', value: (((m['order'] as Map?) ?? const {})['customer_name'] ?? '').toString()),
                      ],
                    ),
                  ),
                  const SizedBox(height: D1.gap),
                  const D1SectionTitle(title: 'ترجع لأني مرحلة؟'),
                  D1Card(
                    child: Column(
                      children: [
                        for (final st in const [
                          ('in_workshop', 'في الورشة'),
                          ('manufacturing', 'تصنيع'),
                          ('finishing', 'تشطيب'),
                          ('assembly', 'تجميع'),
                        ])
                          InkWell(
                            onTap: () => setState(() => _backTo = st.$1),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                children: [
                                  Icon(
                                    _backTo == st.$1
                                        ? Icons.radio_button_checked
                                        : Icons.radio_button_unchecked,
                                    size: 16,
                                    color: _backTo == st.$1
                                        ? AppColors.primary
                                        : AppColors.staffLabel,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(st.$2,
                                      style: StaffText.of(context).cardBody),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: D1.gap),
                  const D1SectionTitle(title: 'سبب الإعادة'),
                  D1Card(
                    child: TextField(
                      controller: _reason,
                      minLines: 1,
                      maxLines: 3,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        hintText: 'مثال: عيب في اللحام عند العميل',
                      ),
                    ),
                  ),
                  const SizedBox(height: D1.gap),
                  const D1SectionTitle(title: 'قبل ما تبدأ الإعادة'),
                  D1Card(
                    child: Column(
                      children: [
                        D1Row(label: 'السبب', value: 'عيب صناعة ولا استعمال خاطئ؟', strong: true),
                        D1Row(label: 'الضمان', value: 'بيكمل من التسليم الأول'),
                        D1Row(label: 'التكلفة', value: 'عيب صناعة = على الورشة'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            D1NextAction(
              cta: 'سجّل',
              action: _backTo == null
                  ? 'اختار المرحلة اللي هترجع لها'
                  : 'ارجع لمرحلة «${_stageAr(_backTo!)}»',
              reason: _reason.text.trim().isEmpty
                  ? 'السبب مطلوب — الضمان والتكلفة بيتحسبوا منه'
                  : 'عشان الضمان والتكلفة يتحسبوا صح',
              onPressed: _busy ||
                      _backTo == null ||
                      _reason.text.trim().isEmpty
                  ? null
                  : _save,
            ),
          ],
        ),
      ),
    );
  }

  static String _stageAr(String key) => switch (key) {
        'in_workshop' => 'في الورشة',
        'manufacturing' => 'تصنيع',
        'finishing' => 'تشطيب',
        'assembly' => 'تجميع',
        _ => key,
      };
}
