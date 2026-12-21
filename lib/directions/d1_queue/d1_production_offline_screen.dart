// اتجاه ١ — الورشة أوفلاين: إيه اللي اتحفظ وإيه اللي مستني الشبكة.

import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ProductionOfflineScreen extends StatelessWidget {
  const D1ProductionOfflineScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'أوفلاين'),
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
                      Text('مفيش نت في الورشة',
                          style: StaffText.of(context).s(15, FontWeight.w700, AppColors.staffBadText)),
                      const SizedBox(height: 6),
                      Text('الشغل اللي سجلته بيتحفظ على الجهاز وبيتبعت لوحده لما النت يرجع.',
                          style: StaffText.of(context).s(12.5, FontWeight.w400, AppColors.staffLabel)),
                    ],
                  ),
                ),
                const SizedBox(height: D1.gap),
                const D1SectionTitle(title: 'المستني الشبكة'),
                D1Card(
                  child: Column(
                    children: [
                      D1Row(label: 'مراحل متسجلة', value: 'بتتبعت أول ما النت يرجع'),
                      D1Row(label: 'صور مرفوعة', value: 'بتستنى نفس الحاجة'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          D1NextAction(
            cta: 'جرّب تاني',
            action: 'جرّب تاني',
            reason: 'أول ما الشبكة ترجع كل حاجة تتبعت',
            onPressed: () => staffToast(context, 'اتجاه تجريبي: إعادة المحاولة في الشاشة الأصلية',
                kind: StaffToastKind.info),
          ),
        ],
      ),
    );
  }
}
