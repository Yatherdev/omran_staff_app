import 'package:flutter/material.dart';

import 'package:omran_staff/core/formatters.dart';
import 'package:omran_staff/core/theme/theme.dart';
import 'package:omran_staff/presentation/staff/staff_labels.dart';

import '../../test/support/staff_harness.dart';

/// Five dashboard directions for the staff app, drawn with the real theme
/// tokens, the real Arabic font and the real order data. These are
/// prototypes for the owner to choose from — nothing here ships until one
/// direction is picked.
///
/// Shared rules: RTL, Arabic-Indic digits, walnut header, warm neutral page,
/// and every function the current screens have stays on the screen.

class DirectionData {
  DirectionData()
      : orders = sampleOrders(),
        dash = sampleDashboard();

  final List<dynamic> orders;
  final Map<String, dynamic> dash;
}

String _money(num? v) => formatEgpAr(v);

// ---------------------------------------------------------------------------
// Small shared pieces
// ---------------------------------------------------------------------------

class _Initials extends StatelessWidget {
  const _Initials(this.name, {this.size = 36, this.tone = 0});
  final String name;
  final double size;
  final int tone;

  static const _tones = [
    Color(0xFFEDE3D8),
    Color(0xFFE7EDE6),
    Color(0xFFF2E9DC),
    Color(0xFFEAE4EE),
  ];

  @override
  Widget build(BuildContext context) {
    final letter = name.trim().isEmpty ? '؟' : name.trim().characters.first;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: _tones[tone % _tones.length],
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Text(
        letter,
        style: TextStyle(
          fontFamily: StaffText.family,
          fontWeight: FontWeight.w700,
          fontSize: size * 0.42,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot(this.color);
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, {this.bg, this.fg, this.icon});
  final String text;
  final Color? bg;
  final Color? fg;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg ?? AppColors.staffQuiet,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[
          Icon(icon, size: 12, color: fg ?? AppColors.muted),
          const SizedBox(width: 4),
        ],
        Text(
          text,
          style: TextStyle(
            fontFamily: StaffText.family,
            fontSize: 11.5,
            height: 1.2,
            fontWeight: FontWeight.w600,
            color: fg ?? AppColors.body,
          ),
        ),
      ]),
    );
  }
}

Color _statusColor(String s) => switch (s) {
      'in_production' => AppColors.accent,
      'quoted' => AppColors.warning,
      'awaiting_customer' => AppColors.warning,
      'contracted' => AppColors.success,
      'delivered' || 'closed' => AppColors.success,
      'cancelled' || 'rejected' => AppColors.error,
      _ => AppColors.staffLabel,
    };

// ---------------------------------------------------------------------------
// Direction 1 — كونسول كثيف (dense operations console)
// ---------------------------------------------------------------------------

class DirectionDense extends StatelessWidget {
  const DirectionDense({super.key});

