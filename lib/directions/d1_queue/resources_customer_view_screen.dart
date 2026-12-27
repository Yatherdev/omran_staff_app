// اتجاه ١ — الكتالوج زي ما العميل بيشوفه: بس الخامات اللي ليها سعر وشغّالة.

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

class D1ResourcesCustomerViewScreen extends ConsumerWidget {
  const D1ResourcesCustomerViewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(resourcesCatalogProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'الكتالوج للعميل', subtitle: 'اللي العميل شايفه'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(resourcesCatalogProvider),
        ),
        data: (catalog) {
          final all = ((catalog['materials'] as List?) ?? const [])
              .cast<Map<String, dynamic>>();
          // نفس شرط RLS اللي العميل بيتحكم بيه بالحرف:
          // الخامة شغّالة + معتمدة + ليها سعر + المصنّع شغّال ومعتمد.
          final visible = all
              .where((m) =>
                  (m['is_active'] as bool? ?? true) &&
                  (m['has_price'] as bool? ?? false) &&
                  '${m['approval_status'] ?? 'draft'}' == 'approved' &&
                  m['manufacturer_id'] != null &&
                  (m['manufacturer_active'] as bool? ?? false) &&
                  '${m['manufacturer_status'] ?? ''}' == 'approved')
              .toList();
          final hidden = all.length - visible.length;
          if (visible.isEmpty) {
            return const D1Empty(
              title: 'العميل مش شايف حاجة',
              message: 'مفيش خامة ليها سعر وشغّالة، فالكتالوج فاضي للعميل.',
            );
          }
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  children: [
                    D1Card(
                      child: Row(
                        children: [
                          D1Stat(label: 'خامات ظاهرة', value: formatNumberAr(visible.length)),
                          const SizedBox(width: 18),
                          D1Stat(label: 'مخفية', value: formatNumberAr(hidden)),
                        ],
                      ),
                    ),
                    if (hidden > 0) ...[
                      const SizedBox(height: 6),
                      Text(
                        'المخفي: ${formatNumberAr(hidden)} خامة من غير سعر أو موقوفة.',
                        style: StaffText.of(context)
                            .s(12, FontWeight.w400, AppColors.staffQuietText),
                      ),
                    ],
                    const SizedBox(height: D1.gap),
                    const D1SectionTitle(title: 'زي ما بتظهر', hint: 'بالسعر'),
                    for (final m in visible) ...[
                      D1RowCard(
                        title: '${m['name_ar'] ?? 'خامة'}',
                        subtitle: '${m['price_unit'] ?? ''}',
                        status: 'متاحة',
                        amount: formatEgpAr(numOr(m['board_price'])),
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
                cta: 'راجع',
                action: 'راجع الأسعار الظاهرة',
                reason: '${formatNumberAr(visible.length)} خامة قدام العميل',
                onPressed: () => staffToast(
                  context,
                  'بتفتح الأسعار',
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
