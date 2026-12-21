// اتجاه ١ — خامة واحدة: سعرها للعميل، تكلفتها، وبتتطلب قد إيه.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/resources/resources_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ResourcesMaterialScreen extends ConsumerWidget {
  const D1ResourcesMaterialScreen({super.key, this.materialId = 'm-1'});

  final String materialId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(resourcesCatalogProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'خامة', subtitle: 'السعر والتكلفة'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(resourcesCatalogProvider),
        ),
        data: (catalog) {
          final mats = (catalog['materials'] as List?) ?? const [];
          if (mats.isEmpty) {
            return const D1Empty(title: 'مفيش خامات', message: 'الكتالوج فاضي.');
          }
          final m = mats
              .cast<Map<String, dynamic>>()
              .firstWhere((x) => '${x['id']}' == materialId, orElse: () => mats.first as Map<String, dynamic>);
          final cost = (m['cost'] as Map?)?.cast<String, dynamic>() ?? const {};
          final price = (m['board_price'] as num?)?.toDouble() ?? 0;
          final purchase = (cost['purchase_price'] as num?)?.toDouble() ?? 0;
          final margin = price > 0 && purchase > 0 ? price - purchase : null;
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
                            '${m['name_ar'] ?? 'خامة'}',
                            style: StaffText.of(context)
                                .s(17, FontWeight.w700, AppColors.heading),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${m['code'] ?? ''} · ${m['manufacturer_name'] ?? ''}',
                            style: StaffText.of(context)
                                .s(12, FontWeight.w400, AppColors.staffQuietText),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              D1Stat(
                                label: 'سعر العميل',
                                value: price > 0 ? formatEgpAr(price) : '—',
                              ),
                              const SizedBox(width: 12),
                              D1Stat(
                                label: 'التكلفة',
                                value: purchase > 0 ? formatEgpAr(purchase) : '—',
                              ),
                              const SizedBox(width: 12),
                              D1Stat(
                                label: 'الفرق',
                                value: margin == null ? '—' : formatEgpAr(margin),
                                tone: (margin ?? 0) > 0
                                    ? D1StatTone.good
                                    : D1StatTone.bad,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    const D1SectionTitle(title: 'البيانات', hint: 'اللي بتتكتب في العرض'),
                    D1Card(
                      child: Column(
                        children: [
                          D1Row(label: 'الوحدة', value: '${m['price_unit'] ?? '—'}'),
                          D1Row(label: 'المصنع', value: '${m['manufacturer_name'] ?? '—'}'),
                          D1Row(label: 'النوع', value: '${m['manufacturer_kind'] ?? '—'}'),
                          D1Row(label: 'عدد الطلبات', value: formatNumberAr((m['orders'] as num?)?.toInt() ?? 0)),
                          D1Row(
                            label: 'الحالة',
                            value: (m['is_active'] as bool? ?? true) ? 'شغّالة' : 'موقوفة',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              D1NextAction(
                cta: 'عدّل',
                action: 'عدّل السعر',
                reason: price > 0 ? 'السعر الحالي' : 'الخامة من غير سعر',
                money: price > 0 ? formatEgpAr(price) : '',
                onPressed: () => staffToast(
                  context,
                  'بتفتح تعديل ${m['name_ar'] ?? 'الخامة'}',
                  kind: StaffToastKind.info,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
