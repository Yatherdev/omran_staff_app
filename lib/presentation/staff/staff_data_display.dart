import 'package:flutter/material.dart';

import '../../core/theme/theme.dart';
import 'staff_metrics.dart';
import 'staff_scaffold.dart';

// ---------------------------------------------------------------------------
// KPI strip (component 5)
// ---------------------------------------------------------------------------

enum StaffKpiTone { up, down, neutral }

class StaffKpi {
  const StaffKpi({
    required this.label,
    required this.value,
    this.detail,
    this.detailTone = StaffKpiTone.neutral,
  });

  final String label;
  final String value;
  final String? detail;
  final StaffKpiTone detailTone;
}

/// 2 or 4 equal cells, 1px #E0D8CF gutters and border, radius 10.
class StaffKpiStrip extends StatelessWidget {
  const StaffKpiStrip({super.key, required this.items});

  final List<StaffKpi> items;

  @override
  Widget build(BuildContext context) {
    final decoration = BoxDecoration(
      color: AppColors.staffCard,
      border: Border.all(color: AppColors.staffGrid),
      borderRadius: BorderRadius.circular(StaffMetrics.radiusCard),
    );
    // موبايل ضيق: أربع خانات في سطر = كل لبلة ورقم بيتقصّوا. خانتين في سطر،
    // بنفس الترتيب ونفس الشكل — مفيش معلومة تختفي ومفيش قص.
    if (StaffBreakpoints.of(context) == StaffBreakpoint.compact &&
        items.length > 2) {
      final rows = <Widget>[];
      for (var i = 0; i < items.length; i += 2) {
        final pair = items.sublist(i, i + 2 > items.length ? items.length : i + 2);
        rows.add(Row(
          children: [
            for (var j = 0; j < 2; j++) ...[
              if (j > 0) Container(width: 1, color: AppColors.staffGrid),
              Expanded(
                child: j < pair.length
                    ? _KpiCell(item: pair[j])
                    : const SizedBox.shrink(),
              ),
            ],
          ],
        ));
        if (i + 2 < items.length) {
          rows.add(Container(height: 1, color: AppColors.staffGrid));
        }
      }
      return Container(
        decoration: decoration,
        clipBehavior: Clip.antiAlias,
        child: Column(mainAxisSize: MainAxisSize.min, children: rows),
      );
    }
    return Container(
      decoration: decoration,
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              Container(width: 1, color: AppColors.staffGrid),
            Expanded(child: _KpiCell(item: items[i])),
          ],
        ],
      ),
    );
  }
}

class _KpiCell extends StatelessWidget {
  const _KpiCell({required this.item});

  final StaffKpi item;

  @override
  Widget build(BuildContext context) {
    final detailColor = switch (item.detailTone) {
      StaffKpiTone.up => AppColors.staffOkText,
      StaffKpiTone.down => AppColors.staffBadText,
      StaffKpiTone.neutral => AppColors.staffQuietText,
    };
    return Container(
      color: AppColors.staffCard,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.label,
            style: StaffText.of(context).kpiLabel,
          ),
          const SizedBox(height: 3),
          // رقم الفلوس في المؤشر بيتصغّر بدل ما يتقطع.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(item.value, style: StaffText.of(context).kpiValue),
          ),
          if (item.detail != null) ...[
            const SizedBox(height: 3),
            Text(
              item.detail!,
              style: StaffText.of(context).kpiDetail.copyWith(color: detailColor),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Table (components 6-7)
// ---------------------------------------------------------------------------

class StaffTableColumn {
  const StaffTableColumn({required this.header, this.flex = 1});

  final String header;
  final int flex;
}

/// Bordered table: header fill #F7F4F0, 11.5 label text; rows 13 body,
/// min-height 46, hairline separators, optional selected row.
class StaffTable extends StatefulWidget {
  const StaffTable({
    super.key,
    required this.columns,
    required this.rows,
    this.selectedIndex,
    this.onRowTap,
    this.batch = 50,
    this.cardsOnCompact = false,
  });

  final List<StaffTableColumn> columns;

  /// Each row is a list of cell widgets, one per column.
  final List<List<Widget>> rows;
  final int? selectedIndex;
  final void Function(int index)? onRowTap;

  /// عدد الصفوف اللي بتترسم قبل ما يتحمّل اللي بعده.
  final int batch;

  /// على الموبايل الضيق: بدل ما الأعمدة تتسحب بالعرض (فعمود كامل يغيب)،
  /// كل صف بيبقى كارت بنفس المعلومات ونفس الترتيب.
  final bool cardsOnCompact;

  @override
  State<StaffTable> createState() => _StaffTableState();
}

class _StaffTableState extends State<StaffTable> {
  late int _shown = widget.batch;

  @override
  Widget build(BuildContext context) {
    final columns = widget.columns;
    final rows = widget.rows;
    final selectedIndex = widget.selectedIndex;
    final onRowTap = widget.onRowTap;
    final drawn = _shown < rows.length ? _shown : rows.length;
    final table = Container(
      decoration: BoxDecoration(
        color: AppColors.staffCard,
        border: Border.all(color: AppColors.staffBorder),
        borderRadius: BorderRadius.circular(StaffMetrics.radiusTable),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: const BoxDecoration(
              color: AppColors.staffQuiet,
              border: Border(
                bottom: BorderSide(color: AppColors.staffBorder),
              ),
            ),
            child: Row(
              children: [
                for (var i = 0; i < columns.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    flex: columns[i].flex,
                    child: Text(
                      columns[i].header,
                      style: StaffText.of(context).tableHeader,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
          ),
          for (var r = 0; r < drawn; r++)
            _TableRow(
              cells: rows[r],
              columns: columns,
              isLast: r == drawn - 1,
              selected: r == selectedIndex,
              onTap: onRowTap == null ? null : () => onRowTap(r),
            ),
          if (drawn < rows.length)
            _TableMoreSentinel(
              onVisible: () {
                if (!mounted) return;
                setState(() => _shown += widget.batch);
              },
            ),
        ],
      ),
    );

    if (widget.cardsOnCompact &&
        StaffBreakpoints.of(context) == StaffBreakpoint.compact) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var r = 0; r < drawn; r++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _CompactRowCard(
                columns: columns,
                cells: rows[r],
                selected: r == selectedIndex,
                onTap: onRowTap == null ? null : () => onRowTap(r),
              ),
            ),
        ],
      );
    }

    // على الموبايل الضيق الأعمدة بتتقطع («٤٨٬... ج.م»). بدل ما نخفي أرقام،
    // الجدول بياخد أقل عرض تتقرا فيه أعمده واللي مش داخل بيتسحب بالعرض.
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= _tableMinWidth) return table;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(width: _tableMinWidth, child: table),
        );
      },
    );
  }
}

