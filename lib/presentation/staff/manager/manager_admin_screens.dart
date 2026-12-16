import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/formatters.dart';
import '../../../data/auth_repository.dart';
import '../../../core/theme/theme.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_labels.dart';
import '../staff_scaffold.dart';
import '../auth/staff_session.dart';
import 'manager_more_repository.dart';
import 'manager_repository.dart';
import 'manager_settings_edit_screen.dart';

// M-55/56 الإعدادات
// ---------------------------------------------------------------------------

class ManagerSettingsScreen extends ConsumerWidget {
  const ManagerSettingsScreen({super.key});

  static String _value(Map<String, dynamic> config, String key) {
    final v = config[key];
    if (v == null) return '—';
    final text = v.toString();
    return text.isEmpty || text.startsWith('TODO-OWNER') ? '—' : text;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(appConfigProvider);
    final session = ref.watch(staffSessionProvider).valueOrNull;
    final isOwner = session?.hasRole('owner') ?? false;

    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: config,
      title: 'الإعدادات',
      subtitle: 'بيانات الشركة اللي العميل بيشوفها',
      loadingRows: 4,
      onRetry: () => ref.invalidate(appConfigProvider),
      children: (c) => [
        StaffKeyValueCard(
          title: 'الدفع والورشة',
          rows: [
            StaffKeyValue(
                label: 'فودافون كاش',
                value: _value(c, 'payment_vodafone_number')),
            StaffKeyValue(
                label: 'إنستاباي',
                value: _value(c, 'payment_instapay_address')),
            StaffKeyValue(
                label: 'عنوان الورشة',
                value: _value(c, 'payment_workshop_address_ar')),
            StaffKeyValue(
                label: 'مواعيد الورشة',
                value: _value(c, 'payment_workshop_hours_ar'),
                isLast: true),
          ],
        ),
        const SizedBox(height: 12),
        StaffKeyValueCard(
          title: 'الشروط',
          rows: [
            StaffKeyValue(
                label: 'مدة العرض',
                value: '${c['quote_valid_days'] ?? '—'} يوم'),
            StaffKeyValue(
                label: 'نسبة العربون',
                value: '٪${c['payment_deposit_percent'] ?? '—'}'),
            StaffKeyValue(
                label: 'غرامة التأخير',
                value:
                    '٪${c['late_penalty_percent_per_week'] ?? '—'} أسبوعيًا'),
            StaffKeyValue(
                label: 'مدة التنفيذ',
                value: '${c['contract_lead_days'] ?? '—'} يوم',
                isLast: true),
          ],
        ),
        const SizedBox(height: 12),
        StaffKeyValueCard(
          title: 'التواصل',
          rows: [
            StaffKeyValue(
                label: 'اسم الشركة',
                value: _value(c, 'workshop_name_ar')),
            StaffKeyValue(
                label: 'هاتف الشركة',
                value: _value(c, 'workshop_phone')),
            StaffKeyValue(
                label: 'الورشة (٢)',
                value: _value(c, 'workshop_phone_2')),
            StaffKeyValue(
                label: 'واتساب',
                value: _value(c, 'payment_support_whatsapp'),
                isLast: true),
          ],
        ),
        const SizedBox(height: 12),
        const StaffNote(
          text: 'القيم دي بتظهر للعميل في شاشات الدفع و«كاش في الورشة» '
              'وفي «حسابي» عند الموظف.',
        ),
        if (isOwner) ...[
          const SizedBox(height: 12),
          StaffButton(
            label: 'تعديل بيانات الشركة',
            icon: Icons.edit_outlined,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ManagerSettingsEditScreen(),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// M-57..M-60 التقارير
// ---------------------------------------------------------------------------

class ManagerReportsScreen extends ConsumerWidget {
  const ManagerReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pays = ref.watch(managerReportPaymentsProvider);
    final list0 = pays.valueOrNull ?? const <Map<String, dynamic>>[];
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: pays,
      title: 'التقارير',
      subtitle: 'الإيراد والتحصيل',
      loadingRows: 4,
      onRetry: () => ref.invalidate(managerReportPaymentsProvider),
      children: (list) {
        final paid = list
            .where((p) => p['state'] == 'paid')
            .fold<double>(0, (s, p) => s + ((p['amount_egp'] as num?)?.toDouble() ?? 0));
        final due = list
            .where((p) => p['state'] == 'due')
            .fold<double>(0, (s, p) => s + ((p['amount_egp'] as num?)?.toDouble() ?? 0));
        final byMethod = <String, double>{};
        for (final p in list.where((p) => p['state'] == 'paid')) {
          final m = p['method']?.toString() ?? '—';
          byMethod[m] = (byMethod[m] ?? 0) +
              ((p['amount_egp'] as num?)?.toDouble() ?? 0);
        }
        // Revenue by month (paid payments only).
        final byMonth = <String, double>{};
        for (final p in list.where((p) => p['state'] == 'paid')) {
          final at = DateTime.tryParse(p['paid_at']?.toString() ??
              p['created_at']?.toString() ?? '');
          if (at == null) continue;
          final key = '${at.year}-${at.month.toString().padLeft(2, '0')}';
          byMonth[key] = (byMonth[key] ?? 0) +
              ((p['amount_egp'] as num?)?.toDouble() ?? 0);
        }
        final months = byMonth.keys.toList()..sort();
        // Orders by status.
        final orders = ref
                .watch(managerOrdersProvider)
                .valueOrNull ??
            const [];
        final byStatus = <String, int>{};
        for (final o in orders) {
          byStatus[o.status] = (byStatus[o.status] ?? 0) + 1;
        }
        // Quote margins summary.
        final margins =
            ref.watch(managerQuoteMarginsProvider).valueOrNull ??
                const <String, double?>{};
        final marginVals = margins.values.whereType<double>().toList();
        final avgMargin = marginVals.isEmpty
            ? null
            : marginVals.reduce((a, b) => a + b) / marginVals.length;
        final belowMin = marginVals.where((m) => m < 20).length;
        return [
            StaffKpiStrip(items: [
              StaffKpi(label: 'المحصّل', value: formatEgpAr(paid)),
              StaffKpi(label: 'المستحق', value: formatEgpAr(due)),
              StaffKpi(
                  label: 'نسبة التحصيل',
                  value: paid + due > 0
                      ? formatPercentAr(paid / (paid + due) * 100)
                      : '—'),
            ]),
            const SizedBox(height: 16),
            StaffKeyValueCard(
              title: 'الإيراد حسب الشهر',
              rows: [
                for (final m in months.reversed.take(6))
                  StaffKeyValue(
                      label: m, value: formatEgpAr(byMonth[m])),
              ],
            ),
            const SizedBox(height: 12),
            StaffKeyValueCard(
              title: 'الطلبات حسب الحالة',
              rows: [
                for (final e in byStatus.entries)
                  StaffKeyValue(label: e.key, value: '${e.value}'),
              ],
            ),
            const SizedBox(height: 12),
            StaffKeyValueCard(
              title: 'التحصيل حسب الطريقة',
              rows: [
                for (final e in byMethod.entries)
                  StaffKeyValue(
                      label: e.key, value: formatEgpAr(e.value)),
              ],
            ),
            const SizedBox(height: 12),
            StaffKeyValueCard(
              title: 'الهوامش',
              rows: [
                StaffKeyValue(
                    label: 'متوسط الهامش',
                    value: avgMargin != null
                        ? formatPercentAr(avgMargin, decimals: 1)
                        : '—'),
                StaffKeyValue(
                    label: 'عروض تحت الحد الأدنى ٪٢٠',
                    value: '$belowMin'),
              ],
            ),
        ];
      },
    );
  }

  static void _noop() {}
}

// ---------------------------------------------------------------------------
// M-61 سجل الإجراءات
// ---------------------------------------------------------------------------

class ManagerAuditScreen extends ConsumerWidget {
  const ManagerAuditScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logs = ref.watch(auditLogProvider);
    final list0 = logs.valueOrNull ?? const <Map<String, dynamic>>[];
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: logs,
      title: 'سجل الإجراءات',
      subtitle: 'كل الإجراءات',
      loadingRows: 6,
      onRetry: () => ref.invalidate(auditLogProvider),
      children: (list) => [
          StaffCountRow(span: staffCountSpan(context, [
            ('${list.length} إجراء', true),
          ])),
          if (list.isEmpty)
            const StaffEmptyState(title: 'مفيش إجراءات')
          else
            StaffTable(
              columns: const [
                StaffTableColumn(header: 'الوقت', flex: 2),
                StaffTableColumn(header: 'الإجراء', flex: 3),
                StaffTableColumn(header: 'القسم', flex: 2),
              ],
              rows: [
                for (final l in list)
                  [
                    staffCellText(context, l['created_at']?.toString() ?? '—'),
                    staffCellText(context, 
                        '${l['actor_name'] ?? 'النظام'} · ${l['action'] ?? ''}'),
                    staffCellText(context, l['table_name']?.toString() ?? '—'),
                  ],
              ],
            ),
      ],
    );
  }

  static void _noop() {}
}

// ---------------------------------------------------------------------------
