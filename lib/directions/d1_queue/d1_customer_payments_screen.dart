// مدفوعات العميل: صفحة واحدة فيها كل قسط على كل طلباته — المطلوب،
// المقبوض، الباقي، الطريقة، الحالة، الإثبات، التواريخ، ومين أكّد.
//
// الفجوة اللي بتحلها: الموظف كان بيشوف مدفوعات طلب واحد، ولازم يلف على
// الطلبات واحد واحد عشان يعرف العميل عليه كام في الإجمالي.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import '../../core/num_parse.dart';
import 'd1_record_payment_screen.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1CustomerPaymentsScreen extends ConsumerWidget {
  const D1CustomerPaymentsScreen({
    super.key,
    required this.customerId,
    required this.customerName,
  });

  final String customerId;
  final String customerName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pays = ref.watch(managerPaymentsProvider);
    final proofs = ref.watch(managerProofsProvider);

    return D1Scaffold(
      appBar: StaffAppBar(
        title: 'مدفوعات العميل',
        subtitle: customerName.isEmpty ? 'العميل' : customerName,
      ),
      maxContent: 720,
      onRefresh: () async {
        ref.invalidate(managerPaymentsProvider);
        ref.invalidate(managerProofsProvider);
        try {
          await ref.read(managerPaymentsProvider.future);
        } catch (_) {
          // الخطأ بيظهر في حالة الشاشة.
        }
      },
      body: pays.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(managerPaymentsProvider),
        ),
        data: (all) {
          final mine = [
            for (final p in all)
              if ('${p['customer_id'] ?? ''}' == customerId) p,
          ]..sort(_byKindThenDate);
          if (mine.isEmpty) {
            return const D1Empty(
              title: 'مفيش مدفوعات',
              message: 'العميل ده ملوش أي دفعة مسجلة على أي طلب.',
            );
          }

          final proofOf = <String, Map<String, dynamic>>{
            for (final p in proofs.valueOrNull ?? const <Map<String, dynamic>>[])
              '${p['payment_id']}': p,
          };

          final total = mine.fold<double>(
              0, (a, p) => a + (numOrNull(p['amount_egp']) ?? 0));
          final paid = mine.fold<double>(0, (a, p) => a + _paidOf(p));
          final left = total - paid;

          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 24),
            children: [
              // ── ٠) العنوان: الباقي عليه هو الرقم الكبير ───────────────
              D1Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      customerName.isEmpty ? 'العميل' : customerName,
                      style: StaffText.of(context)
                          .s(17, FontWeight.w700, AppColors.heading),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      mine.length == 1
                          ? 'دفعة واحدة على طلب واحد'
                          : '${formatNumberAr(mine.length)} دفعات على طلباته',
                      style: StaffText.of(context)
                          .s(12, FontWeight.w400, AppColors.staffQuietText),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(left > 0 ? 'الباقي عليه' : 'خلص الحساب',
                                  style: StaffText.of(context).s(
                                      12, FontWeight.w600, AppColors.staffLabel)),
                              const SizedBox(height: 2),
                              Text(
                                formatEgpAr(left > 0 ? left : paid),
                                style: StaffText.of(context).s(26, FontWeight.w800,
                                    left > 0 ? AppColors.primary : AppColors.success),
                              ),
                              if (left <= 0)
                                Text('مفيش باقي على العميل',
                                    style: StaffText.of(context).s(
                                        11.5, FontWeight.w400, AppColors.staffQuietText)),
                            ],
                          ),
                        ),
                        D1Stat(label: 'اتدفع', value: formatEgpAr(paid)),
                        const SizedBox(width: 10),
                        D1Stat(label: 'الإجمالي', value: formatEgpAr(total)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: D1.gap),

              // ── ١) كل قسط بكارت ───────────────────────────────────────
              const D1SectionTitle(
                  title: 'الدفعات', hint: 'الأقدم الأول، وكل قسط لوحده'),
              for (final p in mine) ...[
                _PaymentCard(payment: p, proof: proofOf['${p['id']}']),
                const SizedBox(height: 10),
              ],
            ],
          );
        },
      ),
    );
  }

  static int _kindRank(String kind) => switch (kind) {
        'deposit' => 0,
        'making' => 1,
        'delivery' => 2,
        'balance' => 3,
        _ => 4,
      };

  static int _byKindThenDate(Map<String, dynamic> a, Map<String, dynamic> b) {
    final r = _kindRank('${a['kind']}').compareTo(_kindRank('${b['kind']}'));
    if (r != 0) return r;
    return '${a['created_at'] ?? ''}'.compareTo('${b['created_at'] ?? ''}');
  }

  /// المقبوض: العمود الجديد، ولو السيرفر لسه مابيبعتوش فالمدفوعة بتحسب كاملة.
  static double _paidOf(Map<String, dynamic> p) {
    final raw = numOrNull(p['paid_egp']);
    if (raw != null) return raw;
    return '${p['state']}' == 'paid' ? (numOrNull(p['amount_egp']) ?? 0) : 0;
  }
}

