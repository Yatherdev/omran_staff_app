// اتجاه ١ — الشكاوى: اللي مفتوح الأول، وبعده اللي اتقفل.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_comm_screens.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_labels.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';
import 'manager_complaint_screen.dart';

class D1ManagerComplaintsScreen extends ConsumerWidget {
  const D1ManagerComplaintsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(employeeComplaintsProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'الشكاوى', subtitle: 'المفتوح الأول'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(employeeComplaintsProvider),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const D1Empty(
              title: 'مفيش شكاوى',
              message: 'أول ما يوصل شكوى هتظهر هنا.',
            );
          }
          // المفتوح وقيد المعالجة فوق — دول اللي محتاجين فعل.
          int rank(Map<String, dynamic> c) => switch (c['status']) {
                'open' => 0,
                'in_progress' => 1,
                _ => 2,
              };
          final sorted = [...list]..sort((a, b) {
              final byState = rank(a).compareTo(rank(b));
              if (byState != 0) return byState;
              return '${b['created_at']}'.compareTo('${a['created_at']}');
            });
          final open = list.where((c) => c['status'] == 'open').length;
          final working = list.where((c) => c['status'] == 'in_progress').length;
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              Row(
                children: [
                  Expanded(
                    child: D1Stat(
                      label: 'مفتوحة',
                      value: formatCountAr(open),
                      tone: open > 0 ? D1StatTone.bad : D1StatTone.good,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                      child: D1Stat(
                          label: 'قيد المعالجة', value: formatCountAr(working))),
                  const SizedBox(width: 10),
                  Expanded(
                      child: D1Stat(
                          label: 'الكل', value: formatCountAr(list.length))),
                ],
              ),
              const SizedBox(height: D1.gap),
              for (final c in sorted) ...[
                D1RowCard(
                  title: (c['order_number'] ?? 'استفسار عام').toString(),
                  subtitle: [
                    complaintKindAr(c['kind']?.toString()),
                    '${c['description'] ?? ''}',
                  ].where((s) => s.isNotEmpty).join(' · '),
                  status: complaintStatusAr(c['status']?.toString()),
                  amount: '',
                  flag: _photoFlag(c),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => D1ManagerComplaintScreen(
                          complaintId: '${c['id'] ?? ''}'),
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

  /// عدد الصور — بيبان بس لو فيه صور، ومكتوب بالعربي.
  static String _photoFlag(Map<String, dynamic> c) {
    final photos = complaintPhotoPaths(c['photo_paths']);
    final n = photos.length;
    return switch (n) {
      0 => '',
      1 => 'صورة واحدة',
      2 => 'صورتين',
      >= 3 && <= 10 => '${formatCountAr(n)} صور',
      _ => '${formatCountAr(n)} صورة',
    };
  }
}
