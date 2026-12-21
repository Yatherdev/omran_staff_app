// اتجاه ١ — مفيش نت: إعادة محاولة آخر كتابة فشلت، بنفس البيانات.
//
// مفيش طابور أوفلاين: اللي فشل بيتخزن في الذاكرة (اسمه + النداء نفسه)، ولو
// التطبيق اتقفل قبل ما تنجح المحاولة، المحاولة بتضيع — والشاشة بتقول كده
// بصراحة بدل ما توعد بحفظ على الجهاز مش موجود.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_retry.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ProductionOfflineScreen extends ConsumerStatefulWidget {
  const D1ProductionOfflineScreen({super.key});

  @override
  ConsumerState<D1ProductionOfflineScreen> createState() =>
      _D1ProductionOfflineScreenState();
}

class _D1ProductionOfflineScreenState
    extends ConsumerState<D1ProductionOfflineScreen> {
  bool _busy = false;

  Future<void> _retry() async {
    final write = ref.read(pendingWriteProvider);
    if (write == null || _busy) return;
    setState(() => _busy = true);
    try {
      await write.run();
      ref.read(pendingWriteProvider.notifier).clear();
      if (!mounted) return;
      staffToastOk(context, 'اتنفذت — ${write.label}');
    } catch (e) {
      if (!mounted) return;
      staffToast(context, 'لسه فاشلة: ${staffErrorMessage(e)}',
          kind: StaffToastKind.error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending = ref.watch(pendingWriteProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'مفيش نت'),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
              children: [
                D1Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('الشبكة قطعت',
                          style: StaffText.of(context)
                              .s(15, FontWeight.w700, AppColors.staffBadText)),
                      const SizedBox(height: 6),
                      Text(
                          'أي حاجة كتبتها ومكانتش اتبعتت، تقدر تعيدها من هنا بنفس البيانات.',
                          style: StaffText.of(context)
                              .s(12.5, FontWeight.w400, AppColors.staffLabel)),
                    ],
                  ),
                ),
                const SizedBox(height: D1.gap),
                const D1SectionTitle(title: 'المستني الإرسال'),
                D1Card(
                  child: Column(
                    children: [
                      if (pending == null)
                        D1Row(
                            label: 'آخر محاولة',
                            value: 'مفيش حاجة فشلت',
                            strong: true)
                      else ...[
                        D1Row(label: 'اللي فشل', value: pending.label, strong: true),
                        const D1Row(
                            label: 'البيانات',
                            value: 'محفوظة في التطبيق لحد المحاولة'),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: D1.gap),
                D1Card(
                  child: Text(
                    'لو قفلت التطبيق قبل ما المحاولة تنجح، هتضطر تعيد الخطوة من أولها — مفيش حفظ دائم على الجهاز.',
                    style: StaffText.of(context)
                        .s(12, FontWeight.w400, AppColors.staffQuietText),
                  ),
                ),
              ],
            ),
          ),
          D1NextAction(
            cta: _busy ? 'بيحاول…' : 'جرّب تاني',
            action: pending == null
                ? 'مفيش حاجة تتعاد'
                : 'عيد: ${pending.label}',
            reason: pending == null
                ? 'مفيش كتابة فشلت — الشاشة دي للمحاولات اللي وقعت'
                : 'نفس البيانات، من غير ما تكتب تاني',
            onPressed: pending == null || _busy ? null : _retry,
          ),
        ],
      ),
    );
  }
}
