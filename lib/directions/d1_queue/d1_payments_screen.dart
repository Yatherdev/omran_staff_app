// اتجاه ١ — الفلوس: عمودين (الأرقام) و(السياسة + إجراءات).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/auth/staff_session.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_money_rules.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_money_totals.dart';
import 'd1_tokens.dart';
import 'd1_split.dart';
import 'd1_contract_screen.dart';
import 'd1_retry.dart';
import 'd1_states.dart';
import 'd1_widgets.dart';

class D1PaymentsScreen extends ConsumerWidget {
  const D1PaymentsScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(employeeOrderDetailProvider(orderId));
    // حركة الطلب: فيها الدفعات بأرقامها (`id`) والإثباتات — اللازمة لتسجيل دفعة.
    final payments =
        ref.watch(orderFlowProvider(orderId)).valueOrNull?.payments ??
            const <Map<String, dynamic>>[];
    // التحصيل مفتاح `record_payment`. اللي مش معاه المفتاح بيشوف الأرقام
    // والسياسة، ومش بيشوف زرار بيفشل.
    final canRecord = staffSessionNow(ref)?.can('record_payment') ?? false;
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'الفلوس'),
      body: detail.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(employeeOrderDetailProvider(orderId)),
        ),
        data: (d) {
          final o = d.order;
          // النسب الحقيقية (٤٠ / ٣٠ / ٣٠) — نفس اللي العميل بيدفعها.
          final split = paymentSplitFor(null);
          final deposit = o.total * split.first / 100;
          final deliveryDue = o.total * split.delivery / 100;
          final remaining = o.total - o.paid;
          final depositMissing = deposit - o.paid;
          final next = o.total <= 0
              ? 'سعّر الطلب الأول'
              : (o.paid <= 0
                  ? 'سجّل دفعة التعاقد (٤٠٪)'
                  : (remaining > 0 ? 'تابع التحصيل' : 'خلص — مفيش متبقي'));
          return Column(
            children: [
              Expanded(
                child: D1Split(
                  primary: [
                    Row(
                      children: [
                        D1Stat(
                          label: 'المدفوع',
                          value: formatEgpAr(o.paid),
                          tone: o.paid > 0 ? D1StatTone.good : D1StatTone.neutral,
                        ),
                        const SizedBox(width: 8),
                        D1Stat(
                          label: 'الناقص',
                          value: remaining > 0 ? formatEgpAr(remaining) : 'خلص',
                          tone: remaining > 0 ? D1StatTone.bad : D1StatTone.good,
                        ),
                      ],
                    ),
                    D1SectionTitle(
                        title: 'تفصيل الدفعة',
                        hint: 'مقدم ${split.first}٪ · '
                            '${split.making}٪ تنفيذ · ${split.delivery}٪ تسليم'),
                    D1Card(
                      child: Column(
                        children: [
                          D1Row(label: 'إجمالي الطلب', value: formatEgpAr(o.total), strong: true),
                          D1Row(
                              label: 'المقدم المطلوب (${split.first}٪)',
                              value: formatEgpAr(deposit)),
                          D1Row(
                            label: 'ناقص من المقدم',
                            value: depositMissing > 0 ? formatEgpAr(depositMissing) : 'مكمّل',
                          ),
                          D1Row(
                              label: 'المتبقي عند التسليم',
                              value: formatEgpAr(deliveryDue)),
                        ],
                      ),
                    ),
                  ],
                  secondary: [
                    const D1SectionTitle(title: 'إزاي بتتسجل', hint: 'الطريق'),
                    D1Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('١. العميل بيحوّل ويبعت الإثبات',
                              style: StaffText.of(context).cardBody),
                          const SizedBox(height: 4),
                          Text('٢. المدير بيراجع الإثبات',
                              style: StaffText.of(context).cardBody),
                          const SizedBox(height: 4),
                          Text('٣. الطلب بيتعلّم مدفوع وتقدر تكمّل',
                              style: StaffText.of(context).cardBody),
                        ],
                      ),
                    ),
                    const D1SectionTitle(title: 'إجراءات سريعة'),
                    D1QuickActions(actions: [
                      ('سجّل دفعة', Icons.add_card, () =>
                          _recordPayment(context, ref, orderId, payments)),
                      ('ابعت تذكير للعميل', Icons.notifications_outlined, () => staffToast(context,
                          'اتجاه تجريبي', kind: StaffToastKind.info)),
                      ('شوف العقد', Icons.description_outlined,
                          () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => D1ContractScreen(orderId: orderId),
                                ),
                              )),
                    ]),
                  ],
                ),
              ),
              D1NextAction(
                cta: 'سجّل الدفعة',
                action: next,
                reason: !canRecord
                    ? 'التحصيل مش من صلاحيتك — كلّم الخبير أو المدير'
                    : remaining > 0
                        ? 'عشان الطلب يتحرك لازم الدفعة تتسجل'
                        : 'الفلوس مكملة',
                onPressed: canRecord && remaining > 0
                    ? () => _recordPayment(context, ref, orderId, payments)
                    : null,
              ),
            ],
          );
        },
      ),
    );
  }

  /// تسجيل دفعة مدفوعة: اختيار الدفعة، وبعدها طريقة الدفع (٣ طرق مسموحة
  /// في `staff_mark_payment_paid`)، وبعدها النداء الحقيقي.
  static Future<void> _recordPayment(
    BuildContext context,
    WidgetRef ref,
    String orderId,
    List<Map<String, dynamic>> payments,
  ) async {
    final unpaid = [
      for (final p in payments)
        if ('${p['state']}' != 'paid' && '${p['state']}' != 'cancelled') p,
    ];
    if (unpaid.isEmpty) {
      staffToast(context, 'مفيش دفعة مستحقة على الطلب',
          kind: StaffToastKind.info);
      return;
    }

    final pay = unpaid.length == 1
        ? unpaid.first
        : await showModalBottomSheet<Map<String, dynamic>>(
            context: context,
            builder: (_) => _PayPickSheet(payments: unpaid),
          );
    if (pay == null || !context.mounted) return;

    final method = await showModalBottomSheet<String>(
      context: context,
      builder: (_) => const _MethodSheet(),
    );
    if (method == null || !context.mounted) return;

    try {
      await staffMarkPaymentPaid(
        paymentId: '${pay['id']}',
        method: method,
      );
      ref.invalidate(orderFlowProvider(orderId));
      ref.invalidate(employeeOrderDetailProvider(orderId));
      if (context.mounted) {
        staffToast(context, 'اتسجلت الدفعة مدفوعة', kind: StaffToastKind.ok);
      }
    } catch (e) {
      // فشلت الكتابة: بنحفظ المحاولة بنفس بياناتها عشان «جرّب تاني» في شاشة
      // مفيش نت يعيدها من غير ما الموظف يعيد الإدخال.
      ref.read(pendingWriteProvider.notifier).set((
        label: 'تسجيل دفعة ${_kindAr('${pay['kind']}')}',
        run: () => staffMarkPaymentPaid(
              paymentId: '${pay['id']}',
              method: method,
            ),
      ));
      if (context.mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    }
  }

  static String _kindAr(String kind) => switch (kind) {
        'deposit' => 'مقدم',
        'making' => 'تصنيع',
        'delivery' => 'تسليم',
        'balance' => 'متبقي',
        _ => 'دفعة',
      };
}

/// اختيار الدفعة اللي هتتسجل.
class _PayPickSheet extends StatelessWidget {
  const _PayPickSheet({required this.payments});

  final List<Map<String, dynamic>> payments;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Text('أنهي دفعة؟'),
          ),
          for (final p in payments)
            ListTile(
              title: Text(D1PaymentsScreen._kindAr('${p['kind'] ?? ''}')),
              subtitle: Text(d1StatusAr('${p['state'] ?? ''}')),
              trailing: Text(formatEgpAr(d1AmountOf(p))),
              onTap: () => Navigator.of(context).pop(p),
            ),
        ],
      ),
    );
  }
}

/// طرق الدفع المسموحة في `staff_mark_payment_paid` بس.
class _MethodSheet extends StatelessWidget {
  const _MethodSheet();

  @override
  Widget build(BuildContext context) {
    const options = [
      ('vodafone_cash', 'فودافون كاش'),
      ('instapay', 'إنستاباي'),
      ('cash_at_workshop', 'كاش في الورشة'),
    ];
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Text('اتحصّلت إزاي؟'),
          ),
          for (final (value, label) in options)
            ListTile(
              title: Text(label),
              onTap: () => Navigator.of(context).pop(value),
            ),
        ],
      ),
    );
  }
}
