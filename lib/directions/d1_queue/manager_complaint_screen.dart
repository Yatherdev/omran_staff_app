// اتجاه ١ — شكوى واحدة: إيه المشكلة، على أنهي طلب، والرد بيقول إيه.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerComplaintScreen extends ConsumerWidget {
  const D1ManagerComplaintScreen({super.key, this.complaintId = ''});

  final String complaintId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(employeeComplaintsProvider);
    return StaffScaffold(
      appBar: const StaffAppBar(title: 'شكوى', subtitle: 'التفاصيل والرد'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(employeeComplaintsProvider),
        ),
        data: (rows) {
          if (rows.isEmpty) {
            return const D1Empty(title: 'مفيش شكاوى', message: 'مفيش شكاوى مفتوحة.');
          }
          final c = rows.firstWhere(
            (r) => '${r['id']}' == complaintId,
            orElse: () => rows.first,
          );
          final photos = (c['photos'] as List?) ?? const [];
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
                            '${c['subject'] ?? 'شكوى'}',
                            style: StaffText.of(context)
                                .s(16, FontWeight.w700, AppColors.heading),
                          ),
                          const SizedBox(height: 8),
                          D1Row(label: 'العميل', value: '${c['customer_name'] ?? '—'}'),
                          D1Row(label: 'الطلب', value: '${c['order_number'] ?? '—'}'),
                          D1Row(
                            label: 'التاريخ',
                            value: formatDateArOr('${c['created_at'] ?? ''}'),
                          ),
                          D1Row(label: 'الحالة', value: d1StatusAr('${c['status'] ?? ''}')),
                          D1Row(label: 'صور', value: formatNumberAr(photos.length)),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    const D1SectionTitle(title: 'الرد المقترح', hint: 'قبل ما تبعته'),
                    D1Card(
                      child: Text(
                        'نعتذر عن اللي حصل، وفريقنا هيراجع الطلب ويرجع لك خلال ٢٤ ساعة بموعد الزيارة.',
                        style: StaffText.of(context)
                            .s(13, FontWeight.w400, AppColors.staffQuietText),
                      ),
                    ),
                  ],
                ),
              ),
              D1NextAction(
                action: 'رد على الشكوى',
                reason: '${c['customer_name'] ?? 'عميل'} مستني رد',
                onPressed: () => staffToast(
                  context,
                  'الرد اتبعت',
                  kind: StaffToastKind.ok,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
