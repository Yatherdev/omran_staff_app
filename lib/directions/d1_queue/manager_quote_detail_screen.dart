// اتجاه ١ — عرض السعر عند المدير: النسخة الحالية، فلوسها، بنودها، وسجل النسخ.
//
// المصدر: managerOrderProvider (quotes + quote_versions + requests) و
// quoteItemsProvider (quote_items). مفيش حقل مخترع: أي قيمة مش موجودة بتطلع «—».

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

class D1ManagerQuoteDetailScreen extends ConsumerWidget {
  const D1ManagerQuoteDetailScreen({super.key, this.orderId = 'r-1'});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerOrderProvider(orderId));
    return D1Scaffold(
      appBar: const StaffAppBar(
          title: 'عرض السعر', subtitle: 'النسخة الحالية وبنودها'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(managerOrderProvider(orderId)),
        ),
        data: (m) {
          final o = (m['order'] as Map?) ?? const {};
          final v = m['version'] as Map?;
          if (v == null || v.isEmpty) {
            return const D1Empty(
              title: 'مفيش عرض سعر للطلب ده',
              message: 'الطلب لسه من غير نسخة عرض سعر.',
            );
          }
          final vid = v['id'].toString();
          final total = (v['total'] as num?)?.toDouble() ??
              (m['quote_total'] as num?)?.toDouble();
          final deposit = (v['deposit_egp'] as num?)?.toDouble();
          final percent = (v['deposit_percent'] as num?)?.toDouble();
          final remaining =
              total == null || deposit == null ? null : total - deposit;
          final versions = [
            for (final x in (m['versions'] as List? ?? const []))
              if (x is Map) x,
          ]..sort((a, b) =>
              ((b['version_no'] as num?) ?? 0)
                  .compareTo((a['version_no'] as num?) ?? 0));
          final items = ref.watch(quoteItemsProvider(vid));

          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              D1Card(
                child: Column(
                  children: [
                    D1Row(
                        label: 'الطلب',
                        value: (o['order_number'] ?? '—').toString(),
                        ltr: true),
                    D1Row(
                        label: 'العميل',
                        value: (m['customer_name'] ?? '—').toString()),
                    D1Row(
                        label: 'حالة العرض',
                        value: _quoteStatusAr(v['status']?.toString()),
                        strong: true),
                    D1Row(
                        label: 'النسخة',
                        value: v['version_no'] == null
                            ? '—'
                            : 'نسخة ${formatCountAr(v['version_no'] as num)}'),
                  ],
                ),
              ),
              const SizedBox(height: D1.gap),
              const D1SectionTitle(
                  title: 'الفلوس', hint: 'من نسخة العرض الحالية'),
              D1Card(
                child: Column(
                  children: [
                    D1Row(
                        label: 'الإجمالي',
                        value: formatEgpAr(total),
                        strong: true),
                    D1Row(
                        label: 'العربون',
                        value: deposit == null
                            ? '—'
                            : [
                                formatEgpAr(deposit),
                                if (percent != null)
                                  formatPercentAr(percent),
                              ].join(' · ')),
                    D1Row(
                        label: 'المتبقي',
                        value: remaining == null
                            ? '—'
                            : formatEgpAr(remaining)),
                    D1Row(
                        label: 'صالح حتى',
                        value: v['valid_until'] == null
                            ? '—'
                            : formatDateAr('${v['valid_until']}')),
                  ],
                ),
              ),
              const SizedBox(height: D1.gap),
              D1SectionTitle(
                title: 'البنود',
                hint: items.valueOrNull == null
                    ? null
                    : _itemsCountAr(items.valueOrNull!.length),
              ),
              items.when(
                loading: () => const D1Card(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: LinearProgressIndicator(minHeight: 2),
                  ),
                ),
                error: (e, _) => D1Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('مش قدرت أجيب بنود العرض.',
                          style: StaffText.of(context).cardBody),
                      const SizedBox(height: 6),
                      D1RunButton(
                        label: 'جرّب تاني',
                        filled: false,
                        run: () async {
                          ref.invalidate(quoteItemsProvider(vid));
                          await Future<void>.delayed(
                              const Duration(milliseconds: 200));
                        },
                      ),
                    ],
                  ),
                ),
                data: (list) {
                  if (list.isEmpty) {
                    return const D1Card(
                      child: Text('النسخة دي من غير بنود.'),
                    );
                  }
                  return D1Card(
                    child: Column(
                      children: [
                        for (var i = 0; i < list.length; i++) ...[
                          if (i > 0)
                            Divider(
                                height: 1, color: AppColors.staffQuiet),
                          _ItemRow(item: list[i]),
                        ],
                      ],
                    ),
                  );
                },
              ),
              if (versions.length > 1) ...[
                const SizedBox(height: D1.gap),
                const D1SectionTitle(
                    title: 'سجل النسخ', hint: 'الأحدث فوق'),
                D1Card(
                  child: Column(
                    children: [
                      for (final x in versions)
                        D1Row(
                          label: x['version_no'] == null
                              ? 'نسخة'
                              : 'نسخة ${formatCountAr(x['version_no'] as num)}',
                          dense: true,
                          value: [
                            _quoteStatusAr(x['status']?.toString()),
                            formatEgpAr((x['total'] as num?)?.toDouble()),
                            if (x['id'] == v['id']) 'الحالية',
                          ].join(' · '),
                          strong: x['id'] == v['id'],
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }
}

/// بند في العرض: اسمه، الكمية × سعر الوحدة، حالة توفره، وإجمالي السطر.
class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.item});

  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    final qty = (item['qty'] as num?)?.toDouble();
    final unitPrice = (item['unit_price'] as num?)?.toDouble();
    final lineTotal = (item['line_total'] as num?)?.toDouble();
    final unit = item['unit']?.toString() ?? '';
    final qtyPart = qty == null
        ? ''
        : '${formatCountAr(qty)}${unit.isEmpty ? '' : ' $unit'} × ${formatEgpAr(unitPrice)}';
    final avail = _availabilityAr(item['availability_status']?.toString());
    final sub = [qtyPart, avail].where((s) => s.isNotEmpty).join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item['title']?.toString() ?? '—', style: t.cardValue),
                if (sub.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(sub, style: t.s(11, FontWeight.w400, AppColors.staffLabel)),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(formatEgpAr(lineTotal), style: t.cardValueBold),
        ],
      ),
    );
  }
}

/// حالة نسخة العرض بلغة المدير، مش لغة الطلب.
String _quoteStatusAr(String? s) => switch (s) {
      'draft' => 'مسودة',
      'sent' => 'متبعت للعميل',
      'accepted' => 'العميل وافق',
      'rejected' => 'العميل رفض',
      'expired' => 'انتهت صلاحيته',
      'superseded' => 'اتبدل بغيره',
      _ => '—',
    };

String _itemsCountAr(int n) => switch (n) {
      0 => 'مفيش بنود',
      1 => 'بند واحد',
      2 => 'بندان',
      >= 3 && <= 10 => '${formatCountAr(n)} بنود',
      _ => '${formatCountAr(n)} بند',
    };

String _availabilityAr(String? s) => switch (s) {
      'available_in_catalog' || 'available_in_stock' => 'متوفر',
      'available_from_supplier' => 'من المورد',
      'pending_verification' => 'تحت التحقق',
      'unavailable' => 'ناقص',
      'discontinued' => 'متوقف',
      'alternative_suggested' => 'بديل مقترح',
      _ => '',
    };
