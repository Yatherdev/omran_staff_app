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
                child: LayoutBuilder(
                  builder: (context, box) {
                    final wide = box.maxWidth >= 905;
                    final taskCard = D1Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          Text(
                            '${t['title'] ?? 'مهمة'}',
                            style: StaffText.of(context)
                                .s(16, FontWeight.w700, AppColors.heading),
                          ),
                          const SizedBox(height: 8),
                          D1Row(label: 'النوع', value: '${t['kind'] ?? '—'}', dense: true),
                          D1Row(label: 'الطلب', value: number.isEmpty ? '—' : number, dense: true),
                          D1Row(
                            label: 'الموعد',
                            value: late ? '${_dueAr(due)} · متأخر' : _dueAr(due),
                            strong: late,
                            dense: true,
                          ),
                          D1Row(label: 'الحالة', value: d1StatusAr('${t['status'] ?? ''}'), dense: true),
                          const SizedBox(height: 8),
                          Text(
                            'خطواتها',
                            style: StaffText.of(context)
                                .s(12, FontWeight.w600, AppColors.staffLabel),
                          ),
                          const SizedBox(height: 6),
                          for (final step in _stepsAr('${t['kind'] ?? ''}'))
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Row(
                                children: [
                                  Icon(Icons.circle_outlined,
                                      size: 12, color: AppColors.staffLabel),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      step,
                                      style: StaffText.of(context)
                                          .s(12.5, FontWeight.w400, AppColors.heading),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    );
                    final needCard = D1Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          Text(
                            'اللي محتاج تدخّل',
                            style: StaffText.of(context)
                                .s(13, FontWeight.w700, AppColors.heading),
                          ),
                          const SizedBox(height: 6),
                          D1Row(
                            label: 'مستني من',
                            value: d1StatusAr('${t['status'] ?? ''}'),
                            dense: true,
                          ),
                          D1Row(
                            label: 'متبقي',
                            value: late ? 'فات الموعد' : _dueAr(due),
                            strong: late,
                            dense: true,
                          ),

                          if (order != null) ...[
                            const Divider(height: 20),
                            D1Row(
                              label: 'العميل',
                              dense: true,
                              value: order.customerName.isEmpty ? '—' : order.customerName,
                            ),
                            D1Row(
                              label: 'المرحلة',
                              dense: true,
                              value: order.stageLabel.isEmpty ? '—' : order.stageLabel,
                            ),
                            D1Row(
                              label: 'الإجمالي',
                              dense: true,
                              value: order.total > 0 ? formatEgpAr(order.total) : '—',
                            ),
                            D1Row(
                              label: 'المدفوع',
                              dense: true,
                              value: order.paid > 0 ? formatEgpAr(order.paid) : '—',
                            ),
                            D1Row(
                              label: 'المتبقي',
                              dense: true,
                              value: order.remaining > 0
                                  ? formatEgpAr(order.remaining)
                                  : 'متغطي',
                              strong: order.remaining > 0,
                            ),
                            D1Row(label: 'آخر رسالة', value: order.lastMessage, dense: true),
                          ],
                        ],
                      ),
                    );
                    if (!wide) {
                      return ListView(
                        padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                        children: [taskCard, const SizedBox(height: 12), needCard],
                      );
                    }
                    final siblings = order == null
                        ? const <EmployeeOrder>[]
                        : (orders.valueOrNull ?? const <EmployeeOrder>[])
                            .where((o) =>
                                o.customerName == order.customerName &&
                                o.id != order.id)
                            .toList();
                    // عمود واحد بعرض محدود: الكروت مرصوصة، مفيش فراغات جانبية.
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                      children: [
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 820),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                taskCard,
                                const SizedBox(height: D1.gap),
                                needCard,
                                if (siblings.isNotEmpty) ...[
                                  const SizedBox(height: D1.gap),
                                  D1SectionTitle(
                                    title: 'شغل تاني لنفس العميل',
                                    hint: '${formatNumberAr(siblings.length)} طلب',
                                  ),
                                  for (final o in siblings) ...[
                                    D1RowCard(
                                      title: o.orderNumber,
                                      subtitle: [
                                        o.stageLabel,
                                        if (o.remaining > 0)
                                          'متبقي ${formatEgpAr(o.remaining)}',
                                      ].where((x) => x.isNotEmpty).join(' · '),
                                      status: d1StatusAr(o.status),
                                      amount: o.total > 0 ? formatEgpAr(o.total) : '',
                                      onTap: () => staffToast(
                                          context, 'بتفتح ${o.orderNumber}',
                                          kind: StaffToastKind.info),
                                    ),
                                    const SizedBox(height: 8),
                                  ],
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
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

  /// خطوات المهمة حسب نوعها — نفس اللي الموظف بيعمله فعلًا.
  static List<String> _stepsAr(String kind) => switch (kind) {
        'دفعات' => ['راجع الإثبات', 'أكّد الدفعة', 'بلّغ العميل'],
        'عقود' => ['راجع بيانات العقد', 'أصدر العقد', 'استلم التوقيع'],
        'تسليم' => ['حدّد الميعاد', 'راجع الرصيد', 'سجّل التسليم'],
        'شكاوى' => ['اقرأ الشكوى', 'رد على العميل', 'اقفل الشكوى'],
        _ => ['راجع التفاصيل', 'نفّذ المطلوب', 'اقفل المهمة'],
      };

  static String _dueAr(DateTime? d) {
    if (d == null) return 'من غير موعد';
    final diff = d.difference(DateTime.now()).inDays;
    if (diff < 0) return 'فات موعدها ${formatNumberAr(-diff)} يوم';
    if (diff == 0) return 'النهاردة';
    return 'باقي ${formatNumberAr(diff)} يوم';
  }
}
