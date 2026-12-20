import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_labels.dart';
import '../staff_scaffold.dart';
import 'manager_more_repository.dart';
import 'manager_staff_account_screens.dart';

// M-51 إدارة الفريق
// ---------------------------------------------------------------------------

/// خلية الاسم + شارة «محتاج إعادة تعيين» لو فيه طلب مفتوح.
Widget _staffNameCell(BuildContext context, String name, {required bool needsReset}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          name,
          style: StaffText.of(context).tableName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (needsReset)
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: StaffStatusChip(
              label: 'محتاج إعادة تعيين',
              tone: StaffChipTone.amber,
            ),
          ),
      ],
    );

class ManagerTeamScreen extends ConsumerWidget {
  const ManagerTeamScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staff = ref.watch(managerStaffProvider);
    final list0 = staff.valueOrNull ?? const <Map<String, dynamic>>[];
    final resets = ref.watch(openResetRequestsProvider).valueOrNull ??
        const <Map<String, dynamic>>[];
    final resetIds = {for (final r in resets) r['profile_id']?.toString()};
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: staff,
      title: 'إدارة الفريق',
      subtitle: '${formatNumberAr(list0.length)} موظف',
      loadingRows: 5,
      onRetry: () => ref.invalidate(managerStaffProvider),
      children: (list) {
        final active = list.where((m) => m['is_active'] == true).length;
        return [
            StaffCountRow(span: staffCountSpan(context, [
              ('$active نشط', true),
            ])),
            StaffTable(
              columns: const [
                StaffTableColumn(header: 'الموظف', flex: 3),
                StaffTableColumn(header: 'الدور', flex: 3),
                StaffTableColumn(header: 'الحالة', flex: 2),
              ],
              rows: [
                for (final m in list)
                  [
                    _staffNameCell(context,
                      m['name']?.toString() ?? '—',
                      needsReset: resetIds.contains(m['profile_id']?.toString()),
                    ),
                    staffCellText(context, 
                        (m['roles'] as List? ?? const [])
                            .map((r) => staffRoleAr(r?.toString()))
                            .join(' · ')),
                    StaffStatusChip(
                        label: m['is_active'] == true ? 'نشط' : 'موقوف',
                        tone: m['is_active'] == true
                            ? StaffChipTone.green
                            : StaffChipTone.red),
                  ],
              ],
              onRowTap: (i) => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ManagerStaffDetailScreen(
                      profileId: list[i]['profile_id'].toString()),
                ),
              ),
            ),
            const SizedBox(height: 12),
            StaffButton(
              label: 'حساب موظف جديد',
              kind: StaffButtonKind.secondary,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => const ManagerCreateStaffScreen()),
              ),
            ),
        ];
      },
    );
  }

}

// ---------------------------------------------------------------------------
// M-54 مصفوفة الصلاحيات
// ---------------------------------------------------------------------------

class ManagerPermissionsScreen extends StatelessWidget {
  const ManagerPermissionsScreen({super.key});

  static const _rows = [
    ('تغيير حالة الطلب', true, true, false),
    ('تسجيل إثبات دفع', false, true, false),
    ('تعديل مرحلة', false, false, true),
    ('رفض طلب', true, true, false),
    ('تسجيل تسليم', true, true, true),
    ('تعديل الإعدادات', true, false, false),
  ];

  @override
  Widget build(BuildContext context) {
    Widget cell(bool v) => Text(v ? '✓' : '—',
        style: StaffText.of(context).tableBody,
        textAlign: TextAlign.center);
    return StaffScaffold(
      appBar: StaffAppBar(
          title: 'مصفوفة الصلاحيات',
          onClose: () => Navigator.of(context).maybePop()),
      body: StaffBody(children: [
        StaffTable(
          columns: const [
            StaffTableColumn(header: 'الصلاحية', flex: 3),
            StaffTableColumn(header: 'مدير', flex: 1),
            StaffTableColumn(header: 'موظف', flex: 1),
            StaffTableColumn(header: 'إنتاج', flex: 1),
          ],
          rows: [
            for (final r in _rows)
              [
                staffCellText(context, r.$1),
                cell(r.$2),
                cell(r.$3),
                cell(r.$4),
              ],
          ],
        ),
        const SizedBox(height: 12),
        const StaffNote(
          text:
              'الصلاحيات بتتحدد للموظف مش للدور. الدور بيدي الأساس، والتخصيص بيزوّد أو يقلل.',
        ),
      ]),
    );
  }

}

// ---------------------------------------------------------------------------