/// أقل عرض الجدول بيتقرا فيه من غير قطع — تحته بيتسحب بالعرض.
const double _tableMinWidth = 430;

/// صف جدول على الموبايل: كارت فيه نفس الأعمدة بنفس الترتيب، اللبلة جنب القيمة.
/// مفيش عمود بيغيب ومفيش قيمة بتتقص.
class _CompactRowCard extends StatelessWidget {
  const _CompactRowCard({
    required this.columns,
    required this.cells,
    required this.selected,
    required this.onTap,
  });

  final List<StaffTableColumn> columns;
  final List<Widget> cells;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    final body = Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: selected ? AppColors.staffSelectedFill : AppColors.staffCard,
        border: Border.all(color: AppColors.staffBorder),
        borderRadius: BorderRadius.circular(StaffMetrics.radiusTable),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < columns.length && i < cells.length; i++)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 82,
                    child: Text(columns[i].header, style: t.tableHeader),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: cells[i]),
                ],
              ),
            ),
        ],
      ),
    );
    if (onTap == null) return body;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(StaffMetrics.radiusTable),
        child: body,
      ),
    );
  }
}

class _TableRow extends StatelessWidget {
  const _TableRow({
    required this.cells,
    required this.columns,
    required this.isLast,
    required this.selected,
    required this.onTap,
  });

