// اتجاه ١ — تقويم الحجوزات: الأيام الجاية، وكام موعد في كل يوم.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/manager/manager_followup_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';
import 'manager_booking_detail_screen.dart';

class D1ManagerBookingsCalendarScreen extends ConsumerWidget {
  const D1ManagerBookingsCalendarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerBookingsProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'تقويم الحجوزات', subtitle: 'المواعيد بالشهر'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(managerBookingsProvider),
        ),
        data: (rows) {
          if (rows.isEmpty) {
            return const D1Empty(title: 'مفيش حجوزات', message: 'مفيش مواعيد في الفترة دي.');
          }
          final byDay = <DateTime, List<Map<String, dynamic>>>{};
          for (final r in rows) {
            final at = DateTime.tryParse('${r['scheduled_at'] ?? ''}');
            if (at == null) continue;
            final day = DateTime(at.year, at.month, at.day);
            byDay.putIfAbsent(day, () => []).add(r);
          }
          final days = byDay.keys.toList()..sort();
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  children: [
                    D1Card(
                      child: Row(
                        children: [
                          D1Stat(label: 'مواعيد', value: formatNumberAr(rows.length)),
                          const SizedBox(width: 18),
                          D1Stat(label: 'أيام فيها مواعيد', value: formatNumberAr(days.length)),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    for (final day in days) ...[
                      D1SectionTitle(
                        title: _dayAr(day),
                        hint: '${formatNumberAr(byDay[day]!.length)} موعد',
                      ),
                      for (final b in byDay[day]!)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: D1RowCard(
                            title: '${b['customer_name'] ?? 'عميل'}',
                            subtitle: [
                              d1BookingKindAr('${b['kind'] ?? ''}'),
                              formatTimeAr('${b['scheduled_at'] ?? ''}'),
                            ].join(' · '),
                            status: d1StatusAr('${b['status'] ?? ''}'),
                            amount: '',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => D1ManagerBookingDetailScreen(
                                    bookingId: '${b['id'] ?? ''}'),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
              D1NextAction(
                cta: 'راجع',
                action: 'راجع مواعيد بكرة',
                reason: days.isEmpty
                    ? 'مفيش مواعيد'
                    : '${formatNumberAr(byDay[days.first]!.length)} موعد في ${_dayAr(days.first)}',
                onPressed: () => staffToast(
                  context,
                  'بتفتح التقويم',
                  kind: StaffToastKind.info,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
  /// «الأحد ٢١ ديسمبر» — اسم اليوم والتاريخ.
  static String _dayAr(DateTime d) {
    const names = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
    return '${names[d.weekday - 1]} ${formatDateAr(d.toIso8601String())}';
  }

}
