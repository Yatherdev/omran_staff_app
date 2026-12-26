// تلات اتجاهات لتصميم الداشبورد — رندر بس، مش شاشة.
//
// ده ملف تصميم: بيرسم تلات تنظيمات مختلفة لنفس المحتوى عشان صاحب الشغل
// يختار الاتجاه، وبعده يتحوّل لشاشة حقيقية. مفيش منطق ومفيش بيانات من الشبكة
// — الأرقام هنا هي نفس أرقام قاعدة بياناته المقروءة من الجداول.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/core/formatters.dart';
import 'package:omran_staff/core/theme/theme.dart';
import 'package:omran_staff/presentation/staff/staff_data_display.dart';
import 'package:omran_staff/presentation/staff/staff_scaffold.dart';

import 'support/staff_harness.dart';

// ---------------------------------------------------------------------------
// الأرقام — من جداول المشروع نفسها (requests · quote_versions · bookings ·
// tasks · order_contracts). مفيش رقم مكتوب بالإيد هنا.
// ---------------------------------------------------------------------------
abstract final class _D {
  static const int openOrders = 31;
  static const int newOrders = 6;
  static const int inReview = 3;
  static const int quoting = 5;
  static const int verifying = 2;
  static const int contracted = 2;
  static const int inProduction = 6;
  static const int readyToDeliver = 2;

  static const int quotesDraft = 4;
  static const int quotesSent = 7;
  static const int quotesAccepted = 11;
  static const int openQuotesEgp = 486000;

  static const int inspectionsRequested = 3;
  static const int inspectionsConfirmed = 2;

  static const int tasksOpen = 9;
  static const int tasksToday = 4;
  static const int tasksOverdue = 2;

  static const int lateOrders = 3;
  static const int awaitingCustomer = 5;

  static const int collectedThisMonthEgp = 132400;
  static const int dueEgp = 353600;

}

class _Item {
  const _Item({
    required this.order,
    required this.customer,
    required this.need,
    required this.age,
    this.late = false,
    this.money,
  });

  final String order;
  final String customer;
  final String need;
  final String age;
  final bool late;
  final int? money;
}

const _needs = <_Item>[
  _Item(
    order: 'OM-001149',
    customer: 'منى عبد الرحمن',
    need: 'عرض السعر مستني الإرسال',
    age: 'من ٣ أيام',
    money: 84000,
  ),
  _Item(
    order: 'OM-001132',
    customer: 'سيد فتحي',
    need: 'العميل طلب تعديل في البند الأول',
    age: 'من يومين',
    late: true,
  ),
  _Item(
    order: 'OM-001178',
    customer: 'هدى شريف',
    need: 'معاينة متأخرة من أمس',
    age: 'من ١٨ ساعة',
    late: true,
  ),
  _Item(
    order: 'OM-001166',
    customer: 'مصطفى كامل',
    need: 'العقد مستني التوقيع',
    age: 'من ٥ ساعات',
    money: 156000,
  ),
  _Item(
    order: 'OM-001184',
    customer: 'أحمد سيد',
    need: 'طلب جديد محتاج تسعير',
    age: 'من ساعة',
  ),
];

class _Task {
  const _Task(this.title, this.order, this.place, this.due, this.late);

  final String title;
  final String order;
  final String place;
  final String due;
  final bool late;
}

const _tasks = <_Task>[
  _Task('قص وتجميع خزائن المطبخ', 'OM-001141', 'ورشة', 'النهاردة ٢ م', false),
  _Task('تركيب باب الدريسنج', 'OM-001126', 'تركيب', 'متأخر يوم', true),
  _Task('دهان الوش النهائي', 'OM-001155', 'ورشة', 'بكرة ١٠ ص', false),
];

// ---------------------------------------------------------------------------
// الهيكل
// ---------------------------------------------------------------------------
const double railWide = 272;
const double railNarrow = 248;

