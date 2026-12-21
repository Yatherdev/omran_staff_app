// اتجاه ١ — الفريق.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/manager/manager_more_repository.dart';
import '../../presentation/staff/staff_labels.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'manager_staff_detail_screen.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerTeamScreen extends ConsumerWidget {
  const D1ManagerTeamScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerStaffProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'الفريق', subtitle: 'كل موظف ودوره'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(managerStaffProvider),
        ),
        data: (raw) {
          final list = _asList(raw);
          if (list.isEmpty) {
            return const D1Empty(title: 'مفيش حاجة هنا', message: 'الحساب المتوقف بيقفل الدخول.');
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              D1Card(
                child: Row(
                  children: [
                    D1Stat(label: 'فريق', value: formatNumberAr(list.length)),
                    const SizedBox(width: 12),
                    D1Stat(
                      label: 'شغّالين',
                      value: formatNumberAr(
                        list.where((r) => r['is_active'] != false).length,
                      ),
                      tone: D1StatTone.good,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: D1.gap),
              for (final row in list.take(30)) ...[
                D1RowCard(
                  title: '${row['name'] ?? row['full_name'] ?? '—'}',
                  subtitle: [
                    if ('${row['username'] ?? ''}'.isNotEmpty) '${row['username']}',
                    if ('${row['employee_code'] ?? ''}'.isNotEmpty) 'كود ${row['employee_code']}',
                    _rolesAr(row['roles']),
                  ].where((x) => x.isNotEmpty).join(' · '),
                  status: row['is_active'] == false ? 'موقوف' : 'شغّال',
                  amount: '',
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => D1ManagerStaffDetailScreen(
                          profileId: '${row['profile_id'] ?? row['id'] ?? ''}'))),
                ),
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
  }

  /// بعض الـproviders بترجّع List وبعضها Map — بنتعامل مع الاتنين.
  static List<Map<String, dynamic>> _asList(dynamic raw) {
    if (raw is List) {
      return [
        for (final r in raw)
          if (r is Map) r.cast<String, dynamic>(),
      ];
    }
    if (raw is Map) {
      for (final v in raw.values) {
        if (v is List) {
          return [
            for (final r in v)
              if (r is Map) r.cast<String, dynamic>(),
          ];
        }
      }
    }
    return const [];
  }

  /// الأدوار بتيجي list — بنعرضها بالعربي.
  static String _rolesAr(dynamic roles) {
    if (roles is! List || roles.isEmpty) return '';
    return roles.map((r) => staffRoleAr('$r')).join(' + ');
  }

  static String _money(Map<String, dynamic> row) {
    final pay = row['payment'];
    final v = row['total'] ??
        row['total_egp'] ??
        row['amount_egp'] ??
        row['amount'] ??
        row['paid_egp'] ??
        row['price'] ??
        (pay is Map ? pay['amount_egp'] : null);
    if (v is num && v > 0) return formatEgpAr(v);
    return '—';
  }
}
