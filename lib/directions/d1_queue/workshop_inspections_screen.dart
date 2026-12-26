// حجوزات المعاينة — شاشة الورشة.
//
// الورشة مش بتتفاوض على الميعاد: الخبير هو اللي بيأكده. هنا الورشة بتشوف
// المواعيد المؤكدة بس — واللي اتغيّر — عشان تنزل تعاين. والمواعيد اللي
// عدّى وقتها بتبان «فات» بعلامة حمرا، لأن سكوتها أخطر من زحمتها.
//
// كل الداتا من `bookings` + `profiles` + `requests` عن طريق
// `managerBookingsProvider` — مفيش أي رقم مكتوب هنا.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_clock.dart';
import '../../core/formatters.dart';
import '../../core/phone_call.dart';
import '../../core/theme/theme.dart';
import '../../presentation/staff/manager/manager_followup_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_widgets.dart';
import 'manager_booking_detail_screen.dart';

class WorkshopInspectionsScreen extends ConsumerWidget {
  const WorkshopInspectionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerBookingsProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(
        title: 'حجوزات المعاينة',
        subtitle: 'المؤكد واللي اتغيّر — الأقرب الأول',
      ),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(managerBookingsProvider),
        ),
        data: (all) {
          final rows = _workshopRows(all);
          if (rows.isEmpty) {
            return const D1Empty(
              title: 'مفيش معاينات مؤكدة',
              message: 'أول ما الخبير يأكد ميعاد، هيظهر هنا بالعنوان والتاريخ.',
            );
          }
          final missed = rows.where((r) => r.missed).length;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              _summary(rows.length, missed),
              const SizedBox(height: 12),
              for (final row in rows) ...[
                _card(context, row),
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _summary(int total, int missed) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.staffCard,
        border: Border.all(color: AppColors.staffBorder),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _stat('مواعيد جاية', total - missed, AppColors.heading),
          const SizedBox(width: 20),
          _stat('فاتت', missed, missed > 0 ? AppColors.error : AppColors.muted),
        ],
      ),
    );
  }

  Widget _stat(String label, int value, Color color) {
    return Row(
      children: [
        Text(
          formatNumberAr(value),
          style: TextStyle(
            fontFamily: 'IBMPlexSansArabic',
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: color,
            height: 1.1,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'IBMPlexSansArabic',
            fontSize: 12,
            color: AppColors.muted,
            height: 1.1,
          ),
        ),
      ],
    );
  }

  Widget _card(BuildContext context, _WorkshopRow row) {
    return Material(
      color: AppColors.staffCard,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => D1ManagerBookingDetailScreen(
              bookingId: '${row.raw['id'] ?? ''}',
            ),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.staffBorder),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      row.customerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'IBMPlexSansArabic',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.heading,
                        height: 1.2,
                      ),
                    ),
                  ),
                  if (row.missed)
                    _chip('فات', AppColors.staffBadFill, AppColors.staffBadText)
                  else if (row.rescheduled)
                    _chip('اتغيّر — مستني تأكيد', AppColors.staffAmberFill,
                        AppColors.staffAmberText)
                  else
                    _chip('مؤكد', AppColors.staffOkFill, AppColors.staffOkText),
                  const SizedBox(width: 8),
                  CallButton(phone: row.phone, size: 18),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.place_outlined,
                      size: 15, color: AppColors.muted),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      row.address.isEmpty ? 'مفيش عنوان مسجل' : row.address,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'IBMPlexSansArabic',
                        fontSize: 12,
                        color: AppColors.muted,
                        height: 1.2,
                      ),
                    ),
                  ),
                  if (row.hasLocation)
                    IconButton(
                      onPressed: () => _openMap(context, row),
                      icon: const Icon(Icons.map_outlined,
                          size: 18, color: AppColors.accent),
                      tooltip: 'افتح الموقع',
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
              if (row.confirmedByName.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  'أكّده: ${row.confirmedByName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'IBMPlexSansArabic',
                    fontSize: 11,
                    color: AppColors.muted,
                    height: 1.2,
                  ),
                ),
              ],
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    row.orderNumber,
                    style: const TextStyle(
                      fontFamily: 'IBMPlexSansArabic',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.staffTableText,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      row.whenAr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'IBMPlexSansArabic',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: row.missed ? AppColors.error : AppColors.heading,
                        height: 1.2,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, Color fill, Color text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'IBMPlexSansArabic',
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: text,
          height: 1.1,
        ),
      ),
    );
  }

  Future<void> _openMap(BuildContext context, _WorkshopRow row) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${row.lat},${row.lng}',
    );
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      staffToast(context, 'مش قادر يفتح الخريطة على الجهاز ده',
          kind: StaffToastKind.error);
    }
  }

  /// المؤكد واللي اتغيّر — مرتب بالتاريخ، والفات الأول.
  List<_WorkshopRow> _workshopRows(List<Map<String, dynamic>> all) {
    final now = appNow();
    final rows = <_WorkshopRow>[];
    for (final b in all) {
      if ('${b['kind']}' != 'inspection') continue;
      final status = '${b['status']}';
      if (status != 'confirmed' && status != 'requested') continue;
      // المطلوب اللي لسه ما اتأكدش مش شغل الورشة — إلا لو كان اتغيّر بعد تأكيد.
      if (status == 'requested' && b['rescheduled_at'] == null) continue;
      final at = DateTime.tryParse('${b['scheduled_at'] ?? ''}')?.toLocal();
      if (at == null) continue;
      rows.add(
        _WorkshopRow(
          raw: b,
          customerName: '${b['customer_name'] ?? '—'}',
          phone: '${b['phone'] ?? ''}',
          address: '${b['address_ar'] ?? ''}',
          orderNumber: '${b['order_number'] ?? '—'}',
          at: at,
          missed: status == 'confirmed' && at.isBefore(now),
          rescheduled: b['rescheduled_at'] != null,
          confirmedByName: '${b['confirmed_by_name'] ?? ''}',
          lat: (b['lat'] as num?)?.toDouble(),
          lng: (b['lng'] as num?)?.toDouble(),
        ),
      );
    }
    rows.sort((a, b) {
      if (a.missed != b.missed) return a.missed ? -1 : 1;
      return a.at.compareTo(b.at);
    });
    return rows;
  }
}

class _WorkshopRow {
  _WorkshopRow({
    required this.raw,
    required this.customerName,
    required this.phone,
    required this.address,
    required this.orderNumber,
    required this.at,
    required this.missed,
    required this.rescheduled,
    required this.confirmedByName,
    required this.lat,
    required this.lng,
  });

  final Map<String, dynamic> raw;
  final String customerName;
  final String phone;
  final String address;
  final String orderNumber;
  final DateTime at;
  final bool missed;
  final bool rescheduled;
  final String confirmedByName;
  final double? lat;
  final double? lng;

  bool get hasLocation => lat != null && lng != null;

  String get whenAr {
    final now = appNow();
    final day = DateTime(at.year, at.month, at.day);
    final today = DateTime(now.year, now.month, now.day);
    final diff = day.difference(today).inDays;
    final dayAr = switch (diff) {
      0 => 'النهاردة',
      1 => 'بكرة',
      -1 => 'أمس',
      _ => '${formatNumberAr(at.day)}/${formatNumberAr(at.month)}',
    };
    final clock = formatTimeAr(at.toIso8601String());
    return '$dayAr · $clock';
  }
}