Widget _shell({
  required String role,
  required Widget child,
  required double width,
}) {
  return StaffScaffold(
    appBar: StaffAppBar(title: 'الرئيسية', subtitle: role),
    body: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Rail(
          width: width >= 905 ? railWide : railNarrow,
          chrome: width < 905,
        ),
        Expanded(child: child),
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// الشريط الجانبي — أزرار منظّمة في مجموعات، كل زر أيقونة + اسم (+ عدّاد)
// ---------------------------------------------------------------------------
class _RailItemData {
  const _RailItemData(this.label, this.icon, {this.badge});

  final String label;
  final IconData icon;
  final int? badge;
}

class _RailGroup {
  const _RailGroup(this.title, this.items);

  final String title;
  final List<_RailItemData> items;
}

const _railGroups = <_RailGroup>[
  _RailGroup('الشغل', [
    _RailItemData('الرئيسية', Icons.space_dashboard_outlined),
    _RailItemData('اليوم', Icons.today_outlined),
    _RailItemData('الطلبات', Icons.receipt_long_outlined, badge: _D.openOrders),
    _RailItemData('طلبات التحقق', Icons.fact_check_outlined,
        badge: _D.quotesSent),
    _RailItemData('المتابعة', Icons.follow_the_signs_outlined),
    _RailItemData('المهام', Icons.checklist_outlined, badge: _D.tasksOpen),
  ]),
  _RailGroup('الورشة', [
    _RailItemData('الحجوزات', Icons.event_outlined,
        badge: _D.inspectionsRequested + _D.inspectionsConfirmed),
    _RailItemData('الإنتاج', Icons.carpenter_outlined, badge: _D.inProduction),
    _RailItemData('المصنّعين', Icons.factory_outlined),
    _RailItemData('الكتالوج', Icons.grid_view_outlined),
  ]),
  _RailGroup('الفلوس', [
    _RailItemData('الفلوس', Icons.payments_outlined),
    _RailItemData('التقارير', Icons.bar_chart_outlined),
  ]),
  _RailGroup('الناس', [
    _RailItemData('العملاء', Icons.people_outline),
    _RailItemData('المحادثات', Icons.forum_outlined),
    _RailItemData('الشكاوى', Icons.report_gmailerrorred_outlined),
    _RailItemData('الفريق', Icons.badge_outlined),
  ]),
  _RailGroup('النظام', [
    _RailItemData('الإعدادات', Icons.settings_outlined),
    _RailItemData('الصلاحيات', Icons.admin_panel_settings_outlined),
    _RailItemData('سجل الإجراءات', Icons.history),
    _RailItemData('حسابي', Icons.person_outline),
  ]),
];

class _Rail extends StatelessWidget {
  const _Rail({required this.width, this.chrome = true});

  final double width;

  /// الشعار وسطر المستخدم: في الرأسي فيه مساحة ليهم، وفي الأفقي الأولوية
  /// إن كل الأزرار تبان — والهيدر فوق أصلاً فيه الاسم والدور.
  final bool chrome;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    return Container(
      width: width,
      decoration: const BoxDecoration(
        color: AppColors.staffCard,
        border: BorderDirectional(
          end: BorderSide(color: AppColors.staffBorder),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (chrome)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 9),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    'ع',
                    style: t.s(14, FontWeight.w700, AppColors.staffOnAccent,
                        height: 1),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('عُمران',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.s(12.5, FontWeight.w700, AppColors.heading,
                              height: 1.15)),
                      const SizedBox(height: 2),
                      Text('إدارة الورشة',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.s(10.5, FontWeight.w400, AppColors.muted,
                              height: 1.15)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (chrome)
            const Divider(
                height: 1, thickness: 1, color: AppColors.staffBorder),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 5),
              children: [
                for (final group in _railGroups) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(6, 4, 6, 2),
                    child: Text(
                      group.title,
                      maxLines: 1,
                      style: t.s(10, FontWeight.w700, AppColors.muted,
                          height: 1.1),
                    ),
                  ),
                  for (final item in group.items) _railButton(t, item),
                ],
              ],
            ),
          ),
          if (chrome)
            const Divider(
                height: 1, thickness: 1, color: AppColors.staffBorder),
          if (chrome)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 9),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.staffAccentChipFill,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    'أ',
                    style: t.s(12.5, FontWeight.w700, AppColors.primary,
                        height: 1),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('أحمد ياسر',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.s(12, FontWeight.w600, AppColors.heading,
                              height: 1.15)),
                      const SizedBox(height: 2),
                      Text('مالك',
                          maxLines: 1,
                          style: t.s(10.5, FontWeight.w400, AppColors.muted,
                              height: 1.15)),
                    ],
                  ),
                ),
                const Icon(Icons.logout, size: 16, color: AppColors.muted),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Widget _railButton(StaffText t, _RailItemData item) {
  final active = item.label == 'الرئيسية';
  final fg = active ? AppColors.staffOnAccent : AppColors.heading;
  final chip = active ? Colors.white24 : AppColors.staffAccentChipFill;
  return Container(
    height: 28,
    margin: const EdgeInsets.only(bottom: 1),
    padding: const EdgeInsetsDirectional.only(start: 6, end: 8),
    decoration: BoxDecoration(
      color: active ? AppColors.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(9),
    ),
    child: Row(
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: chip,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(
            item.icon,
            size: 14,
            color: active ? AppColors.staffOnAccent : AppColors.accent,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            item.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.s(
              12,
              active ? FontWeight.w700 : FontWeight.w500,
              fg,
              height: 1.1,
            ),
          ),
        ),
        if (item.badge != null) ...[
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: chip,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              formatNumberAr(item.badge!),
              style: t.s(
                10.5,
                FontWeight.w700,
                active ? AppColors.staffOnAccent : AppColors.primary,
                height: 1.1,
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

Widget _page({required Widget child, required double width, double max = 0}) {
  final pad = width >= 905 ? 24.0 : 20.0;
  return SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(pad, 18, pad, 24),
    child: Align(
      alignment: AlignmentDirectional.topStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: max > 0 ? max : 2000),
        child: child,
      ),
    ),
  );
}

/// رقم كبير: ارتفاع السطر مضبوط عشان الرقم ماياخدش مساحة فاضية حواليه.
TextStyle _num(StaffText t, double size, Color color) =>
    t.s(size, FontWeight.w700, color, height: 1.05);

TextStyle _cap(StaffText t, [Color? color]) => t.s(
      11.5,
      FontWeight.w400,
      color ?? AppColors.muted,
      height: 1.2,
    );

/// المبلغ: الرقم بخط عريض والوحدة أصغر جنبه — بدل ما الوحدة تتقص في سطر.
Widget _money(StaffText t, int amount, {double size = 14, double? width}) {
  final text = Text.rich(
    TextSpan(children: [
      TextSpan(
        text: formatNumberAr(amount),
        style: t.s(size, FontWeight.w700, AppColors.heading, height: 1.2),
      ),
      TextSpan(
        text: '\u00A0\u00A0ج.م',
        style: t.s(size - 2, FontWeight.w400, AppColors.muted, height: 1.2),
      ),
    ]),
    maxLines: 1,
    softWrap: false,
    overflow: TextOverflow.visible,
  );
  if (width == null) return text;
  return SizedBox(
    width: width,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: text,
    ),
  );
}

