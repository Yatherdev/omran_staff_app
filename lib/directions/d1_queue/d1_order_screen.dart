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
import '../../presentation/staff/manager/manager_more_repository.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_controls.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_review_replies_screen.dart';
import 'd1_review_screen.dart';
import 'd1_quote_screen.dart';
import 'd1_contract_screen.dart';
import 'd1_stages_screen.dart';
import 'd1_delivery_screen.dart';
import 'd1_payments_screen.dart';
import 'd1_space_photos.dart';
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
          onRetry: () => ref.invalidate(employeeOrderDetailProvider(orderId)),
        ),
        data: (d) {
          final o = d.order;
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
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  children: [
                    // ١) مين الطلب
                    D1Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  o.customerName.isEmpty ? 'عميل' : o.customerName,
                                  style: StaffText.of(context).s(16, FontWeight.w700, AppColors.heading),
                                ),
                              ),
                              Text(
                                o.orderNumber,
                                style: StaffText.of(context).s(12, FontWeight.w700, AppColors.staffQuietText),
                                textDirection: TextDirection.ltr,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${o.areaText} · ${d.phone}',
                                  style: StaffText.of(context).s(12, FontWeight.w400, AppColors.staffQuietText),
                                ),
                              ),
                              CallButton(phone: d.phone),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),

                    // ٢) هو فين في الرحلة
                    const D1SectionTitle(title: 'هو فين دلوقتي', hint: '٣ مراحل'),
                    D1Card(child: D1StepRail(steps: stepsOf(o.status))),
                    const SizedBox(height: D1.gap),

                    // ٣) الفلوس
                    const D1SectionTitle(title: 'الفلوس', hint: 'من غير حساب في الدماغ'),
                    D1Card(
                      child: Column(
                        children: [
                          D1Row(label: 'الإجمالي', value: formatEgpAr(o.total), strong: true),
                          D1Row(label: 'المدفوع', value: formatEgpAr(o.paid)),
                          D1Row(
                            label: 'الناقص',
                            value: remaining > 0 ? formatEgpAr(remaining) : 'خلص',
                            strong: remaining > 0,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),

                    // ٤) الوحدات (باختصار — التفاصيل في شاشة العرض)
                    const D1SectionTitle(title: 'الوحدات', hint: 'كل وحدة بسعرها'),
                    units.when(
                      loading: () => const D1Card(child: Text('بنجيب الوحدات…')),
                      error: (e, _) => D1Card(
                        child: Text(
                          'الوحدات ماجتش',
                          style: StaffText.of(context).s(12.5, FontWeight.w400, AppColors.staffLabel),
                        ),
                      ),
                      data: (u) => D1Card(
                        child: Column(
                          children: [
                            for (final unit in u.units)
                              D1Row(
                                label: unit.name.isEmpty ? 'وحدة' : unit.name,
                                value: unit.price == null ? 'من غير سعر' : formatEgpAr(unit.price),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: D1.gap),

                    // ٤ج) رد العميل على العرض — طلب تعديل أو سؤال، وله شاشة رد.
                    if (o.status == 'quoted' ||
                        o.status == 'negotiating' ||
                        o.status == 'verification_requested') ...[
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
                      const SizedBox(height: D1.gap),
                    ],

                    // ٤ب) صور المكان اللي العميل رفعها بنفسه
                    D1SpacePhotos(photos: d.photos),

                    // ٥) العقد والتسليم والضمان
                    const D1SectionTitle(title: 'العقد والتسليم', hint: 'الحالة والضمان'),
                    D1Card(
                      child: Column(
                        children: [
                          D1Row(
                            label: 'العقد',
                            value: d.contractSigned
                                ? 'متوقّع · ${d.contractDate}'
                                : 'لسه مااتوقّعش',
                          ),
                          D1Row(
                            label: 'الضمان',
                            value: (d.warrantyMonths == 0)
                                ? 'مش متحدد'
                                : '${formatNumberAr(d.warrantyMonths)} شهر',
                          ),
                          D1Row(label: 'المرحلة', value: o.stageLabel),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // إغلاق الطلب: بعد التسليم بس، والرصيد صفر، ومفيش شكوى مفتوحة.
              // لو شرط ناقص، الزرار مقفول ومكتوب السبب — مفيش قفل صامت.
              if (o.status == 'delivered') ...[
                const SizedBox(height: D1.gap),
                D1Card(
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
              ],
              // عرض السعر: القرار للموظف. الزرار بيبان لو عنده صلاحية
              // إصدار عرض، ولو لسه مش وقته بيتقفل ويقول السبب بكلام واضح.
              _quoteAction(context, ref, o.status),
              D1NextAction(
                cta: 'افتح',
                action: priority.action,
                reason: priority.reason,
                // «افتح» بيفتح الشاشة اللي الخطوة الجاية بتتم فيها.
                // «افتح» بيفتح شاشة الخطوة الجاية بالظبط زي ما مكتوب —
                // مفيش تحويل صامت للتسعير، وقرار عرض السعر له زراره تحت.
                onPressed: () => _openNext(context, o.status),
              ),
            ],
          );
        },
      ),
    );
  }

  /// قرار عرض السعر: ظاهر دايمًا لصاحب الصلاحية، والموظف هو اللي يقرر.
  /// لو لسه مش وقته، الزرار مقفول ومكتوب السبب — مش مخفي ولا بيفتح حاجة تانية.
  Widget _quoteAction(BuildContext context, WidgetRef ref, String status) {
    final canIssue = staffSessionNow(ref)?.can('issue_quote') ?? false;
    if (!canIssue) return const SizedBox.shrink();
    const needsReview = {'new', 'submitted', 'in_review', 'awaiting_customer'};
    final blocked = needsReview.contains(status);
    return Padding(
      padding: const EdgeInsets.fromLTRB(D1.gutter, 0, D1.gutter, D1.gap),
      child: D1Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'عرض السعر',
              style:
                  StaffText.of(context).s(14, FontWeight.w700, AppColors.heading),
            ),
            const SizedBox(height: 4),
            Text(
              blocked
                  ? 'مش متاح قبل ما تخلص المراجعة الفنية — بعدها تقدر تعمل عرض سعر.'
                  : 'انت اللي بتقرر: افتح المحرر واكتب البنود والأسعار.',
              style: StaffText.of(context).cardBody,
            ),
            const SizedBox(height: 8),
            StaffButton(
              label: blocked ? 'اعمل عرض سعر' : 'افتح محرر عرض السعر',
              onPressed: blocked
                  ? null
                  : () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => D1QuoteScreen(orderId: orderId),
                        ),
                      ),
            ),
          ],
        ),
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
