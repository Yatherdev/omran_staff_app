// اتجاه ١ — الوحدة: بياناتها وصورها وسعرها في شاشة واحدة.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_unit_specs_screen.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1UnitScreen extends ConsumerWidget {
  const D1UnitScreen({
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
      appBar: const StaffAppBar(title: 'الوحدة'),
      body: unit.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(
              employeeUnitProvider((orderId: orderId, unitId: unitId))),
        ),
        data: (u) {
          final missing = <String>[
            if (u.sizeText.isEmpty) 'المقاس',
            if (u.materialText.isEmpty) 'الخامة',
            if (u.colorText.isEmpty) 'اللون',
          ];
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  children: [
                    D1Card(
                      child: Column(
                        children: [
                          D1Row(label: 'الوحدة', value: u.name, strong: true),
                          D1Row(label: 'المقاس', value: u.sizeText),
                          D1Row(label: 'الخامة', value: u.materialText),
                          D1Row(label: 'اللون', value: u.colorText),
                          D1Row(
                            label: 'السعر',
                            value: u.unitTotal == null ? 'من غير سعر' : formatEgpAr(u.unitTotal),
                            strong: true,
                          ),
                          D1Row(label: 'عدد الصور', value: formatNumberAr(u.photoPaths.length)),
                        ],
                      ),
                    ),
                    if (u.customerNote.isNotEmpty) ...[
                      const SizedBox(height: D1.gap),
                      const D1SectionTitle(title: 'ملاحظة العميل'),
                      D1Card(child: Text(u.customerNote, style: StaffText.of(context).cardBody)),
                    ],
                  ],
                ),
              ),
              D1NextAction(
                cta: 'عدّل',
                action: missing.isEmpty ? 'عدّل المواصفات' : 'كمّل ${missing.join(' و ')}',
                reason: missing.isEmpty ? 'كل البيانات موجودة' : 'الوحدة ناقصة بيانات',
                // التعديل بيتم في شاشة مواصفات الوحدة (ملاحظة الورشة).
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => D1UnitSpecsScreen(
                      orderId: orderId,
                      unitId: unitId,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