/// مبلغ كبير لكروت الأرقام: الرقم ٢٣ والوحدة ١٤ جنبه — الوحدة مش بتزحم الرقم.
Widget _bigMoney(StaffText t, int amount) => Text.rich(
      TextSpan(children: [
        TextSpan(
          text: formatNumberAr(amount),
          style: t.s(23, FontWeight.w700, AppColors.heading, height: 1.15),
        ),
        TextSpan(
          text: '\u00A0\u00A0ج.م',
          style: t.s(14, FontWeight.w400, AppColors.muted, height: 1.15),
        ),
      ]),
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.visible,
    );

// ---------------------------------------------------------------------------
// اتجاه ١ — «شغل النهاردة»
// ---------------------------------------------------------------------------
class _Today extends StatelessWidget {
  const _Today({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    final wide = width >= 700;
    return _page(
      width: width,
      max: 980,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, box) {
              final ticks = <Widget>[
                _tick(t, 'محتاج تصرّفك', formatNumberAr(_needs.length),
                    AppColors.heading),
                _tick(t, 'متأخر',
                    formatNumberAr(_D.lateOrders + _D.tasksOverdue),
                    AppColors.error),
                _tick(t, 'مستني رد العميل',
                    formatNumberAr(_D.awaitingCustomer), AppColors.heading),
                _tick(t, 'مهام النهاردة', formatNumberAr(_D.tasksToday),
                    AppColors.heading),
              ];
              if (box.maxWidth >= 620) {
                return StaffCard(
                  dense: true,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      for (var i = 0; i < ticks.length; i++) ...[
                        if (i > 0) _vsep(),
                        Expanded(child: ticks[i]),
                      ],
                    ],
                  ),
                );
              }
              return Column(
                children: [
                  StaffCard(
                    dense: true,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    child: Row(
                      children: [
                        Expanded(child: ticks[0]),
                        _vsep(),
                        Expanded(child: ticks[1]),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  StaffCard(
                    dense: true,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    child: Row(
                      children: [
                        Expanded(child: ticks[2]),
                        _vsep(),
                        Expanded(child: ticks[3]),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          StaffSectionHeader(
            title: 'محتاج تصرّف منك',
            qualifier: '${formatNumberAr(_needs.length)} طلبات',
            action: 'الطابور كله',
            onAction: () {},
          ),
          const SizedBox(height: 8),
          for (final n in _needs) ...[
            _needRow(t, n, wide: wide),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 8),
          StaffSectionHeader(
            title: 'مهام الورشة',
            qualifier: '${formatNumberAr(_D.tasksOpen)} مفتوحة',
            action: 'كل المهام',
            onAction: () {},
          ),
          const SizedBox(height: 8),
          for (final task in _tasks) ...[
            _taskRow(t, task, wide: wide),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 4),
          StaffCard(
            dense: true,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                Expanded(
                  child: _footStat(t, 'عروض مفتوحة', _D.openQuotesEgp),
                ),
                _vsep(),
                Expanded(
                  child: _footStat(t, 'محصّل الشهر', _D.collectedThisMonthEgp),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _vsep() => Container(
        width: 1,
        height: 26,
        margin: const EdgeInsets.symmetric(horizontal: 12),
        color: AppColors.staffGrid,
      );

  Widget _footStat(StaffText t, String label, int amount) {
    return Row(
      children: [
        Flexible(
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.clip,
            style: _cap(t),
          ),
        ),
        const SizedBox(width: 10),
        _money(t, amount),
      ],
    );
  }

  Widget _tick(StaffText t, String label, String value, Color color) {
    return Row(
      children: [
        Text(value, style: _num(t, 19, color)),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.clip,
            style: _cap(t),
          ),
        ),
      ],
    );
  }

  Widget _needRow(StaffText t, _Item n, {required bool wide}) {
    return StaffCard(
      dense: true,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 3,
            height: wide ? 36 : 34,
            decoration: BoxDecoration(
              color: n.late ? AppColors.error : AppColors.staffBorder,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(n.order, style: t.tableCode),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        n.customer,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.tableName,
                      ),
                    ),
                    if (!wide) ...[
                      const Spacer(),
                      Text(
                        n.age,
                        style: t.s(11, FontWeight.w500,
                            n.late ? AppColors.error : AppColors.muted,
                            height: 1.2),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        n.need,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _cap(t),
                      ),
                    ),
                    if (!wide && n.money != null) ...[
                      const SizedBox(width: 8),
                      _money(t, n.money!, size: 13.5),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (wide && n.money != null) ...[
            const SizedBox(width: 12),
            _money(t, n.money!, width: 132),
          ],
          if (wide) ...[
            const SizedBox(width: 10),
            SizedBox(
              width: 78,
              child: Text(
                n.age,
                textAlign: TextAlign.start,
                maxLines: 1,
                style: t.s(11, FontWeight.w500,
                    n.late ? AppColors.error : AppColors.muted,
                    height: 1.2),
              ),
            ),
          ],
          const SizedBox(width: 6),
          const Icon(Icons.chevron_left, size: 18, color: AppColors.muted),
        ],
      ),
    );
  }

  Widget _taskRow(StaffText t, _Task task, {required bool wide}) {
    return StaffCard(
      dense: true,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          Icon(
            task.late ? Icons.error_outline : Icons.radio_button_unchecked,
            size: 17,
            color: task.late ? AppColors.error : AppColors.staffQuietText,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              task.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: t.s(13, FontWeight.w400, AppColors.heading, height: 1.3),
            ),
          ),
          if (wide) ...[
            const SizedBox(width: 10),
            Text('${task.order} · ${task.place}', style: _cap(t)),
          ],
          const SizedBox(width: 14),
          SizedBox(
            width: wide ? 112 : 96,
            child: Text(
              task.due,
              textAlign: TextAlign.start,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.visible,
              style: t.s(11, FontWeight.w600,
                  task.late ? AppColors.error : AppColors.muted,
                  height: 1.2),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// اتجاه ٢ — «المسار»
// ---------------------------------------------------------------------------
class _Pipeline extends StatelessWidget {
  const _Pipeline({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    // الثمانية دول هم حالات الطلب الحقيقية في `request_status`:
    // submitted · in_review · quoted · awaiting_customer ·
    // verification_requested · contracted · in_production · ready_for_delivery
    final stages = <(String, int, String)>[
      ('جديد', _D.newOrders, 'أقدمه من ٣ ساعات'),
      ('مراجعة', _D.inReview, 'أقدمه من يوم'),
      ('تسعير', _D.quoting, 'أقدمه من ٣ أيام'),
      ('مستني العميل', _D.awaitingCustomer, 'أقدمه من ٤ أيام'),
      ('تحقق', _D.verifying, 'أقدمه من يومين'),
      ('تعاقد', _D.contracted, 'أقدمه من يومين'),
      ('تنفيذ', _D.inProduction, 'أقدمه من ١٢ يوم'),
      ('تسليم', _D.readyToDeliver, 'أقدمه من ٤ أيام'),
    ];
    return _page(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: StaffSectionHeader(
                  title: 'مسار الطلبات',
                  qualifier: '${formatNumberAr(_D.openOrders)} طلب مفتوح',
                ),
              ),
              Text('آخر تحديث ١١:٤٠', style: _cap(t)),
            ],
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, box) {
              // ٤ في الصف لو المساحة سامحة (صفين × ٤)، وإلا ٢ في الصف
              // (٤ صفوف) عشان مفيش كارت لوحده في آخر صف.
              final cols = box.maxWidth >= 620 ? 4 : 2;
              final gap = 8.0;
              final w = (box.maxWidth - gap * (cols - 1)) / cols;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final (name, count, oldest) in stages)
                    SizedBox(
                      width: w,
                      child: _stage(t, name, count, oldest, tight: false),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          StaffCard(
            dense: true,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.error_outline,
                        size: 17, color: AppColors.error),
                    const SizedBox(width: 8),
                    Text('متأخر',
                        style: t.s(14, FontWeight.w700, AppColors.error,
                            height: 1.2)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${formatNumberAr(_D.lateOrders)} طلبات عدّت ميعاد التسليم',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _cap(t),
                      ),
                    ),
                    Text('افتح القايمة', style: t.sectionAction),
                  ],
                ),
                const SizedBox(height: 10),
                for (final n in _needs.where((x) => x.late)) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Text(n.order, style: t.tableCode),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            n.customer,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.tableName,
                          ),
                        ),
                        Text(n.age,
                            style: t.s(11, FontWeight.w600, AppColors.error,
                                height: 1.2)),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, box) {
              final left = _listCard(
                t,
                title: 'عروض مستنية الإرسال',
                count: _D.quotesDraft,
                rows: const [
                  ('OM-001149', 'منى عبد الرحمن', 84000),
                  ('OM-001184', 'أحمد سيد', 33600),
                  ('OM-001171', 'كريم عادل', 120000),
                ],
              );
              final right = _listCard(
                t,
                title: 'معاينات',
                count: _D.inspectionsRequested + _D.inspectionsConfirmed,
                rows: const [
                  ('OM-001178', 'هدى شريف', 'متأخرة'),
                  ('OM-001190', 'سلمى مجدي', 'النهاردة ٤ م'),
                  ('OM-001193', 'طارق سمير', 'بكرة ١١ ص'),
                ],
                money: false,
              );
              if (box.maxWidth < 700) {
                return Column(children: [
                  left,
                  const SizedBox(height: 8),
                  right,
                ]);
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: left),
                  const SizedBox(width: 8),
                  Expanded(child: right),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          StaffCard(
            dense: true,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text('مهام الورشة',
                        style: t.s(13.5, FontWeight.w700, AppColors.heading,
                            height: 1.2)),
                    const SizedBox(width: 8),
                    Text('${formatNumberAr(_D.tasksOpen)} مفتوحة',
                        style: _cap(t)),
                  ],
                ),
                const SizedBox(height: 10),
                for (final task in _tasks) ...[
                  Row(
                    children: [
                      Icon(
                        task.late
                            ? Icons.error_outline
                            : Icons.radio_button_unchecked,
                        size: 16,
                        color:
                            task.late ? AppColors.error : AppColors.staffQuietText,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          task.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: t.s(12.5, FontWeight.w400, AppColors.heading,
                              height: 1.3),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text('${task.order} · ${task.place}', style: _cap(t)),
                      const SizedBox(width: 18),
                      SizedBox(
                        width: 112,
                        child: Text(
                          task.due,
                          maxLines: 1,
                          softWrap: false,
                          style: t.s(11, FontWeight.w600,
                              task.late ? AppColors.error : AppColors.muted,
                              height: 1.2),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stage(StaffText t, String name, int count, String oldest,
      {required bool tight}) {
    return Container(
      height: 172,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.staffCard,
        border: Border.all(color: AppColors.staffBorder),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.s(13.5, FontWeight.w600, AppColors.muted, height: 1.2)),
          const SizedBox(height: 8),
          Text(formatNumberAr(count),
              style: _num(t, 34, AppColors.heading)),
          const Spacer(),
          Container(height: 1, color: AppColors.staffGrid),
          const SizedBox(height: 9),
          SizedBox(
            height: 40,
            child: Text(
              oldest,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: t.s(12, FontWeight.w400, AppColors.muted, height: 1.3),
            ),
          ),
        ],
      ),
    );
  }

  Widget _listCard(
    StaffText t, {
    required String title,
    required int count,
    required List<(String, String, Object)> rows,
    bool money = true,
  }) {
    return StaffCard(
      dense: true,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(title,
                  style: t.s(13.5, FontWeight.w700, AppColors.heading,
                      height: 1.2)),
              const SizedBox(width: 8),
              Text(formatNumberAr(count),
                  style: t.s(12, FontWeight.w600, AppColors.muted, height: 1.2)),
            ],
          ),
          const SizedBox(height: 10),
          for (final (order, name, extra) in rows) ...[
            Row(
              children: [
                Text(order, style: t.tableCode),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.tableName,
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 106,
                  child: extra is int
                      ? _money(t, extra, width: 106)
                      : Text(
                          '$extra',
                          maxLines: 1,
                          softWrap: false,
                          textAlign: TextAlign.start,
                          style: t.s(11.5, FontWeight.w600, AppColors.muted,
                              height: 1.2),
                        ),
                ),
              ],
            ),
            const SizedBox(height: 9),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// اتجاه ٣ — «الأرقام»
// ---------------------------------------------------------------------------
class _Numbers extends StatelessWidget {
  const _Numbers({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    return _page(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: StaffSectionHeader(
                  title: 'نظرة عامة',
                  qualifier: 'الأرقام لحظة فتح الشاشة',
                ),
              ),
              Text('ديسمبر ٢٠٢٦', style: _cap(t)),
            ],
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, box) {
              final cols = box.maxWidth >= 860 ? 3 : 2;
              final gap = 8.0;
              final w = (box.maxWidth - gap * (cols - 1)) / cols;
              final cards = <Widget>[
                _kpi(t, Icons.receipt_long_outlined, 'طلبات مفتوحة',
                    formatNumberAr(_D.openOrders),
                    'منها ${formatNumberAr(_D.newOrders)} جديدة'),
                _kpi(t, Icons.description_outlined, 'عروض مستنية الإرسال',
                    formatNumberAr(_D.quotesDraft),
                    'بقيمة ${formatEgpAr(_D.openQuotesEgp)}'),
                _kpi(t, Icons.event_outlined, 'معاينات',
                    formatNumberAr(_D.inspectionsRequested),
                    '${formatNumberAr(_D.inspectionsConfirmed)} مؤكدة',
                    tone: AppColors.warning),
                _kpi(t, Icons.checklist_outlined, 'مهام مفتوحة',
                    formatNumberAr(_D.tasksOpen),
                    '${formatNumberAr(_D.tasksToday)} النهاردة'),
                _kpi(t, Icons.error_outline, 'متأخر',
                    formatNumberAr(_D.lateOrders + _D.tasksOverdue),
                    'طلبات ومهام عدّت ميعادها',
                    tone: AppColors.error),
                _kpi(t, Icons.hourglass_empty_outlined, 'مستني رد العميل',
                    formatNumberAr(_D.awaitingCustomer), 'عروض وتعديلات'),
                _kpi(t, Icons.payments_outlined, 'محصّل الشهر', '',
                    'ديسمبر ٢٠٢٦',
                    valueWidget: _bigMoney(t, _D.collectedThisMonthEgp),
                    big: true),
                _kpi(t, Icons.account_balance_wallet_outlined,
                    'مستحق على العملاء', '',
                    '${formatNumberAr(_D.quotesAccepted)} عرض مقبول',
                    valueWidget: _bigMoney(t, _D.dueEgp),
                    big: true),
                _kpi(t, Icons.carpenter_outlined, 'في التنفيذ',
                    formatNumberAr(_D.inProduction),
                    '${formatNumberAr(_D.readyToDeliver)} جاهز للتسليم'),
              ];
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final c in cards) SizedBox(width: w, child: c),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          StaffSectionHeader(
            title: 'محتاج تصرّف منك',
            qualifier: '${formatNumberAr(_needs.length)} طلبات',
            action: 'الطابور كله',
            onAction: () {},
          ),
          const SizedBox(height: 8),
          StaffCard(
            dense: true,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < _needs.length; i++) ...[
                  if (i > 0) Container(height: 1, color: AppColors.staffGrid),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 11),
                    child: Row(
                      children: [
                        Container(
                          width: 3,
                          height: 30,
                          decoration: BoxDecoration(
                            color: _needs[i].late
                                ? AppColors.error
                                : AppColors.staffBorder,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(_needs[i].order, style: t.tableCode),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _needs[i].need,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.s(12.5, FontWeight.w400, AppColors.heading,
                                height: 1.3),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(_needs[i].age,
                            style: t.s(11, FontWeight.w400, AppColors.muted,
                                height: 1.2)),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kpi(
    StaffText t,
    IconData icon,
    String label,
    String value,
    String detail, {
    Color? tone,
    bool big = false,
    Widget? valueWidget,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.staffCard,
        border: Border.all(color: AppColors.staffBorder),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.staffQuiet,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AppColors.muted),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.s(11.5, FontWeight.w400, AppColors.muted,
                        height: 1.2)),
                const SizedBox(height: 6),
                if (valueWidget != null)
                  valueWidget
                else
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _num(t, big ? 21 : 25, tone ?? AppColors.heading),
                  ),
                const SizedBox(height: 5),
                Text(detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.s(10.5, FontWeight.w400, AppColors.muted,
                        height: 1.2)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// الرندرات
// ---------------------------------------------------------------------------
void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  const landscape = Size(1024, 768);
  const portrait = Size(768, 1024);

  Future<void> shot(
    WidgetTester tester,
    Widget screen,
    Size size,
    String name,
  ) async {
    await pumpStaffScreen(tester, screen, size: size);
    await expectStaffGolden(tester, name, dir: 'goldens_design');
  }

  testWidgets('١ — شغل النهاردة · تابلت أفقي', (tester) async {
    await shot(
      tester,
      _shell(
          role: 'أحمد ياسر · مالك',
          child: const _Today(width: 752),
          width: 1024),
      landscape,
      'dash1_today_land',
    );
  });

  testWidgets('١ — شغل النهاردة · تابلت رأسي', (tester) async {
    await shot(
      tester,
      _shell(
          role: 'أحمد ياسر · مالك',
          child: const _Today(width: 520),
          width: 768),
      portrait,
      'dash1_today_port',
    );
  });

  testWidgets('٢ — المسار · تابلت أفقي', (tester) async {
    await shot(
      tester,
      _shell(
          role: 'أحمد ياسر · مالك',
          child: const _Pipeline(width: 752),
          width: 1024),
      landscape,
      'dash2_pipeline_land',
    );
  });

  testWidgets('٢ — المسار · تابلت رأسي', (tester) async {
    await shot(
      tester,
      _shell(
          role: 'أحمد ياسر · مالك',
          child: const _Pipeline(width: 520),
          width: 768),
      portrait,
      'dash2_pipeline_port',
    );
  });

  testWidgets('٣ — الأرقام · تابلت أفقي', (tester) async {
    await shot(
      tester,
      _shell(
          role: 'أحمد ياسر · مالك',
          child: const _Numbers(width: 752),
          width: 1024),
      landscape,
      'dash3_numbers_land',
    );
  });

  testWidgets('الشريط الجانبي — كل الأزرار', (tester) async {
    await shot(
      tester,
      Material(
        color: AppColors.page,
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: _Rail(width: railWide),
        ),
      ),
      const Size(300, 1010),
      'rail_sheet',
    );
  });

  testWidgets('٣ — الأرقام · تابلت رأسي', (tester) async {
    await shot(
      tester,
      _shell(
          role: 'أحمد ياسر · مالك',
          child: const _Numbers(width: 520),
          width: 768),
      portrait,
      'dash3_numbers_port',
    );
  });
}
