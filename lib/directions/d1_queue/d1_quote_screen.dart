// اتجاه ١ — عرض السعر في شاشة واحدة.
//
// القاعدة اللي أحمد طلبها: كل الداتا قدام الموظف من غير ما يفتح حاجة تانية.
// الشاشة بتقرا من نفس مصادر البيانات الموجودة (وحدات الطلب + تفاصيل الطلب)
// وبس بتعيد ترتيبها: وحدات ← فلوس ← شروط ← الخطوة الجاية.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/auth/staff_session.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_quote_editor.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1QuoteScreen extends ConsumerWidget {
  const D1QuoteScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final units = ref.watch(employeeOrderUnitsProvider(orderId));
    final detail = ref.watch(employeeOrderDetailProvider(orderId));
    // الفلوس بتتقرا من مستند العرض نفسه مش بتتحسب في الواجهة: الرقم اللي
    // الموظف شايفه هو نفسه اللي العميل هيقراه في الورقة.
    final builder = ref.watch(quoteBuilderProvider(orderId));
    final quoteId = quoteToOpen(
      builder.valueOrNull?.quotes ?? const <QuoteSummary>[],
    );
    final draft = quoteId == null
        ? null
        : ref.watch(quoteDraftProvider(quoteId)).valueOrNull;
    // الهامش بيتفتح بمفتاح view_margin بس — نفس بوابة شاشة المدير.
    // النسخة اللي الهامش بيتحسب عليها هي نسخة العرض المفتوح، وبنقراها من
    // ملخص العرض لو المسودة لسه ماجابتش versionId.
    final canViewMargin = staffSessionNow(ref)?.can('view_margin') ?? false;
    QuoteSummary? openSummary;
    for (final q in builder.valueOrNull?.quotes ?? const <QuoteSummary>[]) {
      if (q.quoteId == quoteId) openSummary = q;
    }
    final marginVersionId = draft?.versionId ?? openSummary?.versionId;

    return D1Scaffold(
      appBar: const StaffAppBar(
        title: 'عرض السعر',
        subtitle: 'كل حاجة في شاشة واحدة',
      ),
      onRefresh: () async {
        ref.invalidate(employeeOrderUnitsProvider(orderId));
        ref.invalidate(employeeOrderDetailProvider(orderId));
        ref.invalidate(quoteBuilderProvider(orderId));
        if (quoteId != null) ref.invalidate(quoteDraftProvider(quoteId));
        try {
          await ref.read(employeeOrderUnitsProvider(orderId).future);
        } catch (_) {
          // الخطأ بيظهر في حالة الشاشة نفسها.
        }
      },
      body: units.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(employeeOrderUnitsProvider(orderId)),
        ),
        data: (data) {
          if (data.units.isEmpty) {
            return const D1Empty(
              title: 'مفيش وحدات في الطلب',
              message: 'ضيف وحدة الأول عشان تقدر تسعّرها.',
            );
          }
          final d = detail.valueOrNull;
          return Column(
            children: [
              Expanded(
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    D1.gutter,
                    12,
                    D1.gutter,
                    12,
                  ),
                  children: [
                    D1Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            data.customerName.isEmpty
                                ? 'عميل'
                                : data.customerName,
                            style: StaffText.of(
                              context,
                            ).s(15, FontWeight.w700, AppColors.heading),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${data.categoryName} · ${data.areaText}',
                            style: StaffText.of(
                              context,
                            ).s(12, FontWeight.w400, AppColors.staffQuietText),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    const D1SectionTitle(
                      title: 'الوحدات والبنود',
                      hint: 'كل وحدة ببياناتها وسعرها',
                    ),
                    for (final u in data.units) ...[
                      _UnitCard(unit: u),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: D1.gap),
                    _MoneyBlock(units: data.units, draft: draft),
                    const SizedBox(height: D1.gap),
                    const D1SectionTitle(
                      title: 'الشروط',
                      hint: 'اللي بتظهر للعميل',
                    ),
                    D1Card(
                      child: Column(
                        children: [
                          D1Row(
                            label: 'الضمان',
                            value: _warrantyText(d?.warrantyMonths),
                          ),
                          const D1Row(label: 'مدة التنفيذ', value: ''),
                          D1Row(label: 'الدفعات', value: _paymentsText(draft)),
                          D1Row(
                            label: 'صلاحية العرض',
                            value: _validityText(draft),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    D1SectionTitle(
                      title: 'الهامش',
                      hint: canViewMargin ? 'من تكلفة البنود' : 'للمدير بس',
                    ),
                    if (!canViewMargin)
                      const D1Card(
                        child: D1Row(
                          label: 'هامش البنود',
                          value: 'مش ظاهر للموظف — يحتاج صلاحية عرض سعر الشراء',
                        ),
                      )
                    else if (marginVersionId != null)
                      _QuoteMarginCard(versionId: marginVersionId),
                  ],
                ),
              ),
              D1NextAction(
                cta: 'سعّر',
                action: 'سعّر العرض وابعته للعميل',
                reason: 'البناء والسعر والإرسال في شاشة التسعير',
                onPressed: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          EmployeeQuoteBuilderScreen(orderId: orderId),
                    ),
                  );
                  ref.invalidate(employeeOrderUnitsProvider(orderId));
                  ref.invalidate(employeeOrderDetailProvider(orderId));
                },
                secondary: const SizedBox.shrink(),
              ),
            ],
          );
        },
      ),
    );
  }

  static String _warrantyText(int? months) {
    if (months == null || months == 0) return 'مش متحدد';
    return '${formatNumberAr(months)} شهر';
  }
}

