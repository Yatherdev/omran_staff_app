// عمودين على التابلت: الأساسي (البيانات + الإجراء) على اليمين،
// والتفاصيل المرتبطة (فلوس/مراحل/سجل/إجراءات سريعة) على الشمال.
// تحت ٩٠٥ بنكسّحهم فوق بعض — نفس الترتيب، مفيش فراغ.

import 'package:flutter/material.dart';

import 'd1_tokens.dart';

class D1Split extends StatelessWidget {
  const D1Split({
    super.key,
    required this.primary,
    required this.secondary,
    this.primaryFlex = 3,
    this.secondaryFlex = 2,
  });

  final List<Widget> primary;
  final List<Widget> secondary;
  final int primaryFlex;
  final int secondaryFlex;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 905;
        if (!wide) {
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [..._spaced(primary), ..._spaced(secondary)],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: primaryFlex,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(D1.gutter, 12, 6, 12),
                children: _spaced(primary),
              ),
            ),
            Expanded(
              flex: secondaryFlex,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(6, 12, D1.gutter, 12),
                children: _spaced(secondary),
              ),
            ),
          ],
        );
      },
    );
  }

  static List<Widget> _spaced(List<Widget> items) {
    final out = <Widget>[];
    for (final w in items) {
      out.add(w);
      out.add(const SizedBox(height: D1.gap));
    }
    return out;
  }
}

/// «إجراءات سريعة» — بيملا الفراغ بحاجات الموظف بيعملها فعلًا في اللحظة دي.
class D1QuickActions extends StatelessWidget {
  const D1QuickActions({super.key, required this.actions});

  final List<(String, IconData, VoidCallback?)> actions;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final a in actions)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: a.$3,
                borderRadius: BorderRadius.circular(D1.radius),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFFFF),
                    border: Border.all(color: const Color(0xFFDDD5CA)),
                    borderRadius: BorderRadius.circular(D1.radius),
                  ),
                  child: Row(
                    children: [
                      Icon(a.$2, size: 16, color: const Color(0xFF4E3423)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          a.$1,
                          style: const TextStyle(
                            fontFamily: 'IBMPlexSansArabic',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2A1D14),
                          ),
                        ),
                      ),
                      const Icon(Icons.chevron_left, size: 16, color: Color(0xFF8A7C6F)),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// العمود التاني الجاهز: فلوس الطلب + إجراءات سريعة + سطر سياسة.
/// بيستخدمه أي شاشة محتواها الأساسي قليل، عشان الشاشة ماتبقاش فاضية.
class D1OrderContext extends StatelessWidget {
  const D1OrderContext({
    super.key,
    required this.total,
    required this.paid,
    required this.status,
    required this.customerName,
    this.actions = const [],
    this.note = '',
  });

  final double total;
  final double paid;
  final String status;
  final String customerName;
  final List<(String, IconData, VoidCallback?)> actions;
  final String note;

  @override
  Widget build(BuildContext context) {
    final t = const TextStyle(
      fontFamily: 'IBMPlexSansArabic',
      fontSize: 13,
      fontWeight: FontWeight.w400,
      color: Color(0xFF3B2E25),
    );
    final label = t.copyWith(fontSize: 11.5, color: const Color(0xFF7A6B5E));
    String money(double v) => '${v.toStringAsFixed(0)} ج.م';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFFFF),
            border: Border.all(color: const Color(0xFFDDD5CA)),
            borderRadius: BorderRadius.circular(D1.radius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('ملخص الطلب', style: t.copyWith(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              _line(label, t, 'العميل', customerName),
              _line(label, t, 'الإجمالي', money(total)),
              _line(label, t, 'المدفوع', money(paid)),
              _line(label, t, 'الناقص', total - paid > 0 ? money(total - paid) : 'خلص'),
              _line(label, t, 'الحالة', status),
            ],
          ),
        ),
        if (actions.isNotEmpty) ...[
          const SizedBox(height: D1.gap),
          D1QuickActions(actions: actions),
        ],
        if (note.isNotEmpty) ...[
          const SizedBox(height: D1.gap),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F4F0),
              borderRadius: BorderRadius.circular(D1.radius),
            ),
            child: Text(note, style: t.copyWith(fontSize: 12, color: const Color(0xFF8A7C6F))),
          ),
        ],
      ],
    );
  }

  Widget _line(TextStyle label, TextStyle value, String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(child: Text(k, style: label)),
            Text(v, style: value),
          ],
        ),
      );
}
