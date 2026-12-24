// المعاينة على شاشة الطلب: الحجز، وميعاده، والنتيجة.
//
// الطلب اللي محتاج معاينة أو عنده معاينة متسجلة لازم الموظف يشوفها من شاشة
// الطلب نفسه، مش يروح يدوّر عليها في قايمة الحجوزات.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/manager/manager_followup_repository.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';
import 'manager_booking_detail_screen.dart';

class D1OrderInspection extends ConsumerWidget {
  const D1OrderInspection({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerBookingsProvider).valueOrNull;
    if (data == null) return const SizedBox.shrink();
    // آخر معاينة على الطلب (مش حجز تسليم ولا استلام).
    final mine = [
      for (final b in data)
        if ('${b['request_id'] ?? ''}' == orderId &&
            '${b['kind'] ?? ''}' == 'inspection')
          b,
    ];
    if (mine.isEmpty) return const SizedBox.shrink();
    final b = mine.first;
    final status = '${b['status'] ?? ''}';
    final done = status == 'done' || status == 'completed';
    final cancelled = status == 'cancelled' || status == 'no_show';
    final at = DateTime.tryParse('${b['scheduled_at'] ?? ''}');
    final proposedDate = '${b['proposed_date'] ?? ''}'.trim();
    final proposedTime = '${b['proposed_time'] ?? ''}'.trim();
    final outcome = '${b['outcome_note'] ?? ''}'.trim();
    final note = '${b['inspection_note'] ?? ''}'.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        D1SectionTitle(
          title: 'المعاينة',
          hint: done
              ? 'خلصت'
              : cancelled
                  ? 'اتلغت'
                  : 'مستنية',
        ),
        D1Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              D1Row(label: 'الحالة', value: d1StatusAr(status), strong: true),
              D1Row(
                label: 'الموعد',
                value: at == null
                    ? 'لسه مش متحدد'
                    : '${formatDateAr(at.toIso8601String())} · ${formatTimeAr(at.toIso8601String())}',
              ),
              if (proposedDate.isNotEmpty)
                D1Row(
                  label: 'ميعاد مقترح',
                  value: proposedTime.isEmpty
                      ? proposedDate
                      : '$proposedDate · $proposedTime',
                ),
              if (note.isNotEmpty) D1Row(label: 'السبب', value: note),
              if (outcome.isNotEmpty)
                D1Row(label: 'نتيجة المعاينة', value: outcome, strong: true),
              const SizedBox(height: 10),
              D1RunButton(
                label: done ? 'افتح تفاصيل المعاينة' : 'افتح المعاينة وسجّل',
                filled: false,
                done: '',
                run: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => D1ManagerBookingDetailScreen(
                        bookingId: '${b['id'] ?? ''}',
                      ),
                    ),
                  );
                  ref.invalidate(managerBookingsProvider);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}
