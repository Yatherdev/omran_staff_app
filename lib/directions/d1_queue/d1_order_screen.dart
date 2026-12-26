// اتجاه ١ — شاشة الطلب: كل حاجة عن الطلب في شاشة واحدة، والخطوة الجاية تحت.
//
// الفجوة اللي بتحلها: الموظف كان بيفتح ٤ شاشات (الطلب، الوحدة، العرض،
// المدفوعات) ويشيل أرقام في دماغه. هنا: مسار + بيانات + فلوس + إجراء.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/phone_call.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/auth/staff_session.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/employee/employee_review_screens.dart';
import '../../presentation/staff/manager/manager_more_repository.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_controls.dart';
import '../../presentation/staff/staff_journey_v2.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_review_replies_screen.dart';
import 'd1_review_screen.dart';
import 'd1_quote_screen.dart';
import 'd1_contract_screen.dart';
import 'd1_customer_package_screen.dart';
import 'd1_stages_screen.dart';
import 'd1_delivery_screen.dart';
import 'd1_payments_screen.dart';
import 'd1_space_photos.dart';
import 'd1_order_inspection.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1OrderScreen extends ConsumerWidget {
  const D1OrderScreen({
    super.key,
    required this.orderId,
    this.onOpenQuote,
  });

  final String orderId;
  final void Function(String orderId)? onOpenQuote;

  /// الشاشة اللي الخطوة الجاية بتتم فيها، حسب حالة الطلب.
  void _openNext(BuildContext context, String status) {
    final Widget next = switch (status) {
      'new' || 'submitted' || 'in_review' || 'awaiting_customer' =>
        D1ReviewScreen(orderId: orderId),
      'quoted' || 'negotiating' || 'verification_requested' =>
        D1QuoteScreen(orderId: orderId),
      'awaiting_contract' || 'contracted' => D1ContractScreen(orderId: orderId),
      'in_production' => D1StagesScreen(orderId: orderId),
      'ready_for_delivery' => D1DeliveryScreen(orderId: orderId),
      _ => D1PaymentsScreen(orderId: orderId),
    };
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => next));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(employeeOrderDetailProvider(orderId));
    final units = ref.watch(employeeOrderUnitsProvider(orderId));

    return D1Scaffold(
      appBar: const StaffAppBar(title: 'الطلب'),
      // عمودين على التابلت محتاجين عرض أكبر من ٧٢٠ وإلا بيتزنقوا وبيتقصّوا.
      maxContent: 1120,
      onRefresh: () async {
        ref.invalidate(employeeOrderDetailProvider(orderId));
        ref.invalidate(employeeOrderUnitsProvider(orderId));
        try {
          await ref.read(employeeOrderDetailProvider(orderId).future);
        } catch (_) {
          // الخطأ بيظهر في حالة الشاشة نفسها.
        }
      },
      body: detail.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(employeeOrderDetailProvider(orderId)),
        ),
        data: (d) {
          final o = d.order;
          // التابلت بيتعرض بعمودين بدل عمود ضيق في النص، والموبايل عمود واحد.
          final wide = MediaQuery.sizeOf(context).width >= 820;
          final priority = d1PriorityOf(
            isLate: o.isLate,
            daysLate: o.daysLate,
            status: o.status,
            total: o.total,
            paid: o.paid,
            lastMessageAt: o.lastMessageAt,
            staffFirstActionAt: o.staffFirstActionAt,
          );
          final remaining = o.total - o.paid;
          final canIssue = staffSessionNow(ref)?.can('issue_quote') ?? false;
          return Column(
            children: [
              // قرارين الطلب الاتنين تحت الهيدر على طول — مش مستنيين حاجة،
              // ومش مخفيين. «معاينة» اللي العميل هيشوفه، و«عرض سعر» للموظف
              // اللي معاه صلاحية العرض. لو مش معاه، الزرار ظاهر ومقفول
              // ومكتوب السبب — مفيش قفل صامت.
              _ActionBar(orderId: orderId, canIssue: canIssue),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  children: wide
                      ? [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 1,
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                                      // ── ٠) الطلب الواقف على التحقق: لازم يبقى ليه مخرج ──────
                                                      if (o.status == 'verification_requested')
                                                        _VerificationExit(orderId: orderId),
                                                        D1OrderInspection(orderId: orderId),

                                                      // ── ١) كل اللي العميل بعته في بلوك واحد ────────────────
                                                      const D1SectionTitle(
                                                          title: 'اللي العميل بعته', hint: 'كله في مكان واحد'),
                                                      D1Card(
                                                        child: Column(
                                                          children: [
                                                            D1Row(
                                                              label: 'الاسم',
                                                              value: o.customerName.isEmpty ? 'عميل' : o.customerName,
                                                            ),
                                                            D1Row(
                                                              label: 'الموبايل',
                                                              value: d.phone,
                                                              ltr: true,
                                                              trailing: CallButton(phone: d.phone),
                                                            ),
                                                            D1Row(label: 'المنطقة', value: o.areaText),
                                                            D1Row(
                                                              label: 'رقم الطلب',
                                                              value: o.orderNumber,
                                                              ltr: true,
                                                            ),
                                                            D1Row(
                                                              label: 'اتقدم في',
                                                              value: formatDateAr(o.createdAt.toIso8601String()),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                      const SizedBox(height: 8),

                                                      // الوحدة والمقاسات: كل رقم بيقول هو إيه.
                                                      _block(context, 'الوحدة والمقاسات', [
                                                        D1Row(
                                                          label: 'الوحدة',
                                                          value: o.categoryName.isEmpty ? 'مش متحدد' : o.categoryName,
                                                        ),
                                                        D1Row(
                                                          label: 'المقاسات',
                                                          value: _sizeText(d),
                                                        ),
                                                        D1Row(label: 'المستوى', value: journeyLevelAr(d.level) ?? 'مش متحدد'),
                                                        D1Row(
                                                          label: 'الميزانية',
                                                          value: journeyBudgetAr(d.budgetBand) ?? 'مش متحدد',
                                                        ),
                                                        D1Row(
                                                          label: 'جاهزية المكان',
                                                          value: journeyPlaceAr(d.placeReady) ?? 'مش متحدد',
                                                        ),
                                                        if (d.materials.isNotEmpty)
                                                          D1Row(
                                                            label: 'الخامات',
                                                            value: [
                                                              for (final m in d.materials) m.label,
                                                            ].join(' · '),
                                                          ),
                                                      ]),
                                                      const SizedBox(height: 8),

                                                      // اللي طلبه والأولويات: حاجاته مش أرقام في دماغ الموظف.
                                                      _block(context, 'اللي طلبه', [
                                                        if (d.needs.isEmpty)
                                                          _quiet(context, 'مفيش حاجات محددة.')
                                                        else
                                                          _tags(context, d.needs),
                                                        if (d.priorities.isNotEmpty) ...[
                                                          const SizedBox(height: 10),
                                                          _label(context, 'الأولويات'),
                                                          const SizedBox(height: 6),
                                                          _tags(context, d.priorities),
                                                        ],
                                                      ]),
                                                      const SizedBox(height: 8),

                                                      _block(context, 'ملاحظاته', [
                                                        Text(
                                                          d.notes.trim().isEmpty ? 'مفيش ملاحظات.' : d.notes.trim(),
                                                          style: StaffText.of(context)
                                                              .s(13, FontWeight.w400, AppColors.staffBodyStrong),
                                                        ),
                                                      ]),
                                                      const SizedBox(height: 8),

                                                      // إجابات الفورم: اللي العميل جاوب عليه، سؤال سؤال.
                                                      if (d.fieldGroups.isNotEmpty) ...[
                                                        _block(context, 'إجابات الفورم', [
                                                          for (var g = 0; g < d.fieldGroups.length; g++) ...[
                                                            if (g > 0) const SizedBox(height: 10),
                                                            if (d.fieldGroups[g].title.isNotEmpty)
                                                              _label(context, d.fieldGroups[g].title),
                                                            for (final row in d.fieldGroups[g].rows)
                                                              D1Row(
                                                                label: row.label,
                                                                value: row.valueCm == null
                                                                    ? 'مش معروف'
                                                                    : '${formatNumberAr(row.valueCm)} سم · ${journeySourceAr(row.source)}',
                                                              ),
                                                          ],
                                                        ]),
                                                        const SizedBox(height: 8),
                                                      ],

                                                      // ── ٢) الصور: كارتين، كل واحد بعدده ────────────────────
                                                      D1OrderPhotos(photos: d.photos),
                                                      const SizedBox(height: D1.gap),

                                                      // ── ٣) اللي ناقص: معلومة للموظف، مش قفل على الشغل ──────
                                                      const D1SectionTitle(
                                                          title: 'اللي ناقص', hint: 'للعلم بس — مش بيمنع حاجة'),
                                                      _missingNote(context, d),
                                                      const SizedBox(height: D1.gap),

                                                      // ── ٥) هو فين في الرحلة ────────────────────────────────
                                                      const D1SectionTitle(title: 'هو فين دلوقتي', hint: '٣ مراحل'),
                                                      D1Card(child: D1StepRail(steps: stepsOf(o.status))),

                                                      // ── ٦) رد العميل على العرض (لما يكون فيه عرض) ───────────
                                                      if (o.status == 'quoted' ||
                                                          o.status == 'negotiating' ||
                                                          o.status == 'verification_requested') ...[
                                                        const SizedBox(height: D1.gap),
                                                        const D1SectionTitle(
                                                            title: 'رد العميل', hint: 'طلبات التعديل والأسئلة'),
                                                        D1Card(
                                                          child: Column(
                                                            crossAxisAlignment: CrossAxisAlignment.start,
                                                            children: [
                                                              Text(
                                                                o.status == 'negotiating'
                                                                    ? 'العميل طلب تعديل — الرد بعرض جديد من شاشة العرض.'
                                                                    : 'لو العميل رد على العرض أو طلب تعديل، الردود بتظهر هنا.',
                                                                style: StaffText.of(context).cardBody,
                                                              ),
                                                              const SizedBox(height: 8),
                                                              StaffButton(
                                                                label: 'افتح ردود العميل',
                                                                kind: StaffButtonKind.secondary,
                                                                onPressed: () => Navigator.of(context).push(
                                                                  MaterialPageRoute<void>(
                                                                    builder: (_) =>
                                                                        D1ReviewRepliesScreen(orderId: orderId),
                                                                  ),
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                      ],
                                ]),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                flex: 1,
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                                      // ── ٤) بعد العرض: الفلوس والعقد والضمان ────────────────
                                                      const D1SectionTitle(title: 'بعد العرض', hint: 'الفلوس والعقد'),
                                                      D1Card(
                                                        child: Column(
                                                          children: [
                                                            D1Row(
                                                              label: 'حالة العرض',
                                                              // الموافقة بتتقرا من نسخة العرض نفسها، مش من
                                                              // حالة الطلب: العميل ممكن يكون وافق والطلب لسه
                                                              // واقف على «عرض سعر».
                                                              value: d.quoteAccepted
                                                                  ? 'العميل وافق على العرض'
                                                                  : d1StatusAr(o.status),
                                                              strong: true,
                                                            ),
                                                            D1Row(label: 'المرحلة', value: o.stageLabel),
                                                            D1Row(
                                                              label: 'العقد',
                                                              value: d.contractSigned
                                                                  ? 'متوقّع · ${d.contractDate}'
                                                                  : 'لسه مااتوقّعش',
                                                            ),
                                                            D1Row(
                                                              label: 'الضمان',
                                                              value: (d.warrantyMonths == 0 || d.warrantyMonths == null)
                                                                  ? 'مش متحدد'
                                                                  : '${formatNumberAr(d.warrantyMonths)} شهر',
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                      const SizedBox(height: 8),
                                                      if (d.quoteAccepted)
                                                        _AcceptedNext(orderId: orderId, status: o.status),

                                                      // الوحدات: كل وحدة بسعرها.
                                                      units.when(
                                                        loading: () => const D1Card(child: Text('بنجيب الوحدات…')),
                                                        error: (e, _) => D1Card(
                                                          child: Text(
                                                            'الوحدات ماجتش',
                                                            style: StaffText.of(context)
                                                                .s(12.5, FontWeight.w400, AppColors.staffLabel),
                                                          ),
                                                        ),
                                                        data: (u) {
                                                          // الفلوس كلها في بلوك واحد وبتتقرا بالترتيب اللي
                                                          // بيجمع: بنود الوحدات ← مجموعها ← النقل ← الإجمالي
                                                          // ← المدفوع ← الناقص. مفيش رقم على الشاشة مش داخل
                                                          // في الحساب، ومفيش سطر ضريبة (إحنا مش بنحصّل ضريبة).
                                                          final priced = [
                                                            for (final x in u.units)
                                                              if (x.price != null) x.price!,
                                                          ];
                                                          final sum = priced.fold<double>(0, (a, b) => a + b);
                                                          final allPriced = u.units.isNotEmpty &&
                                                              priced.length == u.units.length;
                                                          final transport = u.transport;
                                                          final diff = allPriced
                                                              ? o.total - (sum + transport)
                                                              : 0.0;
                                                          return D1Card(
                                                            child: Column(
                                                              crossAxisAlignment: CrossAxisAlignment.start,
                                                              children: [
                                                                _label(context, 'الوحدات'),
                                                                const SizedBox(height: 4),
                                                                for (final unit in u.units)
                                                                  D1Row(
                                                                    label: unit.name.isEmpty ? 'وحدة' : unit.name,
                                                                    value: unit.price == null
                                                                        ? 'من غير سعر'
                                                                        : formatEgpAr(unit.price),
                                                                  ),
                                                                if (allPriced) ...[
                                                                  const Divider(height: 16),
                                                                  D1Row(
                                                                    label: 'الخامات',
                                                                    value: formatEgpAr(sum),
                                                                    strong: true,
                                                                  ),
                                                                  D1Row(
                                                                    label: 'مصاريف النقل',
                                                                    value: formatEgpAr(transport),
                                                                    strong: true,
                                                                  ),
                                                                  const Divider(height: 16),
                                                                ],
                                                                D1Row(
                                                                  label: 'الإجمالي',
                                                                  value: formatEgpAr(o.total),
                                                                  strong: true,
                                                                ),
                                                                D1Row(
                                                                  label: 'المدفوع',
                                                                  value: formatEgpAr(o.paid),
                                                                ),
                                                                D1Row(
                                                                  label: 'الناقص',
                                                                  value: remaining > 0
                                                                      ? formatEgpAr(remaining)
                                                                      : 'خلص',
                                                                  strong: remaining > 0,
                                                                ),
                                                                if (diff.abs() > 0.5)
                                                                  Padding(
                                                                    padding: const EdgeInsets.only(top: 6),
                                                                    child: Row(
                                                                      crossAxisAlignment:
                                                                          CrossAxisAlignment.start,
                                                                      children: [
                                                                        const Icon(Icons.info_outline,
                                                                            size: 15, color: AppColors.accent),
                                                                        const SizedBox(width: 6),
                                                                        Expanded(
                                                                          child: Text(
                                                                            'في فرق ${formatEgpAr(diff.abs())} بين '
                                                                            'الإجمالي ومجموع البنود والنقل — راجع '
                                                                            'بنود العرض قبل ما تبعت.',
                                                                            style: StaffText.of(context).s(11.5,
                                                                                FontWeight.w400,
                                                                                AppColors.staffQuietText),
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                              ],
                                                            ),
                                                          );
                                                        },
                                                      ),
                                                      const SizedBox(height: D1.gap),

                                ]),
                              ),
                            ],
                          ),
                        ]
                      : [
                                              // ── ٠) الطلب الواقف على التحقق: لازم يبقى ليه مخرج ──────
                                              if (o.status == 'verification_requested')
                                                _VerificationExit(orderId: orderId),
                                                D1OrderInspection(orderId: orderId),

                                              // ── ١) كل اللي العميل بعته في بلوك واحد ────────────────
                                              const D1SectionTitle(
                                                  title: 'اللي العميل بعته', hint: 'كله في مكان واحد'),
                                              D1Card(
                                                child: Column(
                                                  children: [
                                                    D1Row(
                                                      label: 'الاسم',
                                                      value: o.customerName.isEmpty ? 'عميل' : o.customerName,
                                                    ),
                                                    D1Row(
                                                      label: 'الموبايل',
                                                      value: d.phone,
                                                      ltr: true,
                                                      trailing: CallButton(phone: d.phone),
                                                    ),
                                                    D1Row(label: 'المنطقة', value: o.areaText),
                                                    D1Row(
                                                      label: 'رقم الطلب',
                                                      value: o.orderNumber,
                                                      ltr: true,
                                                    ),
                                                    D1Row(
                                                      label: 'اتقدم في',
                                                      value: formatDateAr(o.createdAt.toIso8601String()),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(height: 8),

                                              // الوحدة والمقاسات: كل رقم بيقول هو إيه.
                                              _block(context, 'الوحدة والمقاسات', [
                                                D1Row(
                                                  label: 'الوحدة',
                                                  value: o.categoryName.isEmpty ? 'مش متحدد' : o.categoryName,
                                                ),
                                                D1Row(
                                                  label: 'المقاسات',
                                                  value: _sizeText(d),
                                                ),
                                                D1Row(label: 'المستوى', value: journeyLevelAr(d.level) ?? 'مش متحدد'),
                                                D1Row(
                                                  label: 'الميزانية',
                                                  value: journeyBudgetAr(d.budgetBand) ?? 'مش متحدد',
                                                ),
                                                D1Row(
                                                  label: 'جاهزية المكان',
                                                  value: journeyPlaceAr(d.placeReady) ?? 'مش متحدد',
                                                ),
                                                if (d.materials.isNotEmpty)
                                                  D1Row(
                                                    label: 'الخامات',
                                                    value: [
                                                      for (final m in d.materials) m.label,
                                                    ].join(' · '),
                                                  ),
                                              ]),
                                              const SizedBox(height: 8),

                                              // اللي طلبه والأولويات: حاجاته مش أرقام في دماغ الموظف.
                                              _block(context, 'اللي طلبه', [
                                                if (d.needs.isEmpty)
                                                  _quiet(context, 'مفيش حاجات محددة.')
                                                else
                                                  _tags(context, d.needs),
                                                if (d.priorities.isNotEmpty) ...[
                                                  const SizedBox(height: 10),
                                                  _label(context, 'الأولويات'),
                                                  const SizedBox(height: 6),
                                                  _tags(context, d.priorities),
                                                ],
                                              ]),
                                              const SizedBox(height: 8),

                                              _block(context, 'ملاحظاته', [
                                                Text(
                                                  d.notes.trim().isEmpty ? 'مفيش ملاحظات.' : d.notes.trim(),
                                                  style: StaffText.of(context)
                                                      .s(13, FontWeight.w400, AppColors.staffBodyStrong),
                                                ),
                                              ]),
                                              const SizedBox(height: 8),

                                              // إجابات الفورم: اللي العميل جاوب عليه، سؤال سؤال.
                                              if (d.fieldGroups.isNotEmpty) ...[
                                                _block(context, 'إجابات الفورم', [
                                                  for (var g = 0; g < d.fieldGroups.length; g++) ...[
                                                    if (g > 0) const SizedBox(height: 10),
                                                    if (d.fieldGroups[g].title.isNotEmpty)
                                                      _label(context, d.fieldGroups[g].title),
                                                    for (final row in d.fieldGroups[g].rows)
                                                      D1Row(
                                                        label: row.label,
                                                        value: row.valueCm == null
                                                            ? 'مش معروف'
                                                            : '${formatNumberAr(row.valueCm)} سم · ${journeySourceAr(row.source)}',
                                                      ),
                                                  ],
                                                ]),
                                                const SizedBox(height: 8),
                                              ],

                                              // ── ٢) الصور: كارتين، كل واحد بعدده ────────────────────
                                              D1OrderPhotos(photos: d.photos),
                                              const SizedBox(height: D1.gap),

                                              // ── ٣) اللي ناقص: معلومة للموظف، مش قفل على الشغل ──────
                                              const D1SectionTitle(
                                                  title: 'اللي ناقص', hint: 'للعلم بس — مش بيمنع حاجة'),
                                              _missingNote(context, d),
                                              const SizedBox(height: D1.gap),

                                              // ── ٥) هو فين في الرحلة ────────────────────────────────
                                              const D1SectionTitle(title: 'هو فين دلوقتي', hint: '٣ مراحل'),
                                              D1Card(child: D1StepRail(steps: stepsOf(o.status))),

                                              // ── ٦) رد العميل على العرض (لما يكون فيه عرض) ───────────
                                              if (o.status == 'quoted' ||
                                                  o.status == 'negotiating' ||
                                                  o.status == 'verification_requested') ...[
                                                const SizedBox(height: D1.gap),
                                                const D1SectionTitle(
                                                    title: 'رد العميل', hint: 'طلبات التعديل والأسئلة'),
                                                D1Card(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        o.status == 'negotiating'
                                                            ? 'العميل طلب تعديل — الرد بعرض جديد من شاشة العرض.'
                                                            : 'لو العميل رد على العرض أو طلب تعديل، الردود بتظهر هنا.',
                                                        style: StaffText.of(context).cardBody,
                                                      ),
                                                      const SizedBox(height: 8),
                                                      StaffButton(
                                                        label: 'افتح ردود العميل',
                                                        kind: StaffButtonKind.secondary,
                                                        onPressed: () => Navigator.of(context).push(
                                                          MaterialPageRoute<void>(
                                                            builder: (_) =>
                                                                D1ReviewRepliesScreen(orderId: orderId),
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                              // ── ٤) بعد العرض: الفلوس والعقد والضمان ────────────────
                                              const D1SectionTitle(title: 'بعد العرض', hint: 'الفلوس والعقد'),
                                              D1Card(
                                                child: Column(
                                                  children: [
                                                    D1Row(
                                                      label: 'حالة العرض',
                                                      // الموافقة بتتقرا من نسخة العرض نفسها، مش من
                                                      // حالة الطلب: العميل ممكن يكون وافق والطلب لسه
                                                      // واقف على «عرض سعر».
                                                      value: d.quoteAccepted
                                                          ? 'العميل وافق على العرض'
                                                          : d1StatusAr(o.status),
                                                      strong: true,
                                                    ),
                                                    D1Row(label: 'المرحلة', value: o.stageLabel),
                                                    D1Row(
                                                      label: 'العقد',
                                                      value: d.contractSigned
                                                          ? 'متوقّع · ${d.contractDate}'
                                                          : 'لسه مااتوقّعش',
                                                    ),
                                                    D1Row(
                                                      label: 'الضمان',
                                                      value: (d.warrantyMonths == 0 || d.warrantyMonths == null)
                                                          ? 'مش متحدد'
                                                          : '${formatNumberAr(d.warrantyMonths)} شهر',
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              if (d.quoteAccepted)
                                                _AcceptedNext(orderId: orderId, status: o.status),

                                              // الوحدات: كل وحدة بسعرها.
                                              units.when(
                                                loading: () => const D1Card(child: Text('بنجيب الوحدات…')),
                                                error: (e, _) => D1Card(
                                                  child: Text(
                                                    'الوحدات ماجتش',
                                                    style: StaffText.of(context)
                                                        .s(12.5, FontWeight.w400, AppColors.staffLabel),
                                                  ),
                                                ),
                                                data: (u) {
                                                  // الفلوس كلها في بلوك واحد وبتتقرا بالترتيب اللي
                                                  // بيجمع: بنود الوحدات ← مجموعها ← النقل ← الإجمالي
                                                  // ← المدفوع ← الناقص. مفيش رقم على الشاشة مش داخل
                                                  // في الحساب، ومفيش سطر ضريبة (إحنا مش بنحصّل ضريبة).
                                                  final priced = [
                                                    for (final x in u.units)
                                                      if (x.price != null) x.price!,
                                                  ];
                                                  final sum = priced.fold<double>(0, (a, b) => a + b);
                                                  final allPriced = u.units.isNotEmpty &&
                                                      priced.length == u.units.length;
                                                  final transport = u.transport;
                                                  final diff = allPriced
                                                      ? o.total - (sum + transport)
                                                      : 0.0;
                                                  return D1Card(
                                                    child: Column(
                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                      children: [
                                                        _label(context, 'الوحدات'),
                                                        const SizedBox(height: 4),
                                                        for (final unit in u.units)
                                                          D1Row(
                                                            label: unit.name.isEmpty ? 'وحدة' : unit.name,
                                                            value: unit.price == null
                                                                ? 'من غير سعر'
                                                                : formatEgpAr(unit.price),
                                                          ),
                                                        if (allPriced) ...[
                                                          const Divider(height: 16),
                                                          D1Row(
                                                            label: 'الخامات',
                                                            value: formatEgpAr(sum),
                                                            strong: true,
                                                          ),
                                                          D1Row(
                                                            label: 'مصاريف النقل',
                                                            value: formatEgpAr(transport),
                                                            strong: true,
                                                          ),
                                                          const Divider(height: 16),
                                                        ],
                                                        D1Row(
                                                          label: 'الإجمالي',
                                                          value: formatEgpAr(o.total),
                                                          strong: true,
                                                        ),
                                                        D1Row(
                                                          label: 'المدفوع',
                                                          value: formatEgpAr(o.paid),
                                                        ),
                                                        D1Row(
                                                          label: 'الناقص',
                                                          value: remaining > 0
                                                              ? formatEgpAr(remaining)
                                                              : 'خلص',
                                                          strong: remaining > 0,
                                                        ),
                                                        if (diff.abs() > 0.5)
                                                          Padding(
                                                            padding: const EdgeInsets.only(top: 6),
                                                            child: Row(
                                                              crossAxisAlignment:
                                                                  CrossAxisAlignment.start,
                                                              children: [
                                                                const Icon(Icons.info_outline,
                                                                    size: 15, color: AppColors.accent),
                                                                const SizedBox(width: 6),
                                                                Expanded(
                                                                  child: Text(
                                                                    'في فرق ${formatEgpAr(diff.abs())} بين '
                                                                    'الإجمالي ومجموع البنود والنقل — راجع '
                                                                    'بنود العرض قبل ما تبعت.',
                                                                    style: StaffText.of(context).s(11.5,
                                                                        FontWeight.w400,
                                                                        AppColors.staffQuietText),
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                      ],
                                                    ),
                                                  );
                                                },
                                              ),
                                              const SizedBox(height: D1.gap),

                        ],
                ),
              ),
              // إغلاق الطلب: بعد التسليم بس، والرصيد صفر، ومفيش شكوى مفتوحة.
              // لو شرط ناقص، الزرار مقفول ومكتوب السبب — مفيش قفل صامت.
              if (o.status == 'delivered') ...[
                const SizedBox(height: D1.gap),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: D1.gutter),
                  child: D1Card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('إغلاق الطلب',
                            style: StaffText.of(context)
                                .s(14, FontWeight.w700, AppColors.heading)),
                        const SizedBox(height: 4),
                        Text(
                          _closeBlockReason(ref, remaining),
                          style: StaffText.of(context).cardBody,
                        ),
                        const SizedBox(height: 8),
                        D1RunButton(
                          label: 'اقفل الطلب',
                          filled: _canClose(ref, remaining),
                          enabled: _canClose(ref, remaining),
                          done: 'الطلب اتقفل',
                          run: () async {
                            await staffCloseOrder(orderId);
                            ref.invalidate(employeeOrderDetailProvider(orderId));
                            ref.invalidate(managerOrdersProvider);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              D1NextAction(
                cta: 'افتح',
                action: priority.action,
                reason: priority.reason,
                // «افتح» بيفتح شاشة الخطوة الجاية بالظبط زي ما مكتوب —
                // مفيش تحويل صامت للتسعير، وقرار عرض السعر له زراره فوق.
                onPressed: () => _openNext(context, o.status),
              ),
            ],
          );
        },
      ),
    );
  }

  /// المراحل التلاتة: قيد التصنيع ← التشطيب ← التسليم.
  /// («في الورشة» و«التجميع» اتشالوا بقرار أحمد.)
  static List<D1Step> stepsOf(String status) {
    const stages = ['قيد التصنيع', 'التشطيب', 'التسليم'];
    // ملاحظة: 'finishing' و'assembly' مكانوش حالات طلب أصلًا
    // (requests.status مالهاش القيمتين دول) — اتشالوا.
    final index = switch (status) {
      'contracted' => 0,
      'in_production' => 0,
      'ready_for_delivery' => 2,
      'delivered' || 'closed' => 3,
      // قبل التعاقد مفيش مرحلة بدأت — الشريط كله «بعد كده».
      _ => -1,
    };
    return [
      for (var i = 0; i < stages.length; i++)
        D1Step(
          stages[i],
          i < index
              ? D1StepState.done
              : i == index
                  ? D1StepState.current
                  : D1StepState.next,
        ),
    ];
  }
}

/// مين يقدر يقفل: مفتاح `close_order` من role_permissions (owner + management).
bool _canClose(WidgetRef ref, double remaining) {
  if (remaining > 0) return false;
  return staffSessionNow(ref)?.can('close_order') ?? false;
}

/// سبب قفل الزرار — بيتكتب دايمًا، حتى لو الزرار شغال.
String _closeBlockReason(WidgetRef ref, double remaining) {
  if (remaining > 0) return 'لسه فيه باقي ${formatEgpAr(remaining)} — الإغلاق بعد ما الرصيد يبقى صفر.';
  if (!(staffSessionNow(ref)?.can('close_order') ?? false)) {
    return 'الإغلاق من صلاحيات المدير. لو فيه شكوى مفتوحة، القاعدة هترفض وتقول السبب.';
  }
  return 'الرصيد صفر. لو فيه شكوى مفتوحة، القاعدة هترفض وتقول السبب.';
}


/// شريط الإجراءين تحت الهيدر: «معاينة» و«عرض سعر» — الاتنين ظاهرين مع بعض
/// على طول، والقرار للموظف. لو الدور مش معاه صلاحية عرض السعر، الزرار بيبان
/// مقفول وتحته السبب بالكلام — مفيش زرار بيختفي في السكات.
class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.orderId, required this.canIssue});

  final String orderId;
  final bool canIssue;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.staffCard,
      padding: const EdgeInsets.fromLTRB(D1.gutter, 10, D1.gutter, 10),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: StaffButton(
                      label: 'معاينة',
                      icon: Icons.visibility_outlined,
                      kind: StaffButtonKind.secondary,
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              EmployeePreviewScreen(orderId: orderId),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // الباقة: كل حاجة في الطلب بنفس السلم اللي العميل شايفه.
                  Expanded(
                    child: StaffButton(
                      label: 'الباقة',
                      icon: Icons.workspaces_outline,
                      kind: StaffButtonKind.secondary,
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              D1CustomerPackageScreen(orderId: orderId),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: StaffButton(
                      label: 'عرض سعر',
                      icon: Icons.request_quote_outlined,
                      onPressed: canIssue
                          ? () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => D1QuoteScreen(orderId: orderId),
                                ),
                              )
                          : null,
                    ),
                  ),
                ],
              ),
              if (!canIssue)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'عرض السعر بيتعمل من حد عنده صلاحية عرض سعر — اطلبه من المدير.',
                    style: StaffText.of(context)
                        .s(11.5, FontWeight.w400, AppColors.staffQuietText),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// كارت بعنوان جوه الكارت — كل بلوك في الشاشة بيقرا من فوق لتحت.
Widget _block(BuildContext context, String title, List<Widget> children) {
  return D1Card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(context, title),
        const SizedBox(height: 6),
        ...children,
      ],
    ),
  );
}

Widget _label(BuildContext context, String text) => Text(
      text,
      style: StaffText.of(context).s(12.5, FontWeight.w700, AppColors.labelSection),
    );

Widget _quiet(BuildContext context, String text) => Text(
      text,
      style: StaffText.of(context).s(12.5, FontWeight.w400, AppColors.staffQuietText),
    );

/// وسوم ثابتة للحاجات والأولويات — مش أزرار، عشان مفيش زرار بيعمل حاجة.
Widget _tags(BuildContext context, List<String> values) {
  final t = StaffText.of(context);
  return Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (final v in values)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.inputFill,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.staffBorder),
          ),
          child: Text(
            v,
            style: t.s(12, FontWeight.w500, AppColors.staffBodyStrong),
          ),
        ),
    ],
  );
}

/// المقاسات بسطر واحد مفهوم، ولو ناقصة بتقول الناقص بالاسم.
String _sizeText(EmployeeOrderDetail d) {
  final parts = <String>[
    if (d.widthCm != null) 'العرض ${formatNumberAr(d.widthCm)}',
    if (d.depthCm != null) 'العمق ${formatNumberAr(d.depthCm)}',
    if (d.heightCm != null) 'الارتفاع ${formatNumberAr(d.heightCm)}',
  ];
  if (parts.isEmpty) return 'مفيش مقاسات مسجلة';
  return '${parts.join(' · ')} سم';
}

/// «اللي ناقص»: معلومة للموظف بس. بتقول إيه الناقص ومش بتمنع أي إجراء —
/// الموظف هو اللي يقرر يعمل عرض سعر دلوقتي ولا يستنى.
Widget _missingNote(BuildContext context, EmployeeOrderDetail d) {
  final missing = <String>[
    if (d.widthCm == null && d.depthCm == null && d.heightCm == null)
      'مفيش مقاسات مسجلة للوحدة.',
    if (D1OrderPhotos.placeOf(d.photos).isEmpty) 'مفيش صور للمكان.',
    if (D1OrderPhotos.designOf(d.photos).isEmpty) 'مفيش صور تصميم أو مراجع.',
    if (d.budgetBand == null) 'العميل مختارش ميزانية.',
    if (d.level == null) 'مستوى التشطيب مش متحدد.',
    if (d.notes.trim().isEmpty) 'مفيش ملاحظات مكتوبة من العميل.',
  ];
  return D1Card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.info_outline, size: 16, color: AppColors.accent),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                missing.isEmpty
                    ? 'كل حاجة العميل بعتها موجودة.'
                    : '${formatCountAr(missing.length)} حاجات ناقصة',
                style: StaffText.of(context)
                    .s(12.5, FontWeight.w600, AppColors.heading),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (missing.isNotEmpty)
          for (final m in missing)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('• ',
                      style: StaffText.of(context)
                          .s(12.5, FontWeight.w400, AppColors.staffQuietText)),
                  Expanded(child: _quiet(context, m)),
                ],
              ),
            ),
        const SizedBox(height: 8),
        _quiet(
          context,
          'ده للعلم بس. انت اللي بتقرر — تقدر تعمل عرض سعر دلوقتي أو تستنى، زي ما تحب.',
        ),
      ],
    ),
  );
}


/// «مستني تحقق» كان طريق مسدود: الطلب بيقف مستني حد يتحقق ومفيش زرار
/// بيطلّعه من الحالة. الكارت ده بيدي الموظف المخارج الحقيقية اللي القاعدة
/// بتسمح بيها (عرض السعر أو العقد)، وكل واحد بيقول نتيجته بالكلام.
class _VerificationExit extends ConsumerStatefulWidget {
  const _VerificationExit({required this.orderId});

  final String orderId;

  @override
  ConsumerState<_VerificationExit> createState() => _VerificationExitState();
}

class _VerificationExitState extends ConsumerState<_VerificationExit> {
  String? _busyTo;

  Future<void> _move(String to, String done) async {
    if (_busyTo != null) return;
    setState(() => _busyTo = to);
    try {
      await staffTransitionRequestStatus(
        requestId: widget.orderId,
        to: to,
        reason: 'خلص التحقق',
      );
      ref.invalidate(employeeOrderDetailProvider(widget.orderId));
      if (!mounted) return;
      staffToastOk(context, done);
    } catch (e) {
      if (!mounted) return;
      staffToast(context, 'فشل: ${staffErrorMessage(e)}',
          kind: StaffToastKind.error);
    } finally {
      if (mounted) setState(() => _busyTo = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: D1.gap),
      child: D1Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.fact_check_outlined,
                    size: 18, color: AppColors.accent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'الطلب واقف على التحقق',
                    style: StaffText.of(context)
                        .s(14, FontWeight.w700, AppColors.heading),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'خلّص التحقق وسجّل النتيجة: الطلب بيرجع لعرض السعر، أو بيكمّل '
              'للعقد لو التحقق عدّى. اختار اللي حصل فعلًا.',
              style: StaffText.of(context).cardBody,
            ),
            const SizedBox(height: 8),
            StaffButton(
              label: 'خلص التحقق — رجّع لعرض السعر',
              kind: StaffButtonKind.secondary,
              onPressed: _busyTo == null
                  ? () => _move('quoted', 'الطلب رجع لعرض السعر')
                  : null,
            ),
            const SizedBox(height: 6),
            StaffButton(
              label: 'التحقق عدّى — كمّل للعقد',
              onPressed: _busyTo == null
                  ? () => _move('awaiting_contract', 'الطلب راح للعقد')
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}


/// العميل وافق على العرض: الخطوة الجاية هي العقد، والزرار هنا بيفتحها.
///
/// قبل كده الموافقة كانت بتتسجل في نسخة العرض ومحدش بيقراها، فالطلب بيقعد
/// «عرض سعر» للأبد. دلوقتي الموافقة بتبان وبقالها إجراء واضح.
class _AcceptedNext extends ConsumerStatefulWidget {
  const _AcceptedNext({required this.orderId, required this.status});

  final String orderId;
  final String status;

  @override
  ConsumerState<_AcceptedNext> createState() => _AcceptedNextState();
}

class _AcceptedNextState extends ConsumerState<_AcceptedNext> {
  bool _busy = false;

  /// الحالات اللي لازم تتحرك للعقد الأول قبل ما شاشة العقد تفتح.
  static const _needsMove = {
    'quoted',
    'negotiating',
    'verification_requested',
    'in_review',
    'awaiting_customer',
    'submitted',
    'new',
  };

  Future<void> _openContract() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (_needsMove.contains(widget.status)) {
        await staffTransitionRequestStatus(
          requestId: widget.orderId,
          to: 'awaiting_contract',
          reason: 'العميل وافق على العرض',
        );
        ref.invalidate(employeeOrderDetailProvider(widget.orderId));
      }
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => D1ContractScreen(orderId: widget.orderId),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      staffToast(context, 'فشل: ${staffErrorMessage(e)}',
          kind: StaffToastKind.error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: D1Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.check_circle_outline,
                    size: 18, color: AppColors.success),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'العميل وافق — الخطوة الجاية العقد',
                    style: StaffText.of(context)
                        .s(14, FontWeight.w700, AppColors.heading),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              _needsMove.contains(widget.status)
                  ? 'الموافقة اتسجلت على العرض. لو مشيت للعقد الطلب هيتحوّل '
                      'للعقد وبعدها تصدره وتوقّعه.'
                  : 'الطلب في مرحلة العقد — افتحه تصدر العقد وتابع التوقيع.',
              style: StaffText.of(context).cardBody,
            ),
            const SizedBox(height: 8),
            StaffButton(
              label: 'روح للعقد',
              icon: Icons.description_outlined,
              onPressed: _busy ? null : _openContract,
            ),
          ],
        ),
      ),
    );
  }
}
