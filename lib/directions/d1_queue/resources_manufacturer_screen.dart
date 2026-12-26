// اتجاه ١ — مصنع واحد: بيورّد إيه، وكام خامة، ومتوسط سعرها.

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
import '../../core/num_parse.dart';

class D1ResourcesManufacturerScreen extends ConsumerWidget {
  const D1ResourcesManufacturerScreen({super.key, this.manufacturerId = 'mf-1'});

  final String manufacturerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(resourcesCatalogProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'مصنع', subtitle: 'البيانات وخاماته'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(resourcesCatalogProvider),
        ),
        data: (catalog) {
          final mfrs = (catalog['manufacturers'] as List?) ?? const [];
          final mats = ((catalog['materials'] as List?) ?? const [])
              .cast<Map<String, dynamic>>();
          if (mfrs.isEmpty) {
            return const D1Empty(title: 'مفيش مصانع', message: 'الكتالوج فاضي.');
          }
          final mf = mfrs
              .cast<Map<String, dynamic>>()
              .firstWhere((x) => '${x['id']}' == manufacturerId, orElse: () => mfrs.first as Map<String, dynamic>);
          final own = mats.where((m) => '${m['manufacturer_id']}' == '${mf['id']}').toList();
          final prices = own
              .map((m) => numOrNull(m['board_price']) ?? 0)
              .where((p) => p > 0)
              .toList();
          final avg = prices.isEmpty
              ? null
              : prices.reduce((a, b) => a + b) / prices.length;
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
                            '${mf['name'] ?? 'مصنع'}',
                            style: StaffText.of(context)
                                .s(17, FontWeight.w700, AppColors.heading),
                          ),
                          const SizedBox(height: 8),
                          D1Row(label: 'النوع', value: '${mf['kind'] ?? '—'}'),
                          D1Row(label: 'فئة السعر', value: '${mf['price_tier'] ?? '—'}'),
                          D1Row(label: 'سنة الكتالوج', value: '${mf['catalog_year'] ?? '—'}'),
                          D1Row(label: 'عدد الخامات', value: formatNumberAr(own.length)),
                          D1Row(
                            label: 'متوسط سعر اللوح',
                            value: avg == null ? '—' : formatEgpAr(avg),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    const D1SectionTitle(title: 'خاماته', hint: 'اللي بتتباع منه'),
                    if (own.isEmpty)
                      const D1Empty(title: 'مفيش خامات', message: 'المصنع ده مالوش خامات مسجلة.')
                    else
                      for (final m in own) ...[
                        D1RowCard(
                          title: '${m['name_ar'] ?? 'خامة'}',
                          subtitle: '${m['code'] ?? ''}',
                          status: (m['is_active'] as bool? ?? true) ? 'شغّالة' : 'موقوفة',
                          amount: (numOrNull(m['board_price']) ?? 0) > 0
                              ? formatEgpAr(numOr(m['board_price']))
                              : '—',
                          onTap: () => staffToast(
                            context,
                            'بتفتح ${m['name_ar'] ?? 'الخامة'}',
                            kind: StaffToastKind.info,
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                  ],
                ),
              ),
              D1NextAction(
                cta: 'ضيف',
                action: 'ضيف خامة للمصنع',
                reason: '${formatNumberAr(own.length)} خامة مسجلة',
                onPressed: () => staffToast(
                  context,
                  'بتفتح إضافة خامة',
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
