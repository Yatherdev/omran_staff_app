// اتجاه ١ — المراجعة: الطلب واضح ولا محتاج ترجيع للعميل؟

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ReviewScreen extends ConsumerStatefulWidget {
  const D1ReviewScreen({super.key, required this.orderId});

  final String orderId;

  @override
  ConsumerState<D1ReviewScreen> createState() => _D1ReviewScreenState();
}

class _D1ReviewScreenState extends ConsumerState<D1ReviewScreen> {
  /// منع الإرسال مرتين: أول دوسة بتقفل الزرار لحد ما الرد يرجع.
  bool _sending = false;

  @override
  Widget build(BuildContext context) {
    final orderId = widget.orderId;
    final detail = ref.watch(employeeOrderDetailProvider(orderId));
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'المراجعة'),
      body: detail.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(employeeOrderDetailProvider(orderId)),
        ),
        data: (d) {
          // قائمة تحقق بدل القرار في الدماغ.
          final checks = <(String, bool)>[
            ('المقاسات واضحة', d.widthCm != null || d.depthCm != null),
            ('الخامة محددة', d.materials.isNotEmpty),
            ('صور العميل موجودة', d.photos.isNotEmpty),
            ('مكان التركيب متحدد', d.placeReady != null),
          ];
          final unclear = checks.where((c) => !c.$2).toList();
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
                            unclear.isEmpty ? 'الطلب واضح — كمّل' : 'محتاج توضيح من العميل',
                            style: StaffText.of(context).s(
                              15,
                              FontWeight.w700,
                              unclear.isEmpty ? AppColors.staffOkText : AppColors.staffBadText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          for (final c in checks)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  Icon(c.$2 ? Icons.check : Icons.close,
                                      size: 14,
                                      color: c.$2 ? AppColors.staffOkText : AppColors.staffBadText),
                                  const SizedBox(width: 6),
                                  Text(c.$1,
                                      style: StaffText.of(context)
                                          .s(12.5, FontWeight.w400, AppColors.staffLabel)),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (d.needs.isNotEmpty) ...[
                      const SizedBox(height: D1.gap),
                      const D1SectionTitle(title: 'احتياجات العميل'),
                      D1Card(
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final n in d.needs)
                              Chip(label: Text(n, style: StaffText.of(context).s(11.5, FontWeight.w400, AppColors.staffLabel))),
                          ],
                        ),
                      ),
                    ],
                    if (d.notes.isNotEmpty) ...[
                      const SizedBox(height: D1.gap),
                      const D1SectionTitle(title: 'ملاحظات العميل'),
                      D1Card(child: Text(d.notes, style: StaffText.of(context).cardBody)),
                    ],
                  ],
                ),
              ),
              D1NextAction(
                cta: 'ابعت',
                action: unclear.isEmpty ? 'ابعت للعميل إن الطلب واضح' : 'رجّع للعميل بـ${unclear.length} سؤال',
                reason: unclear.isEmpty ? 'مفيش نواقص' : 'عشان ماتسعّرش على بيانات ناقصة',
                // بيبعت المراجعة فعلًا: النواقص بتتحول أسئلة للعميل.
                onPressed: () async {
                  if (_sending) return;
                  setState(() => _sending = true);
                  try {
                    await staffSubmitOrderReview(
                      requestId: orderId,
                      notesAr: [
                        if (unclear.isEmpty)
                          'الطلب واضح وجاهز للتسعير'
                        else
                          for (final c in unclear) 'محتاج توضيح: ${c.$1}',
                      ],
                    );
                    if (!context.mounted) return;
                    staffToastOk(context, 'المراجعة اتبعتت للعميل');
                    ref.invalidate(employeeOrderDetailProvider(orderId));
                  } catch (e) {
                    if (!context.mounted) return;
                    staffToast(context, 'فشل: ${staffErrorMessage(e)}',
                        kind: StaffToastKind.error);
                  } finally {
                    if (mounted) setState(() => _sending = false);
                  }
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
