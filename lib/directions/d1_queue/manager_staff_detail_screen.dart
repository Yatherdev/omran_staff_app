// اتجاه ١ — تفاصيل الموظف: بياناته وأدواره وحالته، وتفعيل/إيقاف فوري.
//
// المصدر: managerStaffProvider (staff_members + profiles + staff_roles).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/manager/manager_more_repository.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_labels.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerStaffDetailScreen extends ConsumerWidget {
  const D1ManagerStaffDetailScreen({super.key, this.profileId = ''});

  final String profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staff = ref.watch(managerStaffProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'الموظف', subtitle: 'بياناته وصلاحياته'),
      body: staff.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(managerStaffProvider),
        ),
        data: (list) {
          Map<String, dynamic>? m;
          for (final row in list) {
            if ('${row['profile_id']}' == profileId) {
              m = row;
              break;
            }
          }
          m ??= list.isEmpty ? null : list.first;
          if (m == null) {
            return const D1Empty(
              title: 'مفيش موظفين',
              message: 'أول ما تضيف موظف هيظهر هنا.',
            );
          }
          final active = m['is_active'] == true;
          final roles = [for (final r in (m['roles'] as List? ?? const [])) '$r'];
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  children: [
                    D1Card(
                      child: Column(
                        children: [
                          D1Row(
                              label: 'الاسم',
                              value: (m['name'] ?? '—').toString(),
                              strong: true),
                          D1Row(
                              label: 'اسم المستخدم',
                              value: (m['username'] ?? '—').toString(),
                              ltr: true),
                          D1Row(
                              label: 'الإيميل',
                              value: (m['email'] ?? '—').toString(),
                              ltr: true),
                          D1Row(
                              label: 'الموبايل',
                              value: (m['phone'] ?? '—').toString(),
                              ltr: true),
                          D1Row(
                              label: 'كود الموظف',
                              value: (m['employee_code'] ?? '—').toString(),
                              ltr: true),
                          D1Row(
                              label: 'الحالة',
                              value: active ? 'نشط' : 'موقوف',
                              strong: true),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    const D1SectionTitle(title: 'الأدوار', hint: 'اللي يقدر يعمله'),
                    D1Card(
                      child: roles.isEmpty
                          ? Text('مالوش أدوار — كلّم المسؤول',
                              style: StaffText.of(context)
                                  .s(12.5, FontWeight.w400, AppColors.staffBadText))
                          : Column(
                              children: [
                                for (final r in roles)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 3),
                                    child: Row(
                                      children: [
                                        Icon(Icons.check,
                                            size: 14, color: AppColors.staffOkText),
                                        const SizedBox(width: 6),
                                        Text(staffRoleAr(r),
                                            style: StaffText.of(context)
                                                .s(12.5, FontWeight.w400, AppColors.staffLabel)),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
              D1NextAction(
                cta: active ? 'أوقف الحساب' : 'فعّل الحساب',
                action: active ? 'إيقاف الموظف' : 'تفعيل الموظف',
                reason: active
                    ? 'مش هيقدر يدخل التطبيق لحد ما ترجّعه'
                    : 'هيقدر يدخل ويشتغل',
                onPressed: () async {
                  try {
                    await staffSetMemberActive('${m!['profile_id']}', !active);
                    ref.invalidate(managerStaffProvider);
                    if (!context.mounted) return;
                    staffToastOk(context, active ? 'الحساب اتوقف' : 'الحساب اتفعّل');
                  } catch (e) {
                    if (!context.mounted) return;
                    staffToast(context, 'فشل: ${staffErrorMessage(e)}',
                        kind: StaffToastKind.error);
                  }
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