  @override
  Widget build(BuildContext context) {
    final orders = sampleOrders();
    return ColoredBox(
      color: AppColors.page,
      child: Row(children: [
        // rail
        Container(
          width: 76,
          color: AppColors.primary,
          child: Column(children: [
            const SizedBox(height: 14),
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(11),
              ),
              alignment: Alignment.center,
              child: const Text('ع',
                  style: TextStyle(
                      fontFamily: StaffText.family,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
            ),
            const SizedBox(height: 18),
            for (final i in [Icons.today_outlined, Icons.assignment_outlined, Icons.payments_outlined, Icons.event_note_outlined, Icons.more_horiz])
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Container(
                  width: 56,
                  height: 44,
                  decoration: BoxDecoration(
                    color: i == Icons.today_outlined
                        ? Colors.white.withValues(alpha: 0.14)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(i, size: 20, color: Colors.white.withValues(alpha: 0.92)),
                ),
              ),
            const Spacer(),
            const Padding(
              padding: EdgeInsets.only(bottom: 14),
              child: _Initials('أحمد ياسر', size: 34),
            ),
          ]),
        ),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // command bar
            Container(
              height: 52,
              color: AppColors.staffCard,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: [
                Text('لوحة المدير',
                    style: TextStyle(
                        fontFamily: StaffText.family,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.heading)),
                const SizedBox(width: 10),
                const _Tag('الأحد ٢٠/١٢', bg: AppColors.staffQuiet),
                const Spacer(),
                Container(
                  width: 220,
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: AppColors.staffQuiet,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: AppColors.staffInputBorder),
                  ),
                  child: Row(children: [
                    const Icon(Icons.search, size: 16, color: AppColors.staffQuietText),
                    const SizedBox(width: 6),
                    Text('ابحث برقم الطلب أو العميل',
                        style: TextStyle(
                            fontFamily: StaffText.family,
                            fontSize: 12,
                            color: AppColors.staffQuietText)),
                  ]),
                ),
                const SizedBox(width: 10),
                Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  alignment: Alignment.center,
                  child: Text('+ طلب جديد',
                      style: TextStyle(
                          fontFamily: StaffText.family,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                ),
              ]),
            ),
            const Divider(height: 1, color: AppColors.staffHairline),
            Expanded(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      // KPI rail — one line, compact
                      Row(children: [
                        _kpi('إيراد الشهر', _money(512000), '+١٢٪', AppColors.success),
                        const SizedBox(width: 10),
                        _kpi('المحصّل', _money(296000), '٥٨٪', AppColors.success),
                        const SizedBox(width: 10),
                        _kpi('المتبقي', _money(216000), 'على ٧ طلبات', AppColors.warning),
                        const SizedBox(width: 10),
                        _kpi('متأخرة', '٣', 'محتاجة متابعة', AppColors.error),
                      ]),
                      const SizedBox(height: 14),
                      Row(children: [
                        Text('الطلبات المفتوحة',
                            style: TextStyle(
                                fontFamily: StaffText.family,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.heading)),
                        const SizedBox(width: 8),
                        const _Tag('٧'),
                        const Spacer(),
                        for (final f in ['الكل', 'محتاج إجراء', 'عروض', 'تصنيع'])
                          Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: _Tag(f,
                                bg: f == 'الكل' ? AppColors.primary : AppColors.staffQuiet,
                                fg: f == 'الكل' ? Colors.white : AppColors.body),
                          ),
                      ]),
                      const SizedBox(height: 10),
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.staffCard,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.staffBorder),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Column(children: [
                            _denseHeader(),
                            const Divider(height: 1, color: AppColors.staffGrid),
                            for (final o in orders) ...[
                              _denseRow(o),
                              const Divider(height: 1, color: AppColors.staffHairline),
                            ],
                            const Spacer(),
                          ]),
                        ),
                      ),
                    ]),
                  ),
                ),
                // side panel: needs action
                Container(
                  width: 268,
                  decoration: const BoxDecoration(
                    color: AppColors.staffCard,
                    border: Border(right: BorderSide(color: AppColors.staffBorder)),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
                      child: Row(children: [
                        Text('محتاج إجراء',
                            style: TextStyle(
                                fontFamily: StaffText.family,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.heading)),
                        const Spacer(),
                        const _Tag('٤', bg: AppColors.errorTint, fg: AppColors.error),
                      ]),
                    ),
                    for (final a in [
                      ('دفعة مستنية تأكيد', 'OM-001149', Icons.payments_outlined, AppColors.warning),
                      ('شكوى بقالها ٣ أيام', 'OM-001150', Icons.report_gmailerrorred_outlined, AppColors.error),
                      ('عقد مستني إصدار', 'OM-001152', Icons.description_outlined, AppColors.accent),
                      ('عرض سعر مستني إرسال', 'OM-001151', Icons.request_quote_outlined, AppColors.staffLabel),
                    ])
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        child: Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: AppColors.staffQuiet,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Row(children: [
                            Icon(a.$3, size: 16, color: a.$4),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(a.$1,
                                    style: TextStyle(
                                        fontFamily: StaffText.family,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.heading)),
                                Text(a.$2,
                                    style: TextStyle(
                                        fontFamily: StaffText.family,
                                        fontSize: 10.5,
                                        color: AppColors.staffQuietText)),
                              ]),
                            ),
                            const Icon(Icons.chevron_left, size: 16, color: AppColors.staffPlaceholderIcon),
                          ]),
                        ),
                      ),
                  ]),
                ),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _kpi(String label, String value, String detail, Color tone) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
        decoration: BoxDecoration(
          color: AppColors.staffCard,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.staffBorder),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontFamily: StaffText.family,
                  fontSize: 10.5,
                  color: AppColors.staffLabel)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Row(children: [
              Text(value,
                  style: TextStyle(
                      fontFamily: StaffText.family,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.heading)),
              const SizedBox(width: 5),
              Text(detail,
                  style: TextStyle(
                      fontFamily: StaffText.family,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: tone)),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _denseHeader() {
    Widget h(String t) => Text(t,
        style: TextStyle(
            fontFamily: StaffText.family,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.staffLabel));
    return Container(
      height: 34,
      color: AppColors.staffQuiet,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(children: [
        Expanded(flex: 3, child: h('الطلب')),
        Expanded(flex: 4, child: h('العميل')),
        Expanded(flex: 3, child: h('الحالة')),
        Expanded(flex: 3, child: h('الإجمالي')),
        Expanded(flex: 3, child: h('الباقي')),
        SizedBox(width: 34, child: h('')),
      ]),
    );
  }

  Widget _denseRow(dynamic o) {
    final late = o.isLate as bool;
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(children: [
        Expanded(
          flex: 3,
          child: Row(children: [
            _Initials(o.customerName as String, size: 26),
            const SizedBox(width: 8),
            Flexible(
              child: Text(o.orderNumber as String,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontFamily: StaffText.family,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.heading)),
            ),
            if (late) ...[
              const SizedBox(width: 6),
              const _Dot(AppColors.error),
            ],
          ]),
        ),
        Expanded(
            flex: 4,
            child: Text(o.customerName as String,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontFamily: StaffText.family,
                    fontSize: 12.5,
                    color: AppColors.body))),
        Expanded(
          flex: 3,
          child: Row(children: [
            _Dot(_statusColor(o.status as String)),
            const SizedBox(width: 6),
            Text(statusLabelAr(o.status as String),
                style: TextStyle(
                    fontFamily: StaffText.family,
                    fontSize: 12,
                    color: AppColors.body)),
          ]),
        ),
        Expanded(
            flex: 3,
            child: Text(_money(o.total as num),
                style: TextStyle(
                    fontFamily: StaffText.family,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.heading))),
        Expanded(
            flex: 3,
            child: Text(_money(o.remaining as num),
                style: TextStyle(
                    fontFamily: StaffText.family,
                    fontSize: 12.5,
                    color: (o.remaining as num) > 0 ? AppColors.warning : AppColors.success))),
        SizedBox(
          width: 34,
          child: Icon(Icons.chevron_left, size: 18, color: AppColors.staffPlaceholderIcon),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
// Direction 2 — بطاقات هادئة (calm cards)
// ---------------------------------------------------------------------------

class DirectionCards extends StatelessWidget {
  const DirectionCards({super.key});

  @override
  Widget build(BuildContext context) {
    final orders = sampleOrders();
    return ColoredBox(
      color: AppColors.page,
      child: Column(children: [
        Container(
          height: 56,
          color: AppColors.primary,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(children: [
            Text('عمران · لوحة المدير',
                style: TextStyle(
                    fontFamily: StaffText.family,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Colors.white)),
            const Spacer(),
            const _Initials('أحمد ياسر', size: 32),
          ]),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                flex: 5,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('النهاردة',
                      style: TextStyle(
                          fontFamily: StaffText.family,
                          fontSize: 13,
                          color: AppColors.staffLabel)),
                  const SizedBox(height: 2),
                  Text('٧ طلبات مفتوحة · ٣ محتاجة منك حاجة',
                      style: TextStyle(
                          fontFamily: StaffText.family,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppColors.heading)),
                  const SizedBox(height: 16),
                  for (final o in orders.take(3)) _calmCard(o),
                ]),
              ),
              const SizedBox(width: 18),
              SizedBox(
                width: 300,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('محصّل الشهر',
                          style: TextStyle(
                              fontFamily: StaffText.family,
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.75))),
                      const SizedBox(height: 4),
                      Text(_money(296000),
                          style: TextStyle(
                              fontFamily: StaffText.family,
                              fontSize: 30,
                              fontWeight: FontWeight.w700,
                              color: Colors.white)),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: 0.58,
                          minHeight: 8,
                          backgroundColor: Colors.white.withValues(alpha: 0.2),
                          valueColor: const AlwaysStoppedAnimation(Color(0xFFC9A27A)),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text('من إيراد ٥١٢٬٠٠٠ ج.م',
                          style: TextStyle(
                              fontFamily: StaffText.family,
                              fontSize: 11,
                              color: Colors.white.withValues(alpha: 0.8))),
                    ]),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.staffCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.staffBorder),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('محتاج قرارك',
                          style: TextStyle(
                              fontFamily: StaffText.family,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.heading)),
                      const SizedBox(height: 10),
                      for (final a in [
                        ('تسليم بباقي ٥٠٬٤٠٠ ج.م', 'OM-001149'),
                        ('استرداد ٥٬٠٠٠ ج.م', 'OM-001149'),
                        ('شكوى مفتوحة', 'OM-001150'),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(children: [
                            const _Dot(AppColors.warning),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(a.$1,
                                  style: TextStyle(
                                      fontFamily: StaffText.family,
                                      fontSize: 12.5,
                                      color: AppColors.body)),
                            ),
                            Text(a.$2,
                                style: TextStyle(
                                    fontFamily: StaffText.family,
                                    fontSize: 11,
                                    color: AppColors.staffQuietText)),
                          ]),
                        ),
                    ]),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _calmCard(dynamic o) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.staffCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.staffBorder),
        boxShadow: const [BoxShadow(color: Color(0x0A2A1D14), blurRadius: 10, offset: Offset(0, 3))],
      ),
      child: Row(children: [
        _Initials(o.customerName as String, size: 44),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(o.customerName as String,
                  style: TextStyle(
                      fontFamily: StaffText.family,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.heading)),
              const SizedBox(width: 8),
              _Tag(statusLabelAr(o.status as String),
                  bg: _statusColor(o.status as String).withValues(alpha: 0.12),
                  fg: _statusColor(o.status as String)),
              if (o.isLate as bool) ...[
                const SizedBox(width: 6),
                const _Tag('متأخر ٣ أيام', bg: AppColors.errorTint, fg: AppColors.error),
              ],
            ]),
            const SizedBox(height: 4),
            Text('${o.orderNumber} · ${o.categoryName} · ${o.lastMessage}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontFamily: StaffText.family,
                    fontSize: 12,
                    color: AppColors.staffLabel)),
            const SizedBox(height: 8),
            Row(children: [
              Text(_money(o.total as num),
                  style: TextStyle(
                      fontFamily: StaffText.family,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.heading)),
              const SizedBox(width: 10),
              Text('مدفوع ${_money(o.paid as num)}',
                  style: TextStyle(
                      fontFamily: StaffText.family,
                      fontSize: 12,
                      color: AppColors.success)),
              const SizedBox(width: 10),
              Text('باقي ${_money(o.remaining as num)}',
                  style: TextStyle(
                      fontFamily: StaffText.family,
                      fontSize: 12,
                      color: AppColors.warning)),
            ]),
          ]),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text('افتح',
              style: TextStyle(
                  fontFamily: StaffText.family,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white)),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