/// وحدة واحدة: اسمها، مقاسها، خامتها، لونها، ملاحظات العميل، وسعرها.
class _UnitCard extends StatelessWidget {
  const _UnitCard({required this.unit});

  final OrderUnitData unit;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    return D1Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  unit.name.isEmpty ? 'وحدة' : unit.name,
                  style: t.s(14, FontWeight.w700, AppColors.heading),
                ),
              ),
              Text(
                unit.price == null ? 'من غير سعر' : formatEgpAr(unit.price),
                style: t.s(14, FontWeight.w700, AppColors.heading),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _Tag(
                text: unit.sizeText.isEmpty ? 'مقاس مش متحدد' : unit.sizeText,
              ),
              _Tag(
                text: unit.materialText.isEmpty
                    ? 'خامة مش متحددة'
                    : unit.materialText,
              ),
              _Tag(
                text: unit.colorText.isEmpty ? 'لون مش متحدد' : unit.colorText,
              ),
            ],
          ),
          if (unit.notes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'ملاحظة العميل: ${unit.notes}',
              style: t.s(12, FontWeight.w400, AppColors.staffQuietText),
            ),
          ],
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.staffQuiet,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: StaffText.of(
          context,
        ).s(11.5, FontWeight.w400, AppColors.staffLabel),
      ),
    );
  }
}

/// الفلوس: إجمالي، مقدم، متبقي — الأرقام اللي الموظف بيحسبها في دماغه.
class _MoneyBlock extends StatelessWidget {
  const _MoneyBlock({required this.units, this.draft});

  final List<OrderUnitData> units;

  /// مستند العرض المسعّر. لو لسه مفيش عرض، الأرقام بتيجي من أسعار الوحدات.
  final QuoteDraftData? draft;

  @override
  Widget build(BuildContext context) {
    final total =
        draft?.total ?? units.fold<double>(0, (sum, u) => sum + (u.price ?? 0));
    final percent = draft?.depositPercent ?? 40;
    final deposit = total * percent / 100;
    final rest = total - deposit;
    return D1Card(
      child: Column(
        children: [
          D1Row(
            label: 'إجمالي الوحدة',
            value: formatEgpAr(total),
            strong: true,
          ),
          D1Row(
            label: 'المقدم المطلوب (٪${formatNumberAr(percent)})',
            value: formatEgpAr(deposit),
          ),
          D1Row(label: 'الباقي بعد المقدم', value: formatEgpAr(rest)),
        ],
      ),
    );
  }
}

/// «٪٤٠/٪٣٠/٪٣٠» زي ما هي في المستند، ومن غير عرض مسعّر بترجع من غير قيمة.
String _paymentsText(QuoteDraftData? draft) {
  final terms = draft?.paymentTerms.trim() ?? '';
  return terms.isEmpty ? '—' : terms;
}

/// صلاحية العرض من المستند؛ لو مش مسعّر بعد بنقول القاعدة بس.
String _validityText(QuoteDraftData? draft) {
  final until = draft?.validUntil.trim() ?? '';
  if (until.isNotEmpty) {
    final date = DateTime.tryParse(until);
    if (date != null) return 'لحد ${formatDateAr(until)}';
  }
  return '${formatNumberAr(15)} يوم من تاريخ الإرسال';
}

/// الهامش لصاحب view_margin — نفس صفوف شاشة المدير بالحرف،
/// من quoteMarginsProvider اللي بيتحسب من تكلفة البنود على السيرفر.
class _QuoteMarginCard extends ConsumerWidget {
  const _QuoteMarginCard({required this.versionId});

  final String versionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(quoteMarginsProvider(versionId));
    return data.when(
      loading: () => const D1Card(
        child: D1Row(label: 'الهامش', value: '…'),
      ),
      error: (e, _) => D1Card(
        child: D1Row(label: 'الهامش', value: staffErrorMessage(e)),
      ),
      data: (m) {
        if (m == null || !m.canViewCost) {
          return const D1Card(
            child: D1Row(
              label: 'هامش البنود',
              value: 'مش ظاهر — تكلفة البنود مش متاحة ليك',
            ),
          );
        }
        return Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: D1Stat(
                    label: 'هامش العرض',
                    value: m.marginPercent == null
                        ? '—'
                        : '${formatNumberAr(m.marginPercent!.round())}٪',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: D1Stat(
                    label: 'الهامش',
                    value: m.marginEgp == null
                        ? '—'
                        : formatEgpAr(m.marginEgp!),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            D1Card(
              child: Column(
                children: [
                  D1Row(
                    label: 'هوامش البنود',
                    value: formatEgpAr(m.itemsMarginEgp),
                  ),
                  if (m.transport + m.installation > 0)
                    D1Row(
                      label: 'النقل والتركيب',
                      value: formatEgpAr(m.transport + m.installation),
                    ),
                  D1Row(
                    label: 'إجمالي الهامش',
                    value: m.marginEgp == null
                        ? '—'
                        : formatEgpAr(m.marginEgp!),
                    strong: true,
                  ),
                  if (m.itemsWithoutCost > 0)
                    D1Row(
                      label: 'بنود من غير تكلفة',
                      value:
                          '${formatNumberAr(m.itemsWithoutCost)} — هامشها محسوب كامل',
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
