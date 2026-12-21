// اتجاه ١ — مُسعّر الطلب: أنهي وحدة لسه من غير سعر، وإيه اللي محتاج يتظبط.
//
// القرار هنا واحد: «أكمّل تسعير أنهي وحدة، وكمّل العرض إمتى؟»
// فالشاشة بتعرض الوحدات اللي عليها سعر واللي من غير، ومجموع الطلب،
// والإجراء الوحيد اللي مطلوب.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1QuoteBuilderScreen extends ConsumerWidget {
  const D1QuoteBuilderScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final builder = ref.watch(quoteBuilderProvider(orderId));
    final units = ref.watch(employeeOrderUnitsProvider(orderId));

    return StaffScaffold(
      appBar: const StaffAppBar(
        title: 'تسعير الطلب',
        subtitle: 'كل وحدة و سعرها',
      ),
      body: builder.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(quoteBuilderProvider(orderId)),
        ),
        data: (data) {
          final quotes = data.quotes;
          final total = quotes.fold<double>(0, (s, q) => s + q.total);
          final drafts = quotes.where((q) => q.isDraft).length;
          final unitCount = units.valueOrNull?.units.length ?? 0;
          final pricedRooms = quotes.where((q) => q.total > 0).length;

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
                            data.customerName.isEmpty ? 'عميل' : data.customerName,
                            style: StaffText.of(context)
                                .s(15, FontWeight.w700, AppColors.heading),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'طلب ${data.orderNumber.isEmpty ? '—' : data.orderNumber}',
                            style: StaffText.of(context)
                                .s(12, FontWeight.w400, AppColors.muted),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              D1Stat(label: 'المجموع', value: formatEgpAr(total)),
                              const SizedBox(width: 18),
                              D1Stat(label: 'وحدات مسعّرة', value: formatNumberAr(pricedRooms)),
                              const SizedBox(width: 18),
                              D1Stat(label: 'مسودات', value: formatNumberAr(drafts)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    const D1SectionTitle(title: 'الوحدات', hint: 'كل وحدة و سعرها'),
                    if (quotes.isEmpty && unitCount == 0)
                      const D1Empty(
                        title: 'مفيش وحدات',
                        message: 'ضيف وحدة للطلب الأول عشان تسعّرها.',
                      )
                    else ...[
                      for (final q in quotes)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: D1RowCard(
                            title: q.roomName.isEmpty ? 'وحدة' : q.roomName,
                            subtitle: q.offerNumber.isEmpty
                                ? 'من غير رقم عرض'
                                : 'عرض ${q.offerNumber}',
                            status: q.statusAr,
                            amount: q.total > 0 ? formatEgpAr(q.total) : '—',
                            onTap: () => staffToast(
                              context,
                              'بتفتح مسودة ${q.roomName}',
                              kind: StaffToastKind.info,
                            ),
                          ),
                        ),
                      if (quotes.length < unitCount)
                        for (final name in data.rooms
                            .where((r) => !quotes.any((q) => q.roomName == r.name))
                            .map((r) => r.name))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: D1RowCard(
                              title: name.isEmpty ? 'وحدة' : name,
                              subtitle: 'من غير عرض سعر لسه',
                              status: 'محتاج تسعير',
                              amount: '—',
                              onTap: () => staffToast(
                                context,
                                'بتفتح تسعير $name',
                                kind: StaffToastKind.info,
                              ),
                            ),
                          ),
                    ],
                  ],
                ),
              ),
              D1NextAction(
                action: drafts > 0 ? 'كمّل المسودة' : 'ابعت العرض للعميل',
                reason: drafts > 0
                    ? '${formatNumberAr(drafts)} مسودة لسه مفتوحة'
                    : 'العرض جاهز والعميل مستني',
                onPressed: () => staffToast(
                  context,
                  'بتفتح عرض السعر',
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