// Direction 3 — كانبان (board by stage)
// ---------------------------------------------------------------------------

class DirectionBoard extends StatelessWidget {
  const DirectionBoard({super.key});

  @override
  Widget build(BuildContext context) {
    final orders = sampleOrders();
    final columns = <String, List<dynamic>>{};
    for (final o in orders) {
      columns.putIfAbsent(o.status as String, () => []).add(o);
    }
    final order = ['awaiting_customer', 'quoted', 'contracted', 'in_production'];
    return ColoredBox(
      color: AppColors.page,
      child: Column(children: [
        Container(
          height: 52,
          color: AppColors.staffCard,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            Text('مسار الطلبات',
                style: TextStyle(
                    fontFamily: StaffText.family,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.heading)),
            const SizedBox(width: 12),
            const _Tag('٧ مفتوح', bg: AppColors.staffQuiet),
            const _Tag('٣ متأخر', bg: AppColors.errorTint, fg: AppColors.error),
            const Spacer(),
            Text('إيراد الشهر ${_money(512000)}',
                style: TextStyle(
                    fontFamily: StaffText.family,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.body)),
          ]),
        ),
        const Divider(height: 1, color: AppColors.staffHairline),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final key in order)
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(
                        color: AppColors.staffQuiet.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
                          child: Row(children: [
                            _Dot(_statusColor(key)),
                            const SizedBox(width: 6),
                            Text(statusLabelAr(key),
                                style: TextStyle(
                                    fontFamily: StaffText.family,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.heading)),
                            const Spacer(),
                            _Tag('${(columns[key] ?? []).length}'),
                          ]),
                        ),
                        for (final o in (columns[key] ?? []))
                          Container(
                            margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.staffCard,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.staffBorder),
                            ),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(children: [
                                _Initials(o.customerName as String, size: 24),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(o.customerName as String,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          fontFamily: StaffText.family,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.heading)),
                                ),
                                if (o.isLate as bool)
                                  const Icon(Icons.schedule, size: 14, color: AppColors.error),
                              ]),
                              const SizedBox(height: 6),
                              Text(o.orderNumber as String,
                                  style: TextStyle(
                                      fontFamily: StaffText.family,
                                      fontSize: 11,
                                      color: AppColors.staffQuietText)),
                              const SizedBox(height: 6),
                              Row(children: [
                                Text(_money(o.total as num),
                                    style: TextStyle(
                                        fontFamily: StaffText.family,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.heading)),
                                const Spacer(),
                                Text('باقي ${_money(o.remaining as num)}',
                                    style: TextStyle(
                                        fontFamily: StaffText.family,
                                        fontSize: 10.5,
                                        color: AppColors.warning)),
                              ]),
                            ]),
                          ),
                        Container(
                          margin: const EdgeInsets.fromLTRB(8, 0, 8, 10),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(color: AppColors.staffBorder),
                          ),
                          alignment: Alignment.center,
                          child: Text('+ ضيف',
                              style: TextStyle(
                                  fontFamily: StaffText.family,
                                  fontSize: 11.5,
                                  color: AppColors.staffLabel)),
                        ),
                      ]),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
