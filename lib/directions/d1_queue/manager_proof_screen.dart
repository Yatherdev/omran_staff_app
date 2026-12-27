// اتجاه ١ — إثبات دفع واحد: المبلغ، الطريقة، والصورة اللي اترفعت.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/auth/staff_session.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';
import '../../presentation/staff/staff_photo_gallery.dart';
import '../../core/num_parse.dart';

class D1ManagerProofScreen extends ConsumerWidget {
  const D1ManagerProofScreen({super.key, this.proofId = ''});

  final String proofId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerProofsProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'إثبات دفع', subtitle: 'الصورة والمبلغ'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(managerProofsProvider),
        ),
        data: (rows) {
          if (rows.isEmpty) {
            return const D1Empty(title: 'مفيش إثباتات', message: 'مفيش إثباتات دفع مستنية.');
          }
          final p = rows.firstWhere(
            (r) => '${r['id']}' == proofId,
            orElse: () => rows.first,
          );
          final payment = (p['payment'] as Map?)?.cast<String, dynamic>() ?? const {};
          final amount = numOrNull(payment['amount_egp']) ?? 0;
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
                            amount > 0 ? formatEgpAr(amount) : '—',
                            style: StaffText.of(context)
                                .s(22, FontWeight.w700, AppColors.heading),
                          ),
                          const SizedBox(height: 6),
                          D1Row(
                            label: 'الطريقة',
                            value: d1MethodAr('${payment['method'] ?? ''}'),
                          ),
                          D1Row(
                            label: 'النوع',
                            value: '${payment['kind'] ?? '—'}' == 'deposit'
                                ? 'مقدم'
                                : '${payment['kind'] ?? '—'}',
                          ),
                          D1Row(label: 'المرجع', value: '${p['reference'] ?? '—'}', ltr: true),
                          D1Row(label: 'العميل', value: '${p['customer_name'] ?? '—'}'),
                          D1Row(label: 'الطلب', value: '${p['order_number'] ?? '—'}'),
                          D1Row(label: 'الحالة', value: d1StatusAr('${p['state'] ?? ''}')),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    const D1SectionTitle(title: 'الصورة', hint: 'اللي اترفعت'),
                    // الصورة نفسها اللي العميل رفعها — مفيش تأكيد من غير رؤية.
                    StaffRemotePhotoGrid(
                      bucket: 'payment-proofs',
                      paths: [
                        if (('${p['storage_path'] ?? ''}').isNotEmpty)
                          '${p['storage_path']}',
                      ],
                      captions: const ['إثبات التحويل · اضغط على الصورة للتكبير'],
                      crossAxisCount: 1,
                      emptyLabel: 'مفيش صورة مرفوعة على الدفعة دي',
                    ),
                  ],
                ),
              ),
              // القرار (قبول/رفض الإثبات) للخبير: مفتاح record_payment.
              // الإدارة والمالك بيشوفوا الصورة والبيانات بس.
              if (!(staffSessionNow(ref)?.can('record_payment') ?? false))
                Container(
                  width: double.infinity,
                  color: AppColors.staffQuiet,
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 10, D1.gutter, 12),
                  child: Text(
                    'مراجعة الإثبات من صلاحيات الخبير — إنت بتشوف البيانات بس.',
                    style: StaffText.of(context).s(
                        12.5, FontWeight.w400, AppColors.staffQuietText),
                  ),
                )
              else
              Container(
                decoration: const BoxDecoration(
                  color: AppColors.staffCard,
                  border: Border(top: BorderSide(color: AppColors.staffBorder)),
                ),
                padding: const EdgeInsets.fromLTRB(D1.gutter, 10, D1.gutter, 12),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      Expanded(
                        child: D1RunButton(
                          label: 'ارفض',
                          filled: false,
                          done: 'الإثبات اترفض',
                          run: () async {
                            // سبب الرفض بيتكتب، مش جاهز: العميل بيشوفه.
                            final reason = await _askRejectReason(context);
                            if (reason == null || reason.isEmpty) return;
                            await staffReviewPaymentProof(
                              proofId: '${p['id'] ?? ''}',
                              approve: false,
                              reason: reason,
                            );
                            ref.invalidate(managerProofsProvider);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: D1RunButton(
                          label: 'أكّد الإثبات',
                          done: 'الإثبات اتأكد',
                          run: () async {
                            await staffReviewPaymentProof(
                              proofId: '${p['id'] ?? ''}',
                              approve: true,
                            );
                            ref.invalidate(managerProofsProvider);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// سبب الرفض — سطر واحد، مطلوب. رجوع بـnull معناه المستخدم قفل.
  static Future<String?> _askRejectReason(BuildContext context) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('سبب الرفض'),
          content: TextField(
            controller: controller,
            autofocus: true,
            minLines: 1,
            maxLines: 2,
            onChanged: (_) => setLocal(() {}),
            decoration: const InputDecoration(hintText: 'العميل هيشوف السبب ده'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('إلغاء'),
            ),
            // الزرار مقفول لحد ما يكتب سبب: الرفض من غير سبب مش بيتبعت.
            TextButton(
              onPressed: controller.text.trim().isEmpty
                  ? null
                  : () => Navigator.of(ctx).pop(controller.text.trim()),
              child: const Text('ارفض'),
            ),
          ],
        ),
      ),
    );
    return reason;
  }
}
