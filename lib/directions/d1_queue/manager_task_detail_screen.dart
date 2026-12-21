// اتجاه ١ — مهمة واحدة: مين، إمتى، وعلى أنهي طلب، وإيه اللي ناقص فيها.
//
// على التابلت بتتقسم عمودين: المهمة نفسها يمين، والطلب المرتبط بيها شمال —
// عشان الفراغ يمتلي بحاجة الموظف محتاجها فعلًا، مش بجُمل.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_repository.dart';

import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_split.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerTaskDetailScreen extends ConsumerWidget {
  const D1ManagerTaskDetailScreen({super.key, this.taskId = ''});

  final String taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerTasksProvider);
    final orders = ref.watch(managerOrdersProvider);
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
          final number = '${t['order_number'] ?? ''}';
          final order = (orders.valueOrNull ?? const <EmployeeOrder>[])
              .where((o) => o.orderNumber == number)
              .firstOrNull;

          return Column(
            children: [
              Expanded(
                child: D1Split(
                  primary: [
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
                          D1Row(label: 'الطلب', value: number.isEmpty ? '—' : number),
                          D1Row(
                            label: 'الموعد',
                            value: late ? '${_dueAr(due)} · متأخر' : _dueAr(due),
                            strong: late,
                          ),
                          D1Row(label: 'الحالة', value: d1StatusAr('${t['status'] ?? ''}')),
                        ],
                      ),
                    ),
                    const D1SectionTitle(title: 'الطلب المرتبط', hint: 'عشان تتابع بدقة'),
                    if (order == null)
                      const D1Empty(
                        title: 'مفيش طلب مرتبط',
                        message: 'المهمة دي مش مربوطة بطلب.',
                      )
                    else
                      D1Card(
                        child: Column(
                          children: [
                            D1Row(
                              label: 'العميل',
                              value: order.customerName.isEmpty ? '—' : order.customerName,
                            ),
                            D1Row(
                              label: 'المرحلة',
                              value: order.stageLabel.isEmpty ? '—' : order.stageLabel,
                            ),
                            D1Row(
                              label: 'الإجمالي',
                              value: order.total > 0 ? formatEgpAr(order.total) : '—',
                            ),
                            D1Row(
                              label: 'المتبقي',
                              value: order.remaining > 0
                                  ? formatEgpAr(order.remaining)
                                  : 'متغطي',
                              strong: order.remaining > 0,
                            ),
                          ],
                        ),
                      ),
                  ],
                  secondary: [
                    const D1SectionTitle(title: 'اللي محتاج تدخّل', hint: 'قرار واحد'),
                    D1Card(
                      child: Column(
                        children: [
                          D1Row(
                            label: 'مستني من',
                            value: d1StatusAr('${t['status'] ?? ''}'),
                          ),
                          D1Row(
                            label: 'متبقي',
                            value: late ? 'فات الموعد' : _dueAr(due),
                            strong: late,
                          ),
                          D1Row(
                            label: 'آخر رسالة',
                            value: order?.lastMessage ?? '—',
                          ),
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
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('الخطوة الجاية',
                                style: StaffText.of(context)
                                    .s(11, FontWeight.w400, AppColors.staffLabel)),
                            const SizedBox(height: 2),
                            Text(
                              late ? 'كلّم المسؤول وقفلها' : 'تابعها وقفلها',
                              style: StaffText.of(context)
                                  .s(14, FontWeight.w700, AppColors.heading),
                            ),
                            Text(
                              late ? 'فات موعدها · $number' : '${_dueAr(due)} · $number',
                              style: StaffText.of(context)
                                  .s(11, FontWeight.w400, AppColors.staffQuietText),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 130,
                        child: D1RunButton(
                          label: 'اقفل المهمة',
                          done: 'المهمة اتقفلت',
                          run: () async {
                            await staffCloseTask('${t['id'] ?? ''}');
                            ref.invalidate(managerTasksProvider);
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

  static String _dueAr(DateTime? d) {
    if (d == null) return 'من غير موعد';
    final diff = d.difference(DateTime.now()).inDays;
    if (diff < 0) return 'فات موعدها ${formatNumberAr(-diff)} يوم';
    if (diff == 0) return 'النهاردة';
    return 'باقي ${formatNumberAr(diff)} يوم';
  }
}
