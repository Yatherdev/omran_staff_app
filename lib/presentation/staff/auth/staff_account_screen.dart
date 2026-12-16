import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/auth_repository.dart';
import '../../../core/theme/theme.dart';
import '../../../core/theme/theme.dart';
import '../manager/manager_more_repository.dart';
import '../staff_scaffold.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_toast.dart';
import 'staff_session.dart';

/// M-08: الملف والحساب — read-only except password (wired in a later
/// pass; the screen itself is the drawn layout).
class StaffAccountScreen extends ConsumerWidget {
  const StaffAccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(staffSessionProvider).valueOrNull;
    final config = ref.watch(appConfigProvider).valueOrNull ?? const {};
    final resetReq = ref.watch(myOpenResetRequestProvider).valueOrNull;
    final name = session?.fullName.isNotEmpty == true
        ? session!.fullName
        : 'موظف عمران';
    final email = session?.email ?? '';

    return StaffScaffold(
      appBar: StaffAppBar(
          title: 'الملف والحساب',
          onClose: () => Navigator.of(context).maybePop()),
      body: StaffBody(
        children: [ Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StaffCard(
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: AppColors.staffQuiet,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      name.isNotEmpty ? name[0] : 'م',
                      style: StaffText.of(context).cardTitle,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: StaffText.of(context).cardTitle),
                        const SizedBox(height: 2),
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            email,
                            style: StaffText.of(context).cardBody,
                            textAlign: TextAlign.left,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            StaffKeyValueCard(
              title: 'الحساب',
              rows: [
                StaffKeyValue(
                  label: 'الموبايل',
                  value: (session?.phone ?? '').isEmpty
                      ? '—'
                      : session!.phone,
                ),
                StaffKeyValue(
                  label: 'الكود الوظيفي',
                  value: (session?.employeeCode ?? '').isEmpty
                      ? '—'
                      : session!.employeeCode,
                ),
                StaffKeyValue(
                  label: 'الأدوار',
                  value: session == null || session.roles.isEmpty
                      ? '—'
                      : session.roles.join(' · '),
                  isLast: true,
                ),
              ],
            ),
            const SizedBox(height: 16),
            StaffKeyValueCard(
              title: 'أرقام الشركة',
              rows: [
                StaffKeyValue(label: 'الورشة', value: _cfg(config, 'workshop_phone')),
                StaffKeyValue(
                    label: 'الورشة (٢)', value: _cfg(config, 'workshop_phone_2')),
                StaffKeyValue(
                    label: 'واتساب الدعم',
                    value: _cfg(config, 'payment_support_whatsapp'),
                    isLast: true),
              ],
            ),
            const SizedBox(height: 16),
            const StaffKeyValueCard(
              title: 'التفضيلات',
              rows: [
                StaffKeyValue(label: 'الإشعارات', value: ''),
                StaffKeyValue(label: 'الوضع الليلي', value: ''),
              ],
            ),
            const SizedBox(height: 16),
            if (resetReq != null)
              const StaffNote(
                kind: StaffNoteKind.green,
                text: 'طلبت إعادة تعيين الرقم السري — مستني المدير',
              )
            else
              StaffButton(
                label: 'نسيت الرقم السري؟',
                kind: StaffButtonKind.tertiary,
                onPressed: session == null
                    ? null
                    : () => _requestReset(context, ref, session.userId),
              ),
            const SizedBox(height: 24),
            StaffButton(
              label: 'تسجيل الخروج',
              kind: StaffButtonKind.secondary,
              onPressed: () =>
                  ref.read(authRepositoryProvider).signOut(),
            ),
            const SizedBox(height: 8),
          ],
        )],
      ),
    );
  }

  /// الموظف بيسجّل طلب إعادة تعيين لنفسه — طلب مفتوح واحد بس لكل موظف.
  static Future<void> _requestReset(
      BuildContext context, WidgetRef ref, String userId) async {
    try {
      await Supabase.instance.client
          .from('staff_password_reset_requests')
          .insert({
            'profile_id': userId,
            'requested_by': userId,
            'reason': 'طلب من صفحة الحساب',
          })
          .timeout(const Duration(seconds: 20));
    } catch (_) {
      // غالبًا فيه طلب مفتوح بالفعل — الـ invalidate هيوري الحالة الصح.
    }
    ref.invalidate(myOpenResetRequestProvider);
    if (context.mounted) {
      staffToast(
        context,
        'وصل طلبك للمدير، وهو هيظبطلك رقم سري جديد',
        kind: StaffToastKind.ok,
      );
    }
  }

  static String _cfg(Map<String, dynamic> c, String key) {
    final v = c[key];
    if (v == null) return '—';
    final s = v.toString();
    return s.isEmpty || s.startsWith('TODO-OWNER') ? '—' : s;
  }
}