  final List<Widget> cells;
  final List<StaffTableColumn> columns;
  final bool isLast;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.staffSelectedFill : AppColors.staffCard,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 46),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
          decoration: BoxDecoration(
            border: BorderDirectional(
              bottom: isLast
                  ? BorderSide.none
                  : const BorderSide(color: AppColors.staffHairline),
              start: selected
                  ? const BorderSide(color: AppColors.primary, width: 3)
                  : BorderSide.none,
            ),
          ),
          child: Row(
            children: [
              for (var i = 0; i < columns.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  flex: columns[i].flex,
                  child: i < cells.length ? cells[i] : const SizedBox(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Cell helpers (component 7)
// ---------------------------------------------------------------------------

/// Code cell: 13/700, LTR, right-aligned in its cell (WD-1038, Q-318…).
Widget staffCellCode(BuildContext context, String code, {bool wrap = false}) =>
    StaffLtrText(code,
        style: StaffText.of(context).tableCode, maxLines: wrap ? null : 1);

/// Name cell: 13.5 one line ellipsis, optional 11 quiet secondary line.
Widget staffCellName(BuildContext context, String name,
        {String? secondary, bool wrap = false}) =>
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          name,
          style: StaffText.of(context).tableName,
          maxLines: wrap ? null : 1,
          overflow: wrap ? null : TextOverflow.ellipsis,
        ),
        if (secondary != null)
          Text(
            secondary,
            style: StaffText.of(context).tableSecondary,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
      ],
    );

/// Amount cell: 13.5/700, LTR, left-aligned.
/// خانة الفلوس في الجداول: الرقم بيتصغّر لو الخانة ضاقت، وعمره ما بيتقطع
/// بنقط — نفس حجم الخط، ومفيش قص.
Widget staffCellAmount(BuildContext context, String amount,
        {bool wrap = false}) =>
    FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: StaffLtrText(amount,
          style: StaffText.of(context).tableAmount,
          align: TextAlign.left,
          maxLines: wrap ? null : 1),
    );

/// Plain body cell.
Widget staffCellText(BuildContext context, String text,
        {int maxLines = 1, bool wrap = false}) =>
    Text(
      text,
      style: StaffText.of(context).tableBody,
      maxLines: wrap ? null : maxLines,
      overflow: wrap ? null : (maxLines == 1 ? TextOverflow.ellipsis : null),
    );

// ---------------------------------------------------------------------------
// Card + key/value rows (component 8)
// ---------------------------------------------------------------------------

/// White card, 1px #DDD5CA border, radius 10, padding 16. Optional 15/700
/// title with 8 gap below.
class StaffCard extends StatelessWidget {
  const StaffCard({
    super.key,
    required this.child,
    this.title,
    this.padding = const EdgeInsets.all(16),
    this.dense = false,
  });

  final Widget child;
  final String? title;
  final EdgeInsetsGeometry padding;

  /// حشو ثابت على كل المقاسات. الشاشات اللي بتخلط كروت من نوعين (زي شاشة
  /// التسعير) بتستعمله عشان كل الكروت يبقى حشوها واحد.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    // الشكل زي الأول بالحرف: Container بنفس اللون والحواف والحدود.
    // جواه Material شفاف (MaterialType.transparency) عشان الـListTile/InkWell
    // تلاقي Material فوقها — من غيرها Flutter بيعمل assertion في الديبج
    // («ListTile background color or ink splashes may be invisible») والشاشة
    // بتبقى حمرا. الشفاف مش بيرسم حاجة، فالشكل مااتغيرش.
    // على التابلت الكارت بيتنفّس: نفس الحاجة، مساحة أكبر.
    final wide = Sizes.of(context).isWide;
    return Container(
      padding: dense ? padding : (wide ? const EdgeInsets.all(24) : padding),
      decoration: BoxDecoration(
        color: AppColors.staffCard,
        border: Border.all(color: AppColors.staffBorder),
        borderRadius: BorderRadius.circular(StaffMetrics.radiusCard),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: title == null
            ? child
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title!, style: StaffText.of(context).cardTitle),
                  const SizedBox(height: 8),
                  child,
                ],
              ),
      ),
    );
  }
}

/// Key/value row inside a card: 13 text, 11 vertical padding, hairline
/// bottom except on the last row; label at start, value at end.
class StaffKeyValue extends StatelessWidget {
  const StaffKeyValue({
    super.key,
    required this.label,
    required this.value,
    this.isLast = false,
    this.bold = false,
    this.badge,
  });

  final String label;
  final String value;
  final bool isLast;
  final bool bold;