// Direction 4 — محادثة أولًا (inbox first)
// ---------------------------------------------------------------------------

class DirectionInbox extends StatelessWidget {
  const DirectionInbox({super.key});

  @override
  Widget build(BuildContext context) {
    final orders = sampleOrders();
    return ColoredBox(
      color: AppColors.page,
      child: Row(children: [
        // conversation list
        SizedBox(
          width: 330,
          child: Container(
            color: AppColors.staffCard,
            child: Column(children: [
              Container(
                height: 52,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                alignment: Alignment.centerRight,
                child: Text('المحادثات · ٤ غير مقروءة',
                    style: TextStyle(
                        fontFamily: StaffText.family,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.heading)),
              ),
              const Divider(height: 1, color: AppColors.staffHairline),
              for (var i = 0; i < orders.length; i++)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  color: i == 0 ? AppColors.staffQuiet : Colors.transparent,
                  child: Row(children: [
                    _Initials(orders[i].customerName as String, size: 34, tone: i),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(
                            child: Text(orders[i].customerName as String,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontFamily: StaffText.family,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.heading)),
                          ),
                          Text('١٨:٣٠',
                              style: TextStyle(
                                  fontFamily: StaffText.family,
                                  fontSize: 10.5,
                                  color: AppColors.staffQuietText)),
                        ]),
                        const SizedBox(height: 2),
                        Text(orders[i].lastMessage as String,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontFamily: StaffText.family,
                                fontSize: 11.5,
                                color: AppColors.staffLabel)),
                        const SizedBox(height: 4),
                        Row(children: [
                          _Tag(statusLabelAr(orders[i].status as String),
                              bg: _statusColor(orders[i].status as String).withValues(alpha: 0.12),
                              fg: _statusColor(orders[i].status as String)),
                          const SizedBox(width: 6),
                          Text(orders[i].orderNumber as String,
                              style: TextStyle(
                                  fontFamily: StaffText.family,
                                  fontSize: 10,
                                  color: AppColors.staffQuietText)),
                        ]),
                      ]),
                    ),
                  ]),
                ),
            ]),
          ),
        ),
        // thread
        Expanded(
          child: Column(children: [
            Container(
              height: 52,
              color: AppColors.staffCard,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(children: [
                _Initials('منى عبد الرحمن', size: 30),
                const SizedBox(width: 8),
                Text('منى عبد الرحمن · OM-001149',
                    style: TextStyle(
                        fontFamily: StaffText.family,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.heading)),
                const Spacer(),
                const _Tag('معروض', bg: AppColors.warningTint, fg: AppColors.warning),
              ]),
            ),
            const Divider(height: 1, color: AppColors.staffHairline),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  _bubble('مساء الخير، عرض السعر وصلني. ممكن أعرف مدة التنفيذ؟', false),
                  _bubble('أهلاً منى. التنفيذ ٤ أسابيع من تاريخ التعاقد، والعرض ساري ١٤ يوم.', true),
                  _bubble('تمام. وفيها ضمان؟', false),
                  const Spacer(),
                  Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: AppColors.staffQuiet,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.staffInputBorder),
                    ),
                    child: Row(children: [
                      const Icon(Icons.attach_file, size: 18, color: AppColors.staffPlaceholderIcon),
                      const SizedBox(width: 8),
                      Text('اكتب رد…',
                          style: TextStyle(
                              fontFamily: StaffText.family,
                              fontSize: 12.5,
                              color: AppColors.staffQuietText)),
                      const Spacer(),
                      const Icon(Icons.send, size: 18, color: AppColors.accent),
                    ]),
                  ),
                ]),
              ),
            ),
          ]),
        ),
        // order context
        SizedBox(
          width: 290,
          child: Container(
            color: AppColors.staffCard,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
                child: Text('الطلب',
                    style: TextStyle(
                        fontFamily: StaffText.family,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.heading)),
              ),
              for (final kv in [
                ('الإجمالي', _money(84000)),
                ('المدفوع', _money(33600)),
                ('الباقي', _money(50400)),
                ('المرحلة', 'عرض سعر'),
                ('آخر رد', 'من ٤ ساعات'),
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  child: Row(children: [
                    Text(kv.$1,
                        style: TextStyle(
                            fontFamily: StaffText.family,
                            fontSize: 12,
                            color: AppColors.staffLabel)),
                    const Spacer(),
                    Text(kv.$2,
                        style: TextStyle(
                            fontFamily: StaffText.family,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.heading)),
                  ]),
                ),
              const SizedBox(height: 8),
              const Divider(height: 1, color: AppColors.staffHairline),
              const SizedBox(height: 8),
              for (final a in [
                'افتح الطلب',
                'ابعت عرض السعر',
                'صور ومقاسات',
                'العقد',
                'الدفعات',
              ])
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 3, 12, 3),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                    decoration: BoxDecoration(
                      color: AppColors.staffQuiet,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Row(children: [
                      Expanded(
                        child: Text(a,
                            style: TextStyle(
                                fontFamily: StaffText.family,
                                fontSize: 12.5,
                                color: AppColors.body)),
                      ),
                      const Icon(Icons.chevron_left, size: 16, color: AppColors.staffPlaceholderIcon),
                    ]),
                  ),
                ),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _bubble(String text, bool mine) {
    return Align(
      alignment: mine ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        constraints: const BoxConstraints(maxWidth: 420),
        decoration: BoxDecoration(
          color: mine ? AppColors.primary : AppColors.staffCard,
          borderRadius: BorderRadius.circular(12),
          border: mine ? null : Border.all(color: AppColors.staffBorder),
        ),
        child: Text(text,
            style: TextStyle(
                fontFamily: StaffText.family,
                fontSize: 12.5,
                height: 1.5,
                color: mine ? Colors.white : AppColors.body)),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Direction 5 — لوحة أرقام (numbers first)
// ---------------------------------------------------------------------------

class DirectionNumbers extends StatelessWidget {
  const DirectionNumbers({super.key});

  @override
  Widget build(BuildContext context) {
    final orders = sampleOrders();
    return ColoredBox(
      color: AppColors.page,
      child: Column(children: [
        Container(
          height: 56,
          color: AppColors.primary,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(children: [
            Text('عمران · المدير',
                style: TextStyle(
                    fontFamily: StaffText.family,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white)),
            const Spacer(),
            Text('الأحد ٢٠ ديسمبر',
                style: TextStyle(
                    fontFamily: StaffText.family,
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.8))),
          ]),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SizedBox(
                height: 184,
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                // hero
                Expanded(
                  flex: 4,
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primary, AppColors.accent],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(children: [
                      SizedBox(
                        width: 118,
                        height: 118,
                        child: Stack(alignment: Alignment.center, children: [
                          SizedBox(
                            width: 118,
                            height: 118,
                            child: CircularProgressIndicator(
                              value: 0.58,
                              strokeWidth: 11,
                              backgroundColor: Colors.white.withValues(alpha: 0.18),
                              valueColor: const AlwaysStoppedAnimation(Color(0xFFE7C79C)),
                            ),
                          ),
                          Column(mainAxisSize: MainAxisSize.min, children: [
                            Text('٥٨٪',
                                style: TextStyle(
                                    fontFamily: StaffText.family,
                                    fontSize: 26,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white)),
                            Text('تحصيل',
                                style: TextStyle(
                                    fontFamily: StaffText.family,
                                    fontSize: 11,
                                    color: Colors.white.withValues(alpha: 0.8))),
                          ]),
                        ]),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('محصّل الشهر',
                                style: TextStyle(
                                    fontFamily: StaffText.family,
                                    fontSize: 12.5,
                                    color: Colors.white.withValues(alpha: 0.8))),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(_money(296000),
                                  style: TextStyle(
                                      fontFamily: StaffText.family,
                                      fontSize: 34,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white)),
                            ),
                            const SizedBox(height: 6),
                            Text('من إيراد ${_money(512000)} · متبقي ${_money(216000)}',
                                style: TextStyle(
                                    fontFamily: StaffText.family,
                                    fontSize: 12,
                                    color: Colors.white.withValues(alpha: 0.85))),
                          ],
                        ),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: Column(children: [
                    Expanded(child: _mini('طلبات مفتوحة', '٧', 'منها ٣ متأخرة', AppColors.warning)),
                    const SizedBox(height: 12),
                    Expanded(child: _mini('عروض مستنية', '٢', 'بمتوسط ٨٤ ألف', AppColors.accent)),
                  ]),
                ),
              ]),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.warningTint,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFEBD9B8)),
                ),
                child: Row(children: [
                  const Icon(Icons.priority_high, size: 18, color: AppColors.warning),
                  const SizedBox(width: 8),
                  Text('٣ طلبات محتاجة إجراء منك النهاردة',
                      style: TextStyle(
                          fontFamily: StaffText.family,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.warning)),
                  const Spacer(),
                  Text('افتح القائمة',
                      style: TextStyle(
                          fontFamily: StaffText.family,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.warning)),
                ]),
              ),
              const SizedBox(height: 14),
              Row(children: [
                Text('أحدث الطلبات',
                    style: TextStyle(
                        fontFamily: StaffText.family,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.heading)),
                const Spacer(),
                Text('كل الطلبات',
                    style: TextStyle(
                        fontFamily: StaffText.family,
                        fontSize: 12,
                        color: AppColors.accent)),
              ]),
              const SizedBox(height: 8),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.staffCard,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.staffBorder),
                  ),
                  child: Column(children: [
                    for (var i = 0; i < orders.length; i++) ...[
                      if (i > 0) const Divider(height: 1, color: AppColors.staffHairline),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                        child: Row(children: [
                          _Initials(orders[i].customerName as String, size: 30, tone: i),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 3,
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(orders[i].customerName as String,
                                  style: TextStyle(
                                      fontFamily: StaffText.family,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.heading)),
                              Text('${orders[i].orderNumber} · ${orders[i].categoryName}',
                                  style: TextStyle(
                                      fontFamily: StaffText.family,
                                      fontSize: 11,
                                      color: AppColors.staffQuietText)),
                            ]),
                          ),
                          _Tag(statusLabelAr(orders[i].status as String),
                              bg: _statusColor(orders[i].status as String).withValues(alpha: 0.12),
                              fg: _statusColor(orders[i].status as String)),
                          const SizedBox(width: 14),
                          SizedBox(
                            width: 92,
                            child: Text(_money(orders[i].total as num),
                                textAlign: TextAlign.left,
                                style: TextStyle(
                                    fontFamily: StaffText.family,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.heading)),
                          ),
                          SizedBox(
                            width: 92,
                            child: Text('باقي ${_money(orders[i].remaining as num)}',
                                textAlign: TextAlign.left,
                                style: TextStyle(
                                    fontFamily: StaffText.family,
                                    fontSize: 11.5,
                                    color: AppColors.warning)),
                          ),
                        ]),
                      ),
                    ],
                    const Spacer(),
                  ]),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _mini(String label, String value, String detail, Color tone) {
    return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.staffCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.staffBorder),
        ),
        child: Center(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontFamily: StaffText.family,
                  fontSize: 11.5,
                  color: AppColors.staffLabel)),
          const SizedBox(height: 2),
          Text(value,
              style: TextStyle(
                  fontFamily: StaffText.family,
                  fontSize: 20,
                  height: 1.1,
                  fontWeight: FontWeight.w700,
                  color: AppColors.heading)),
          Text(detail,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontFamily: StaffText.family,
                  fontSize: 11,
                  color: tone)),
        ]),
        ),
    );
  }
}
