// اتجاه ١ — حجز واحد: مين، إمتى، فين، ومستني إيه مني.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/manager/manager_followup_repository.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerBookingDetailScreen extends ConsumerWidget {
  const D1ManagerBookingDetailScreen({super.key, this.bookingId = ''});

  final String bookingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerBookingsProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'حجز', subtitle: 'التفاصيل والموعد'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(managerBookingsProvider),
        ),
        data: (rows) {
          if (rows.isEmpty) {
            return const D1Empty(title: 'مفيش حجوزات', message: 'مفيش مواعيد متسجلة.');
          }
          final b = rows.firstWhere(
            (r) => '${r['id']}' == bookingId,
            orElse: () => rows.first,
          );
          final at = DateTime.tryParse('${b['scheduled_at'] ?? ''}');
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  children: [
                    D1Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${b['customer_name'] ?? 'عميل'}',
                            style: StaffText.of(context)
                                .s(16, FontWeight.w700, AppColors.heading),
                          ),
                          const SizedBox(height: 8),
                          D1Row(label: 'النوع', value: d1BookingKindAr('${b['kind'] ?? ''}')),
                          D1Row(
                            label: 'الموعد',
                            value: at == null
                                ? '—'
                                : '${formatDateAr(at.toIso8601String())} · ${formatTimeAr(at.toIso8601String())}',
                          ),
                          D1Row(label: 'الطلب', value: '${b['order_number'] ?? '—'}'),
                          D1Row(label: 'الحالة', value: d1StatusAr('${b['status'] ?? ''}')),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    const D1SectionTitle(title: 'قبل الموعد', hint: 'اللي لازم يتأكد'),
                    D1Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          _Check(text: 'الفريق عارف العنوان'),
                          _Check(text: 'العميل أكّد الميعاد'),
                          _Check(text: 'العدد والأدوات اتظبطوا'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                decoration: const BoxDecoration(
                  color: AppColors.staffCard,
                  border: Border(top: BorderSide(color: AppColors.staffBorder)),
                ),
                padding: const EdgeInsets.fromLTRB(D1.gutter, 10, D1.gutter, 12),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      // الأساسي (تأكيد) يمين، والإلغاء شمال. والحجز الملغي
                      // أو اللي خلص مفيش فيه أزرار، والمؤكد مفيش فيه تأكيد تاني.
                      if (b['status'] != 'confirmed' && !_closedStatus(b['status']))
                        Expanded(
                          child: D1RunButton(
                            label: 'أكّد الحجز',
                            done: 'الحجز اتأكد',
                            run: () async {
                              await staffConfirmBooking(
                                bookingId: '${b['id'] ?? ''}',
                                confirm: true,
                              );
                              ref.invalidate(managerBookingsProvider);
                            },
                          ),
                        ),
                      if (b['status'] != 'confirmed' &&
                          !_closedStatus(b['status']) &&
                          !_closedStatus(b['status']))
                        const SizedBox(width: 8),
                      if (!_closedStatus(b['status']))
                        Expanded(
                          child: D1RunButton(
                            label: 'ألغي الحجز',
                            filled: false,
                            done: 'الحجز اتلغى',
                            run: () async {
                              await staffConfirmBooking(
                                bookingId: '${b['id'] ?? ''}',
                                confirm: false,
                              );
                              ref.invalidate(managerBookingsProvider);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Check extends StatelessWidget {
  const _Check({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(Icons.check_circle_outline, size: 16, color: AppColors.staffOkText),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: StaffText.of(context).s(13, FontWeight.w400, AppColors.heading),
            ),
          ),
        ],
      ),
    );
  }
}

/// الحالتين اللي مفيش بعدهم إجراء: خلص أو اتلغى.
bool _closedStatus(dynamic status) =>
    status == 'done' || status == 'cancelled';
