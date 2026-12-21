// اتجاه ١ — الشكاوى.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'manager_complaint_screen.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ComplaintsScreen extends ConsumerWidget {
  const D1ComplaintsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(employeeComplaintsProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'الشكاوى', subtitle: 'اللي محتاج رد'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(employeeComplaintsProvider),
        ),
        data: (raw) {
          final rows = _rows(raw);
          if (rows.isEmpty) {
            return const D1Empty(
              title: 'مفيش شكاوى',
              message: 'أول ما عميل يشتكي على طلب هتلاقيها هنا.',
            );
          }
          final open = rows
              .where((r) => '${r['status']}' == 'open' || '${r['status']}' == 'in_progress')
              .length;
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              D1Stat(
                label: 'مستنية رد',
                value: formatNumberAr(open),
                tone: open > 0 ? D1StatTone.bad : D1StatTone.good,
              ),
              const SizedBox(height: D1.gap),
              for (final r in rows) ...[
                D1RowCard(
                  title: _kindAr('${r['kind'] ?? ''}'),
                  subtitle: [
                    if ('${r['order_number'] ?? ''}'.isNotEmpty)
                      'طلب ${r['order_number']}',
                    '${r['description'] ?? ''}',
                  ].join(' · '),
                  status: d1StatusAr('${r['status'] ?? ''}'),
                  amount: _ageAr(r['created_at']),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => D1ManagerComplaintScreen(
                          complaintId: '${r['id'] ?? ''}'),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
  }

  /// نوع الشكوى بالعربي — القيم من `complaints.kind`.
  static String _kindAr(String kind) => switch (kind) {
        'quality' => 'عيب صناعة',
        'delay' => 'تأخير',
        'delivery' => 'مشكلة تسليم',
        'price' => 'خلاف على السعر',
        'other' => 'شكوى عامة',
        _ => kind.isEmpty ? 'شكوى' : kind,
      };

  /// عمر الشكوى — اللي بيحدد الاستعجال.
  static String _ageAr(Object? iso) {
    final raw = '${iso ?? ''}';
    if (raw.isEmpty) return '—';
    final at = DateTime.tryParse(raw);
    if (at == null) return '—';
    final days = DateTime.now().difference(at).inDays;
    if (days <= 0) return 'النهاردة';
    if (days == 1) return 'امبارح';
    return 'من ${formatNumberAr(days)} يوم';
  }

  static List<Map<String, dynamic>> _rows(dynamic raw) {
    if (raw is List) {
      return [
        for (final r in raw)
          if (r is Map) r.cast<String, dynamic>(),
      ];
    }
    if (raw is Map) {
      return [raw.cast<String, dynamic>()];
    }
    return const [];
  }

  static String _money(Map<String, dynamic> row) {
    final v = row['total'] ?? row['amount_egp'] ?? row['paid'];
    if (v is num && v > 0) return formatEgpAr(v);
    return '';
  }
}
