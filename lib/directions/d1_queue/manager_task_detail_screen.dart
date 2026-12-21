// اتجاه ١ — مهمة واحدة: مين مسؤول عنها، ومستنية إيه، وفات موعدها ولا لأ.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerTaskDetailScreen extends ConsumerWidget {
  const D1ManagerTaskDetailScreen({super.key, this.taskId = ''});

  final String taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerTasksProvider);
    return StaffScaffold(
      appBar: const StaffAppBar(title: 'مهمة', subtitle: 'مستنية إيه ومين مسؤول'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(managerTasksProvider),
        ),
        data: (rows) {
          if (rows.isEmpty) {
            return const D1Empty(title: 'مفيش مهام', message: 'مفيش حاجة مفتوحة دلوقتي.');
          }
          final t = rows.firstWhere(
            (r) => '${r['id']}' == taskId,
            orElse: () => rows.first,
          );
          final due = DateTime.tryParse('${t['due_at'] ?? ''}');
          final late = due != null && due.isBefore(DateTime.now());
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
                            '${t['title'] ?? 'مهمة'}',
                            style: StaffText.of(context)
                                .s(16, FontWeight.w700, AppColors.heading),
                          ),
                          const SizedBox(height: 8),
                          D1Row(label: 'النوع', value: '${t['kind'] ?? '—'}'),
                          D1Row(
                            label: 'الطلب',
                            value: '${t['order_number'] ?? '—'}',
                          ),
                          D1Row(
                            label: 'الموعد',
                            value: late ? '${_dueAr(due)} · متأخر' : _dueAr(due),
                            strong: late,
                          ),
                          D1Row(label: 'الحالة', value: d1StatusAr('${t['status'] ?? ''}')),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    const D1SectionTitle(title: 'المطلوب', hint: 'عشان تتابع بدقة'),
                    D1Card(
                      child: Text(
                        late
                            ? 'المهمة فات موعدها. كلّم المسؤول وحدّد موعد جديد النهاردة.'
                            : 'المهمة في موعدها. تابعها قبل الموعد بيوم.',
                        style: StaffText.of(context)
                            .s(13, FontWeight.w400, AppColors.staffQuietText),
                      ),
                    ),
                  ],
                ),
              ),
              D1NextAction(
                action: late ? 'كلّم المسؤول' : 'تابع المهمة',
                reason: late ? 'فات موعدها' : _dueAr(due),
                onPressed: () => staffToast(
                  context,
                  'بتفتح متابعة ${t['title'] ?? 'المهمة'}',
                  kind: StaffToastKind.info,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  static String _dueAr(DateTime? d) {
    if (d == null) return 'من غير موعد';
    final diff = d.difference(DateTime.now()).inDays;
    if (diff < 0) return 'فات موعدها ${formatNumberAr(-diff)} يوم';
    if (diff == 0) return 'النهاردة';
    return 'باقي ${formatNumberAr(diff)} يوم';
  }
}
