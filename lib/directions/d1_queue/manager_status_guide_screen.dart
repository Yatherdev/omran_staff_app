// اتجاه ١ — دليل حالات الطلب.
//
// المصدر الوحيد للحقيقة هنا هو `transition_request_status` في
// 20261219000001_journey_events.sql: الحالات الـ١٤ من enum `request_status`
// والانتقالات المسموحة لكل واحدة. والجملة اللي العميل بيشوفها منقولة حرفيًا
// من نفس الدالة (نص الإشعار) — مش صياغة من عندنا.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/staff_scaffold.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerStatusGuideScreen extends ConsumerWidget {
  const D1ManagerStatusGuideScreen({super.key});

  /// (الحالة، نص الإشعار اللي العميل بيشوفه، الحالات اللي بعدها)
  static const _guide = <(String, String, List<String>)>[
    ('draft', 'الطلب لسه مسودة عند العميل', ['submitted']),
    ('submitted', 'طلبك وصلنا', ['in_review', 'awaiting_customer', 'quoted']),
    ('in_review', 'طلبك تحت المراجعة',
        ['awaiting_customer', 'quoted']),
    ('awaiting_customer', 'مطلوب رد منك', ['in_review', 'quoted']),
    ('quoted', 'عرض سعر جديد', ['negotiating', 'awaiting_contract', 'in_review']),
    ('negotiating', 'فريقنا بيتفاوض على التفاصيل', ['quoted', 'awaiting_contract']),
    ('verification_requested', 'محتاجين نتحقق من حاجة', ['awaiting_contract', 'quoted']),
    ('awaiting_contract', 'العقد جاهز للمراجعة', ['contracted']),
    ('contracted', 'تم توقيع العقد', ['in_production']),
    ('in_production', 'طلبك بدأ التنفيذ', ['ready_for_delivery']),
    ('ready_for_delivery', 'طلبك جاهز للتسليم', ['delivered']),
    ('delivered', 'تم تسليم طلبك', ['closed']),
    ('closed', 'تم إغلاق الطلب', []),
    ('cancelled', 'تم إلغاء الطلب', []),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return D1Scaffold(
      appBar: const StaffAppBar(
          title: 'دليل الحالات', subtitle: '١٤ حالة واللي بعدها'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
        children: [
          D1Card(
            child: Column(
              children: [
                for (var i = 0; i < _guide.length; i++) ...[
                  if (i > 0) const Divider(height: 18),
                  _StatusRow(
                    status: _guide[i].$1,
                    meaning: _guide[i].$2,
                    next: _guide[i].$3,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: D1.gap),
          D1Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('قاعدتين بيحكموا الحركة',
                    style: StaffText.of(context)
                        .s(14, FontWeight.w700, AppColors.heading)),
                const SizedBox(height: 6),
                Text(
                  'مفيش حالة بتتخطى اللي بعدها — الانتقالات المسموحة هي المكتوبة فوق بس.',
                  style: StaffText.of(context).cardBody,
                ),
                const SizedBox(height: 4),
                Text(
                  'أي تغيير بيتسجل في سجل الإجراءات باسم اللي عمله والوقت.',
                  style: StaffText.of(context).cardBody,
                ),
                const SizedBox(height: 4),
                Text(
                  '«مسودة ← متبعت» بتحصل لما العميل يبعت الطلب بنفسه، مش من تغيير الحالة.',
                  style: StaffText.of(context).cardBody,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.status,
    required this.meaning,
    required this.next,
  });

  final String status;
  final String meaning;
  final List<String> next;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(d1StatusAr(status),
            style: t.s(14, FontWeight.w700, AppColors.heading)),
        const SizedBox(height: 2),
        Text(meaning, style: t.cardBody),
        if (next.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            'بعدها: ${next.map(d1StatusAr).join(' · ')}',
            style: t.s(11.5, FontWeight.w400, AppColors.staffQuietText),
          ),
        ],
      ],
    );
  }
}
