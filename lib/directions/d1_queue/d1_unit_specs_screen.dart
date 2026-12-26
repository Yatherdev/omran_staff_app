// اتجاه ١ — مواصفات الوحدة: التعديل بيقول إيه اللي هيتغير وإيه اللي هيوقف.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1UnitSpecsScreen extends ConsumerStatefulWidget {
  const D1UnitSpecsScreen({
    super.key,
    required this.orderId,
    required this.unitId,
  });

  final String orderId;
  final String unitId;

  @override
  ConsumerState<D1UnitSpecsScreen> createState() => _D1UnitSpecsScreenState();
}

class _D1UnitSpecsScreenState extends ConsumerState<D1UnitSpecsScreen> {
  bool _busy = false;

  /// ملاحظة الورشة على الوحدة — بتتحفظ على الوحدة نفسها.
  Future<void> _editNote(String current) async {
    final controller = TextEditingController(text: current);
    final note = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('ملاحظة الورشة'),
          content: TextField(
            controller: controller,
            autofocus: true,
            minLines: 2,
            maxLines: 4,
            onChanged: (_) => setLocal(() {}),
            decoration: const InputDecoration(hintText: 'حاجة الورشة محتاجة تعرفها'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('إلغاء'),
            ),
            TextButton(
              onPressed: controller.text.trim().isEmpty
                  ? null
                  : () => Navigator.of(ctx).pop(controller.text.trim()),
              child: const Text('احفظ'),
            ),
          ],
        ),
      ),
    );
    if (note == null || _busy) return;
    setState(() => _busy = true);
    try {
      await staffUpdateUnit(
        orderId: widget.orderId,
        unitId: widget.unitId,
        fields: const {},
        staffNote: note,
      );
      ref.invalidate(
          employeeUnitProvider((orderId: widget.orderId, unitId: widget.unitId)));
      if (!mounted) return;
      staffToastOk(context, 'الملاحظة اتحفظت');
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
    final unit = ref.watch(
        employeeUnitProvider((orderId: widget.orderId, unitId: widget.unitId)));
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'مواصفات الوحدة'),
      body: unit.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(employeeUnitProvider(
              (orderId: widget.orderId, unitId: widget.unitId))),
        ),
        data: (u) => Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                children: [
                  const D1SectionTitle(title: 'الحالي', hint: 'اللي العميل شايفه'),
                  D1Card(
                    child: Column(
                      children: [
                        D1Row(label: 'المقاس', value: u.sizeText),
                        D1Row(label: 'الخامة', value: u.materialText),
                        D1Row(label: 'اللون', value: u.colorText),
                        D1Row(label: 'ملاحظات', value: u.customerNote),
                      ],
                    ),
                  ),
                  const SizedBox(height: D1.gap),
                  D1Card(
                    child: Row(
                      children: [
                        Icon(Icons.info_outline, size: 16, color: AppColors.staffLabel),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'أي تعديل بيروح للعميل للموافقة قبل ما يتحسب في السعر.',
                            style: StaffText.of(context)
                                .s(12, FontWeight.w400, AppColors.staffQuietText),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            D1NextAction(
              cta: 'عدّل',
              action: 'اكتب ملاحظة الورشة على الوحدة',
              reason: 'الملاحظة دي للورشة، مش للعميل',
              onPressed: _busy ? null : () => _editNote(u.staffNote),
            ),
          ],
        ),
      ),
    );
  }
}
