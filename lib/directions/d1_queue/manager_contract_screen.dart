// اتجاه ١ — العقد عند المدير: الحالة والتوقيع والمدد والفلوس.
//
// المصدر: managerOrderProvider → order_contracts + quote_versions.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/manager/manager_more_repository.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_permissions.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';
import 'manager_order_detail_screen.dart';
import '../../core/num_parse.dart';

class D1ManagerContractScreen extends ConsumerWidget {
  const D1ManagerContractScreen({super.key, this.orderId = 'r-1'});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // العقود للخبير والإدارة والمالك بس — غير كده الشاشة مقفولة.
    if (!canViewContracts(ref)) {
      return const D1Scaffold(
        appBar: StaffAppBar(title: 'العقد', subtitle: 'حالة توقيع العقد'),
        body: D1Empty(
          title: 'العقد مش متاح لدورك',
          message: 'العقد بيتفتح للخبير والإدارة والمالك بس.',
        ),
      );
    }
    final data = ref.watch(managerOrderProvider(orderId));
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'العقد', subtitle: 'حالة توقيع العقد'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(managerOrderProvider(orderId)),
        ),
        data: (m) {
          final c = m['contract'] as Map?;
          final o = (m['order'] as Map?) ?? const {};
          final total = numOrNull(c?['total_egp']) ??
              numOrNull(m['quote_total']);
          final deposit = numOrNull(c?['deposit_egp']);
          final balance = numOrNull(c?['balance_egp']);
          final signed = c?['signed_at'] != null;
          final penalty = ref.watch(latePenaltyPercentProvider).valueOrNull;
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  children: [
                    if (c == null) ...[
                      D1Card(
                        child: Text(
                          'مفيش عقد متسجل على الطلب ده لسه.',
                          style: StaffText.of(context).cardBody,
                        ),
                      ),
                    ] else ...[
                      D1Card(
                        child: Column(
                          children: [
                            D1Row(
                                label: 'رقم العقد',
                                value: (c['contract_number'] ?? '—').toString(),
                                ltr: true,
                                strong: true),
                            D1Row(
                                label: 'الطلب',
                                value: (o['order_number'] ?? '—').toString(),
                                ltr: true),
                            D1Row(
                                label: 'المنتج',
                                value: (c['product_line_ar'] ?? '—').toString()),
                            D1Row(
                                label: 'التوقيع',
                                value: signed
                                    ? 'موقّع'
                                    : 'بانتظار العميل',
                                strong: true),
                            if (signed)
                              D1Row(
                                  label: 'تاريخ التوقيع',
                                  value: formatDateAr('${c['signed_at']}')),
                          ],
                        ),
                      ),
                      const SizedBox(height: D1.gap),
                      const D1SectionTitle(title: 'المدد', hint: 'من نص العقد'),
                      D1Card(
                        child: Column(
                          children: [
                            // نفس ترتيب عرض العميل: تنفيذ · ضمان · استبدال.
                            D1Row(
                                label: 'مدة التنفيذ',
                                value: c['lead_days'] == null
                                    ? '—'
                                    : '${formatNumberAr(numOr(c['lead_days']).round())} يوم'),
                            D1Row(
                                label: 'الضمان',
                                value: c['warranty_months'] == null
                                    ? '—'
                                    : '${formatNumberAr(numOr(c['warranty_months']).round())} شهر'),
                            D1Row(
                                label: 'مدة الاستبدال',
                                value: c['replacement_days'] == null
                                    ? '—'
                                    : '${formatNumberAr(numOr(c['replacement_days']).round())} يوم'),
                            D1Row(
                                label: 'موعد التسليم',
                                value: formatDateAr('${c['delivery_date'] ?? ''}'),
                                strong: true),
                          ],
                        ),
                      ),
                      const SizedBox(height: D1.gap),
                      const D1SectionTitle(title: 'الفلوس', hint: 'قيمة العقد'),
                      D1Card(
                        child: Column(
                          children: [
                            D1Row(
                                label: 'قيمة العقد',
                                value: total == null ? '—' : formatEgpAr(total),
                                strong: true),
                            D1Row(
                                label: 'العربون',
                                value: deposit == null ? '—' : formatEgpAr(deposit)),
                            D1Row(
                                label: 'المتبقي',
                                value: balance == null ? '—' : formatEgpAr(balance),
                                strong: true),
                            // النسبة والقيمة من app_config (late_penalty_percent_per_week)
                            // — مش هاردكود. لو الإعداد مش متاح، السطر بيقول كده.
                            D1Row(
                                label: 'غرامة التأخير',
                                value: penalty == null
                                    ? '—'
                                    : '${formatPercentAr(penalty)} أسبوعيًا · بحد أقصى ${formatPercentAr(10)}'),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              D1NextAction(
                cta: 'افتح الطلب',
                action: 'شوف الطلب كامل',
                reason: 'الفلوس والدفعات والمراحل في مكان واحد',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => D1ManagerOrderDetailScreen(orderId: orderId),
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
