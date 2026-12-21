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

class D1UnitSpecsScreen extends ConsumerWidget {
  const D1UnitSpecsScreen({
    super.key,
    required this.orderId,
    required this.unitId,
  });

  final String orderId;
  final String unitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unit = ref.watch(employeeUnitProvider((orderId: orderId, unitId: unitId)));
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'مواصفات الوحدة'),
      body: unit.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(
              employeeUnitProvider((orderId: orderId, unitId: unitId))),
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
              action: 'عدّل المقاس أو الخامة',
              reason: 'التعديل محتاج موافقة العميل',
              onPressed: () => staffToast(context, 'اتجاه تجريبي: الحفظ في الشاشة الأصلية',
                  kind: StaffToastKind.info),
            ),
          ],
        ),
      ),
    );
  }
}
