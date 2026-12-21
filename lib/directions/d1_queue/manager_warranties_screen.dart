// اتجاه ١ — الضمانات.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/manager/manager_followup_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerWarrantiesScreen extends ConsumerWidget {
  const D1ManagerWarrantiesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerWarrantiesProvider);
    return StaffScaffold(
      appBar: const StaffAppBar(title: 'الضمانات', subtitle: 'ضمان كل وحدة'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(managerWarrantiesProvider),
        ),
        data: (raw) {
          final list = _asList(raw);
          if (list.isEmpty) {
            return const D1Empty(title: 'مفيش حاجة هنا', message: 'الضمان بيبدأ من التسليم.');
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              D1Card(
                child: Row(
                  children: [
                    D1Stat(label: 'ضمانات', value: formatNumberAr(list.length)),
                    const SizedBox(width: 12),
                    D1Stat(
                      label: 'بينتهي خلال ٣ شهور',
                      value: formatNumberAr(_endingSoon(list)),
                      tone: D1StatTone.bad,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: D1.gap),
              for (final row in list.take(30)) ...[
                D1RowCard(
                  title: '${row['order_number'] ?? '—'}',
                  subtitle: [
                    '${row['customer_name'] ?? ''}',
                    if ('${row['title'] ?? row['title_ar'] ?? ''}'.isNotEmpty)
                      '${row['title'] ?? row['title_ar']}',
                    'بينتهي ${formatDateArOr('${row['warranty_end'] ?? row['ends_on'] ?? ''}')}',
                  ].where((x) => x.isNotEmpty).join(' · '),
                  status: _leftAr('${row['warranty_end'] ?? row['ends_on'] ?? ''}'),
                  amount: '',
                  flag: _endsSoon('${row['warranty_end'] ?? row['ends_on'] ?? ''}') ? 'قرب يخلص' : '',
                  onTap: () => staffToast(context, 'بتفتح ضمان ${row['order_number'] ?? ''}',
                      kind: StaffToastKind.info),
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

  static bool _endsSoon(String iso) {
    final d = DateTime.tryParse(iso);
    if (d == null) return false;
    return d.difference(DateTime.now()).inDays <= 90;
  }

  static int _endingSoon(List<Map<String, dynamic>> rows) => rows
      .where((r) => _endsSoon('${r['warranty_end'] ?? r['ends_on'] ?? ''}'))
      .length;

  /// «باقي ٢٤ شهر» أو «خلص».
  static String _leftAr(String iso) {
    final d = DateTime.tryParse(iso);
    if (d == null) return '';
    final days = d.difference(DateTime.now()).inDays;
    if (days < 0) return 'خلص';
    final months = (days / 30).floor();
    return months > 0 ? 'باقي ${formatNumberAr(months)} شهر' : 'باقي ${formatNumberAr(days)} يوم';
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
