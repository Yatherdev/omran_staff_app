// اتجاه ١ — الحجوزات.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_clock.dart';
import '../../../core/formatters.dart';
import '../../presentation/staff/manager/manager_followup_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';
import 'manager_booking_detail_screen.dart';

class D1ManagerBookingsScreen extends ConsumerWidget {
  const D1ManagerBookingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerBookingsProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'الحجوزات', subtitle: 'المعاينات والتركيب'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(managerBookingsProvider),
        ),
        data: (raw) {
          final list = _asList(raw);
          if (list.isEmpty) {
            return const D1Empty(title: 'مفيش حاجة هنا', message: 'الحجز المتعارض بيوقف الفني.');
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              D1Card(
                child: Row(
                  children: [
                    D1Stat(label: 'مواعيد', value: formatNumberAr(list.length)),
                    const SizedBox(width: 12),
                    D1Stat(
                      label: 'مستني تأكيد',
                      value: formatNumberAr(
                        list.where((r) => _waitingAr('${r['status'] ?? ''}')).length,
                      ),
                      tone: D1StatTone.bad,
                    ),
                    const SizedBox(width: 12),
                    D1Stat(
                      label: 'فات ميعادها',
                      value: formatNumberAr(
                        list.where((r) => _flagAr(r) == 'فات الميعاد').length,
                      ),
                      tone: D1StatTone.bad,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: D1.gap),
              for (final row in list.take(30)) ...[
                D1RowCard(
                  title: '${row['customer_name'] ?? row['order_number'] ?? '—'}',
                  subtitle: [
                    d1BookingKindAr('${row['kind'] ?? ''}'),
                    formatDateAr('${row['scheduled_at'] ?? ''}'),
                    formatTimeAr('${row['scheduled_at'] ?? ''}'),
                    // عنوان المعاينة هو اللي الفني بيروحه — بيبان في القايمة
                    // من غير ما يفتح الحجز.
                    if ('${row['kind'] ?? ''}' == 'inspection')
                      '${row['address_ar'] ?? ''}'.trim(),
                  ].where((x) => x.isNotEmpty).join(' · '),
                  status: d1StatusAr('${row['status'] ?? ''}'),
                  amount: '',
                  flag: _flagAr(row),
                  // الضغط بيفتح الحجز نفسه: التأكيد والإلغاء هناك
                  // (staffConfirmBooking) — مش توست.
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => D1ManagerBookingDetailScreen(
                          bookingId: '${row['id'] ?? ''}'),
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

}

/// bookings.status في القاعدة: requested / confirmed / done / cancelled.
/// «pending» مش حالة موجودة — كانت بتخلي عدّاد «مستني تأكيد» صفر دايمًا.
bool _waitingAr(String status) => status == 'requested' || status == 'pending';

/// علم الكارت: المعاينة اللي الطلب مستنيها أهم من «مستني تأكيد»،
/// لأن الطلب واقف عليها.
String _flagAr(Map<String, dynamic> row) {
  final status = '${row['status'] ?? ''}';
  // «فات» بتتحسب في القراءة: الميعاد عدّى والحجز لسه مفتوح.
  final at = DateTime.tryParse('${row['scheduled_at'] ?? ''}')?.toLocal();
  // «فات» = ميعاد اتأكد وعدّى من غير تنفيذ. الطلب اللي لسه «مطلوب» مش
  // ميعاد فايت — لسه محتاج تأكيد، وعلمه مختلف.
  if (status == 'confirmed' && at != null && at.isBefore(appNow())) {
    return 'فات الميعاد';
  }
  if (status == 'requested' && row['rescheduled_at'] != null) {
    return 'اتغيّر — مستني تأكيد';
  }
  if (!_waitingAr(status)) return '';
  if ('${row['kind'] ?? ''}' == 'inspection' && row['needs_inspection'] == true) {
    return 'محتاج معاينة';
  }
  return 'مستني تأكيد';
}
