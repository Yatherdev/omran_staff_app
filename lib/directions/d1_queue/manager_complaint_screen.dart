// اتجاه ١ — شكوى واحدة: إيه المشكلة، على أنهي طلب، والرد بيقول إيه.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_labels.dart';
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
    return D1Scaffold(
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
          final photos = (c['photo_paths'] as List?) ?? const [];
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
                            complaintKindAr('${c['kind'] ?? ''}'),
                            style: StaffText.of(context)
                                .s(16, FontWeight.w700, AppColors.heading),
                          ),
                          const SizedBox(height: 8),
                          D1Row(
                              label: 'الطلب',
                              value: '${c['order_number'] ?? '—'}',
                              ltr: true),
                          D1Row(
                              label: 'التاريخ',
                              value: formatDateArOr('${c['created_at'] ?? ''}')),
                          D1Row(
                              label: 'الحالة',
                              value: d1StatusAr('${c['status'] ?? ''}')),
                          D1Row(
                              label: 'صور',
                              value: formatNumberAr(
                                  ((c['photo_paths'] as List?) ?? const []).length)),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    const D1SectionTitle(title: 'الشكوى', hint: 'كلام العميل'),
                    D1Card(
                      child: Text(
                        '${c['description'] ?? ''}'.trim().isEmpty
                            ? 'العميل مكتبش وصف — الصور هي اللي بتوضح.'
                            : '${c['description']}',
                        style: StaffText.of(context)
                            .s(13, FontWeight.w400, AppColors.staffQuietText),
                      ),
                    ),
                    if (photos.isNotEmpty) ...[
                      const SizedBox(height: D1.gap),
                      const D1SectionTitle(
                          title: 'صور الشكوى', hint: 'اللي العميل رفعها'),
                      D1Card(
                        child: D1PhotoStrip(
                          paths: [for (final p in photos) '$p'],
                          onTap: (i) => staffToast(
                              context, 'بتفتح صورة ${formatNumberAr(i + 1)}',
                              kind: StaffToastKind.info),
                        ),
                      ),
                    ],
                    if ('${c['staff_note'] ?? ''}'.trim().isNotEmpty) ...[
                      const SizedBox(height: D1.gap),
                      const D1SectionTitle(title: 'ملاحظة الفريق', hint: 'اتكتبت قبل كده'),
                      D1Card(
                        child: Text(
                          '${c['staff_note']}',
                          style: StaffText.of(context)
                              .s(13, FontWeight.w400, AppColors.staffQuietText),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              D1NextAction(
                action: 'رد على الشكوى',
                reason: '${c['customer_name'] ?? 'عميل'} مستني رد',
                cta: 'رد',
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
