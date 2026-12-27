// اتجاه ١ — إثباتات الدفع: القايمة واللي محتاج تصرف عليه.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_controls.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'manager_proof_screen.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';
import '../../core/app_clock.dart';
import '../../core/num_parse.dart';

class D1ManagerProofsScreen extends ConsumerStatefulWidget {
  const D1ManagerProofsScreen({super.key});

  @override
  ConsumerState<D1ManagerProofsScreen> createState() =>
      _D1ManagerProofsScreenState();
}

class _D1ManagerProofsScreenState
    extends ConsumerState<D1ManagerProofsScreen> {
  /// فلتر الحالة: كل الإثباتات، أو اللي مستني قرار بس، أو المقبول/المرفوض.
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(managerProofsProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'إثباتات الدفع', subtitle: 'التحويلات المستنية مراجعة'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(managerProofsProvider),
        ),
        data: (list) {
          final shown = _filter == 'all'
              ? list
              : [
                  for (final r in list)
                    if ('${r['state'] ?? ''}' == _filter) r,
                ];
          if (list.isEmpty) {
            return const D1Empty(
              title: 'مفيش حاجة هنا',
              message: 'الإثبات الغلط بيوقف الطلب.',
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              D1Card(
                child: Row(
                  children: [
                    D1Stat(
                      label: 'مستني مراجعة',
                      value: formatNumberAr(_count(list, 'under_review')),
                      tone: D1StatTone.bad,
                    ),
                    const SizedBox(width: 12),
                    D1Stat(
                      label: 'مقبول',
                      value: formatNumberAr(_count(list, 'approved')),
                      tone: D1StatTone.good,
                    ),
                    const SizedBox(width: 12),
                    D1Stat(
                      label: 'قيمة المستني',
                      value: formatEgpAr(_sum(list, 'under_review')),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              // الفلتر: أهم حاجة إن «مستني مراجعة» يبان لوحده.
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final f in const [
                    ('all', 'الكل'),
                    ('under_review', 'مستني مراجعة'),
                    ('approved', 'مقبول'),
                    ('rejected', 'مرفوض'),
                  ])
                    StaffChip(
                      label: '${f.$2} · ${formatNumberAr(
                        f.$1 == 'all'
                            ? list.length
                            : list
                                .where((r) => '${r['state'] ?? ''}' == f.$1)
                                .length,
                      )}',
                      selected: _filter == f.$1,
                      onTap: () => setState(() => _filter = f.$1),
                    ),
                ],
              ),
              const SizedBox(height: D1.gap),
              if (shown.isEmpty)
                const D1Empty(
                  title: 'مفيش حاجة في الفلتر ده',
                  message: 'جرّب «الكل» — الإثباتات التانية موجودة.',
                ),
              for (final row in shown.take(30)) ...[
                D1RowCard(
                  title: '${row['order_number'] ?? '—'}',
                  subtitle: [
                    '${row['customer_name'] ?? ''}',
                    d1MethodAr('${(row['payment'] is Map) ? (row['payment'] as Map)['method'] ?? '' : ''}'),
                    if ('${row['reference'] ?? ''}'.isNotEmpty) 'مرجع ${row['reference']}',
                    _ageAr('${row['created_at'] ?? ''}'),
                  ].where((x) => x.isNotEmpty).join(' · '),
                  status: d1StatusAr('${row['state'] ?? ''}'),
                  amount: _money(row),
                  flag: '${row['state'] ?? ''}' == 'under_review' ? 'مستني قرار' : '',
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) =>
                          D1ManagerProofScreen(proofId: '${row['id'] ?? ''}'))),
                ),
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
  }

  static int _count(List<Map<String, dynamic>> rows, String state) =>
      rows.where((r) => '${r['state'] ?? ''}' == state).length;

  static double _sum(List<Map<String, dynamic>> rows, String state) {
    var total = 0.0;
    for (final r in rows) {
      if ('${r['state'] ?? ''}' != state) continue;
      final pay = r['payment'];
      total += numOr(pay is Map ? pay['amount_egp'] : null);
    }
    return total;
  }

  static String _ageAr(String iso) {
    final d = DateTime.tryParse(iso);
    if (d == null) return '';
    final days = appNow().difference(d).inDays;
    if (days <= 0) return 'النهاردة';
    return 'من ${formatNumberAr(days)} يوم';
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