class _PaymentCard extends StatelessWidget {
  const _PaymentCard({required this.payment, this.proof});

  final Map<String, dynamic> payment;
  final Map<String, dynamic>? proof;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    final kind = d1PaymentKindAr('${payment['kind']}');
    final order = '${payment['order_number'] ?? ''}';
    final amount = numOrNull(payment['amount_egp']) ?? 0;
    final paid = D1CustomerPaymentsScreen._paidOf(payment);
    final left = amount - paid;
    final state = '${payment['state']}';
    final method = '${payment['method'] ?? ''}';
    final paidAt = '${payment['paid_at'] ?? ''}';
    final created = '${payment['created_at'] ?? ''}';
    final confirmer = '${payment['verified_by_name'] ?? ''}';
    final p = proof;

    return D1Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(kind,
                        style: t.s(14, FontWeight.w700, AppColors.heading)),
                    if (order.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(order,
                          style:
                              t.s(11.5, FontWeight.w400, AppColors.staffQuietText)),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _Chip(label: _stateAr(state), tone: _toneOf(state)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(left > 0 ? 'الباقي من القسط' : 'اتقبض',
                        style: t.s(11.5, FontWeight.w500, AppColors.staffLabel)),
                    const SizedBox(height: 2),
                    Text(
                      formatEgpAr(left > 0 ? left : paid),
                      style: t.s(20, FontWeight.w800,
                          left > 0 ? AppColors.primary : AppColors.success),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('المطلوب ${formatEgpAr(amount)}',
                      style: t.s(11.5, FontWeight.w500, AppColors.staffQuietText)),
                  const SizedBox(height: 2),
                  Text(left > 0 ? 'اتقبض ${formatEgpAr(paid)}' : 'خلص',
                      style: t.s(11.5, FontWeight.w600,
                          left > 0 ? AppColors.heading : AppColors.success)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: AppColors.staffBorder),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, c) {
              final rows = <Widget>[
                D1Row(
                    label: 'الطريقة',
                    value: method.isEmpty ? '—' : d1MethodAr(method),
                    dense: true),
                D1Row(
                    label: 'الإثبات',
                    value: p == null
                        ? 'مفيش'
                        : '${_proofAr('${p['state']}')} · '
                            '${_dateAr('${p['created_at'] ?? ''}')}',
                    dense: true),
                D1Row(
                    label: 'اتسجلت',
                    value: paidAt.isEmpty ? '—' : _dateAr(paidAt),
                    dense: true),
                if (confirmer.isNotEmpty)
                  D1Row(label: 'أكّدها', value: confirmer, dense: true),
                if (paidAt.isEmpty && created.isNotEmpty)
                  D1Row(label: 'اتفتحت', value: _dateAr(created), dense: true),
              ];
              // على التابلت الصفوف بتتباعد والفراغ في النص بيبقى هو المسيطر،
              // فبنتحول لعمودين قصيرين.
              if (c.maxWidth < 560) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: rows,
                );
              }
              final half = (rows.length + 1) ~/ 2;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: rows.take(half).toList(),
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: rows.skip(half).toList(),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  static String _stateAr(String state) => switch (state) {
        'paid' => 'مدفوعة',
        'under_review' => 'مستني مراجعة',
        'rejected' => 'مرفوضة',
        'cancelled' => 'ملغية',
        _ => 'مستحقة',
      };

  static D1Tone _toneOf(String state) => switch (state) {
        'paid' => D1Tone.good,
        'rejected' => D1Tone.bad,
        'under_review' => D1Tone.warn,
        _ => D1Tone.quiet,
      };

  static String _proofAr(String state) => switch (state) {
        'approved' => 'مقبول',
        'rejected' => 'مرفوض',
        _ => 'مستني مراجعة',
      };
}

/// التاريخ بصيغة قصيرة مفهومة، ومن غير ساعة لو مش محتاجها.
String _dateAr(String iso) {
  final d = DateTime.tryParse(iso);
  if (d == null) return '—';
  final local = d.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${formatNumberAr(local.day)}/${formatNumberAr(local.month)}/'
      '${formatNumberAr(local.year)} · ${formatNumberAr(local.hour)}:${two(local.minute)}';
}

enum D1Tone { good, warn, bad, quiet }

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.tone});

  final String label;
  final D1Tone tone;

  @override
  Widget build(BuildContext context) {
    final color = switch (tone) {
      D1Tone.good => AppColors.success,
      D1Tone.warn => AppColors.warning,
      D1Tone.bad => AppColors.error,
      D1Tone.quiet => AppColors.staffLabel,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(label,
          style: StaffText.of(context).s(11.5, FontWeight.w700, color)),
    );
  }
}