  /// Optional small tag rendered under the value (e.g. source badge).
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(
        border: Border(
          bottom: isLast
              ? BorderSide.none
              : const BorderSide(color: AppColors.staffHairline),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(
            child: Text(
              label,
              style: StaffText.of(context).cardKey,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 14),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  value,
                  style:
                      bold ? StaffText.of(context).cardValueBold : StaffText.of(context).cardValue,
                  textAlign: TextAlign.end,
                ),
                if (badge != null) ...[
                  const SizedBox(height: 3),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDE6DA),
                      borderRadius: BorderRadius.circular(10),
                      border:
                          Border.all(color: const Color(0xFFD8CDBB)),
                    ),
                    child: Text(badge!, style: StaffText.of(context).sheetKey),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Convenience: a card pre-filled with key/value rows.
class StaffKeyValueCard extends StatelessWidget {
  const StaffKeyValueCard({
    super.key,
    required this.rows,
    this.title,
    this.footer,
    this.dense = false,
  });

  final List<StaffKeyValue> rows;

  /// حشو ثابت على كل المقاسات — زي StaffCard.dense.
  final bool dense;
  final String? title;

  /// Optional widget rendered under the rows (e.g. chip groups).
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return StaffCard(
      title: title,
      dense: dense,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ...rows,
          if (footer != null) ...[
            const SizedBox(height: 8),
            footer!,
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Note line (component 9): amber strip, green confirmation variant.
// ---------------------------------------------------------------------------

enum StaffNoteKind { amber, green }

class StaffNote extends StatelessWidget {
  const StaffNote({super.key, required this.text, this.kind = StaffNoteKind.amber});

  final String text;
  final StaffNoteKind kind;

  @override
  Widget build(BuildContext context) {
    final isGreen = kind == StaffNoteKind.green;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: isGreen ? AppColors.staffOkFill : AppColors.staffAmberFill,
        border: Border.all(
          color: isGreen ? AppColors.staffOkBorder : AppColors.staffAmberBorder,
        ),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        text,
        style: isGreen ? StaffText.of(context).noteGreen : StaffText.of(context).note,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Count row (component 13)
// ---------------------------------------------------------------------------

/// 12.5 label-colour text; numbers inside are built bold #2A1D14 by the
/// caller through [span].
class StaffCountRow extends StatelessWidget {
  const StaffCountRow({super.key, required this.span});

  final InlineSpan span;

  @override
  Widget build(BuildContext context) =>
      Text.rich(span, style: StaffText.of(context).count, maxLines: 2);
}

/// Builds a count-row span: plain runs in [StaffText.of(context).count], bold runs in
/// [StaffText.of(context).countBold]. Pass (text, bold) pairs.
InlineSpan staffCountSpan(BuildContext context, List<(String, bool)> parts) {
  final children = <TextSpan>[];
  for (final (text, bold) in parts) {
    children.add(TextSpan(
      text: text,
      style: bold ? StaffText.of(context).countBold : StaffText.of(context).count,
    ));
  }
  return TextSpan(children: children);
}

// ---------------------------------------------------------------------------
// Section header (component 14)
// ---------------------------------------------------------------------------

class StaffSectionHeader extends StatelessWidget {
  const StaffSectionHeader({
    super.key,
    required this.title,
    this.qualifier,
    this.action,
    this.onAction,
  });

  final String title;
  final String? qualifier;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Flexible(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: title, style: StaffText.of(context).sectionTitle),
                if (qualifier != null)
                  TextSpan(
                    text: ' · $qualifier',
                    style: StaffText.of(context).sectionQualifier,
                  ),
              ],
            ),
            // عنوان القسم ما بيتقصّش: لو ضاق المكان بيلف سطر تاني.
          ),
        ),
        if (action != null) ...[
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onAction,
            child: Text(action!, style: StaffText.of(context).sectionAction),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Tabs (component 15): inside a card, status filters.
// ---------------------------------------------------------------------------

class StaffTabs extends StatelessWidget {
  const StaffTabs({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelect,
  });

  final List<String> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.staffBorder)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < tabs.length; i++)
            Expanded(
              child: _StaffTab(
                label: tabs[i],
                active: i == selectedIndex,
                onTap: () => onSelect(i),
              ),
            ),
        ],
      ),
    );
  }
}

class _StaffTab extends StatelessWidget {
  const _StaffTab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 13),
        decoration: BoxDecoration(
          color: active ? AppColors.staffTabActiveFill : Colors.transparent,
          border: Border(
            bottom: BorderSide(
              color: active ? AppColors.primary : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: active ? StaffText.of(context).tabActive : StaffText.of(context).tab,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Timeline (component 17)
// ---------------------------------------------------------------------------

class StaffTimelineStep {
  const StaffTimelineStep({required this.text, this.time, this.done = true});

  final String text;
  final String? time;
  final bool done;
}

/// 1px #DDD5CA rail 16 from the start edge; 7px dot with 3px white ring,
/// walnut done / #C9BEB1 pending; step text 13, time 11.5 quiet.
class StaffTimeline extends StatelessWidget {
  const StaffTimeline({super.key, required this.steps});

  final List<StaffTimelineStep> steps;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // 1px rail centred at 16 from the start edge.
        PositionedDirectional(
          start: 15.5,
          top: 7,
          bottom: 7,
          child: Container(width: 1, color: AppColors.staffBorder),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < steps.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 32,
                      child: Center(child: _TimelineDot(done: steps[i].done)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(steps[i].text, style: StaffText.of(context).timelineText),
                          if (steps[i].time != null)
                            Text(
                              steps[i].time!,
                              style: StaffText.of(context).timelineTime,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _TimelineDot extends StatelessWidget {
  const _TimelineDot({required this.done});

  final bool done;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 13,
      height: 13,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.staffCard,
      ),
      child: Center(
        child: Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? AppColors.primary : AppColors.staffPendingDot,
          ),
        ),
      ),
    );
  }
}

/// بيتنادى لما يتمرسم — يعني المستخدم وصل لآخر الصفوف المترسمة.
class _TableMoreSentinel extends StatefulWidget {
  const _TableMoreSentinel({required this.onVisible});
  final VoidCallback onVisible;

  @override
  State<_TableMoreSentinel> createState() => _TableMoreSentinelState();
}

class _TableMoreSentinelState extends State<_TableMoreSentinel> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onVisible();
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox(height: 1);
}
