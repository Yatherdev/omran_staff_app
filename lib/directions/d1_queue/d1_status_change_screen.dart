// اتجاه ١ — تغيير الحالة: الحالات المسموحة بس، وسبب واضح لكل واحدة.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_labels.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1StatusChangeScreen extends ConsumerStatefulWidget {
  const D1StatusChangeScreen({super.key, required this.orderId});

  final String orderId;

  @override
  ConsumerState<D1StatusChangeScreen> createState() =>
      _D1StatusChangeScreenState();
}

class _D1StatusChangeScreenState extends ConsumerState<D1StatusChangeScreen> {
  String? _to;
  bool _busy = false;
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  /// بينقل الحالة فعلًا — نفس دالة الشاشة القديمة.
  Future<void> _apply() async {
    final to = _to;
    if (to == null || _busy) return;
    setState(() => _busy = true);
    try {
      await staffTransitionRequestStatus(
        requestId: widget.orderId,
        to: to,
        reason: _reason.text.trim().isEmpty ? null : _reason.text.trim(),
      );
      ref.invalidate(employeeOrderDetailProvider(widget.orderId));
      if (!mounted) return;
      staffToastOk(context, 'الحالة اتغيرت');
      Navigator.of(context).pop();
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
    final detail = ref.watch(employeeOrderDetailProvider(widget.orderId));
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'تغيير الحالة'),
      body: detail.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () =>
              ref.invalidate(employeeOrderDetailProvider(widget.orderId)),
        ),
        data: (d) {
          final current = d.order.status;
          final options = _nextStatuses(current);
          if (options.isEmpty) {
            return const D1Empty(
              title: 'مفيش حالة بعد كده',
              message: 'الطلب وصل لآخر مرحلة.',
            );
          }
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  children: [
                    const D1SectionTitle(title: 'هو دلوقتي', hint: 'الحالة الحالية'),
                    D1Card(child: D1Row(label: 'الحالة', value: statusLabelAr(current), strong: true)),
                    const SizedBox(height: D1.gap),
                    const D1SectionTitle(title: 'اللي مسموح تعمله', hint: 'كل واحدة بسببها'),
                    for (final s in options) ...[
                      D1Card(
                        onTap: () => setState(() => _to = s.$1),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  _to == s.$1
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_unchecked,
                                  size: 16,
                                  color: _to == s.$1
                                      ? AppColors.primary
                                      : AppColors.staffLabel,
                                ),
                                const SizedBox(width: 6),
                                Text(statusLabelAr(s.$1),
                                    style: StaffText.of(context).s(14, FontWeight.w700, AppColors.heading)),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(s.$2,
                                style: StaffText.of(context)
                                    .s(12, FontWeight.w400, AppColors.staffQuietText)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
              D1NextAction(
                cta: 'غيّر',
                action: _to == null
                    ? 'اختار حالة من فوق'
                    : 'حوّل الطلب لـ«${statusLabelAr(_to!)}»',
                reason: _to == null
                    ? 'الحالة بتغيّر اللي العميل شايفه'
                    : 'العميل بيشوف الحالة الجديدة فورًا',
                onPressed: _to == null || _busy ? null : _apply,
              ),
            ],
          );
        },
      ),
    );
  }

  /// الحالات المسموحة من الحالة الحالية — والقاعدة: مفيش رجوع للخلف.
  static List<(String, String)> _nextStatuses(String status) => switch (status) {
        'new' || 'submitted' => [
            ('under_review', 'بعد ما تبص على الطلب'),
          ],
        'under_review' => [
            ('quoted', 'بعد ما تبعت عرض السعر'),
            ('awaiting_customer', 'لو محتاج توضيح من العميل'),
          ],
        'quoted' => [
            ('contracted', 'لما العميل يوافق'),
            ('awaiting_customer', 'لو العميل طلب تعديل'),
          ],
        'contracted' => [
            ('in_production', 'لما الدفعة تتسجل والشغل يبدأ'),
          ],
        'in_production' => [
            ('ready_for_delivery', 'لما الشغل يخلص'),
          ],
        'ready_for_delivery' => [
            ('delivered', 'لما تسلّم فعلًا'),
            // «closed» مش هنا بقصد: الإغلاق من زرار «اقفل الطلب» بعد
            // ما الرصيد يبقى صفر ومفيش شكوى مفتوحة (staff_close_order).
          ],
        _ => const [],
      };
}
