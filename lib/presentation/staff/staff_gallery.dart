import 'package:flutter/material.dart';

import '../../core/theme/theme.dart';
import 'staff_controls.dart';
import 'staff_data_display.dart';
import 'staff_feedback.dart';
import 'staff_metrics.dart';
import 'staff_overlays.dart';
import 'staff_scaffold.dart';
import 'staff_shell.dart';

/// Component gallery: renders every shared component with sample data.
/// Dev tool only — not a spec screen. Reached from the staff entry point.
class StaffGalleryScreen extends StatelessWidget {
  const StaffGalleryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StaffShell(
      destinations: const [
        StaffDestination(label: 'الطلبات', icon: Icons.receipt_long_outlined),
        StaffDestination(label: 'المتابعة', icon: Icons.follow_the_signs_outlined),
        StaffDestination(label: 'الفلوس', icon: Icons.payments_outlined),
        StaffDestination(label: 'اليوم', icon: Icons.today_outlined),
        StaffDestination(label: 'المزيد', icon: Icons.more_horiz),
      ],
      currentIndex: 0,
      onDestinationSelected: (_) {},
      child: StaffScaffold(
        appBar: const StaffAppBar(
          title: 'معرض المكونات',
          subtitle: 'Staff component gallery',
        ),
        // The gallery is a dev tool: it scrolls (spec screens do not).
        body: Builder(
          builder: (context) {
            final bp = StaffBreakpoints.of(context);
            final pad = StaffMetrics.bodyPadding(bp);
            return SingleChildScrollView(
              padding: pad,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: StaffMetrics.contentList,
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
            _Section('App bar + body', _AppBarDemo()),
            _Section('KPI strip', _KpiDemo()),
            _Section('Table', _TableDemo()),
            _Section('Card + key/value', _CardDemo()),
            _Section('Note line', _NoteDemo()),
            _Section('Filter chips', _ChipsDemo()),
            _Section('Buttons', _ButtonsDemo()),
            _Section('Filter bar', _FilterBarDemo()),
            _Section('Count row + section header', _HeaderDemo()),
            _Section('Tabs', _TabsDemo()),
            _Section('Bottom sheet', _SheetDemo()),
            _Section('Timeline', _TimelineDemo()),
            _Section('Photo slots', _PhotoDemo()),
            _Section('Status chips', _StatusChipsDemo()),
            _Section('Global states', _StatesDemo()),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.child);

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: StaffText.of(context).sectionTitle),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class _AppBarDemo extends StatelessWidget {
  const _AppBarDemo();

  @override
  Widget build(BuildContext context) {
    return StaffCard(
      child: Text(
        'الشاشة بتستخدم StaffScaffold + StaffAppBar. البار بيظهر فوق في المعرض.',
        style: StaffText.of(context).cardBody,
      ),
    );
  }
}

class _KpiDemo extends StatelessWidget {
  const _KpiDemo();

  @override
  Widget build(BuildContext context) {
    return const StaffKpiStrip(
      items: [
        StaffKpi(label: 'إيراد الشهر', value: '١٨٢٬٠٠٠', detail: 'أعلى ١٢٪', detailTone: StaffKpiTone.up),
        StaffKpi(label: 'المحصّل', value: '١٤٤٬٠٠٠', detail: '٪٧٩ من الإيراد'),
        StaffKpi(label: 'المتأخرات', value: '٤٤٬٤٠٠', detail: '٢ طلبات', detailTone: StaffKpiTone.down),
        StaffKpi(label: 'هامش الشهر', value: '٦٤٬٠٠٠', detail: '٪٣٥'),
      ],
    );
  }
}

class _TableDemo extends StatelessWidget {
  const _TableDemo();

  @override
  Widget build(BuildContext context) {
    return StaffTable(
      columns: const [
        StaffTableColumn(header: 'الطلب', flex: 2),
        StaffTableColumn(header: 'العميل'),
        StaffTableColumn(header: 'الحالة'),
        StaffTableColumn(header: 'الإجمالي'),
      ],
      rows: [
        [
          staffCellCode(context, 'WD-1042'),
          staffCellName(context, 'أمل حسن', secondary: 'مطبخ · أوميتال'),
          const StaffStatusChip(label: 'قيد المراجعة', tone: StaffChipTone.amber),
          staffCellAmount(context, '١٨٬٠٠٠'),
        ],
        [
          staffCellCode(context, 'WD-1038'),
          staffCellName(context, 'محمد سمير', secondary: 'غرفة نوم · HPL'),
          const StaffStatusChip(label: 'معتمد', tone: StaffChipTone.green),
          staffCellAmount(context, '٤٢٬٥٠٠'),
        ],
        [
          staffCellCode(context, 'WD-1031'),
          staffCellName(context, 'مي سمير', secondary: 'دواليب · MDF'),
          const StaffStatusChip(label: 'متأخر', tone: StaffChipTone.red),
          staffCellAmount(context, '١٢٬٠٠٠'),
        ],
      ],
      selectedIndex: 0,
      onRowTap: (_) {},
    );
  }
}

class _CardDemo extends StatelessWidget {
  const _CardDemo();

  @override
  Widget build(BuildContext context) {
    return StaffKeyValueCard(
      title: 'العميل',
      rows: const [
        StaffKeyValue(label: 'العميل', value: 'أمل حسن'),
        StaffKeyValue(label: 'المدينة', value: 'المعادي · القاهرة', isLast: true),
      ],
    );
  }
}

class _NoteDemo extends StatelessWidget {
  const _NoteDemo();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        StaffNote(text: 'ملاحظة كهرمانية: أي تعديل هنا بيظهر للعميل على طول.'),
        SizedBox(height: 8),
        StaffNote(
          kind: StaffNoteKind.green,
          text: 'تأكيد أخضر: الخطوة اتسجلت بنجاح.',
        ),
      ],
    );
  }
}

class _ChipsDemo extends StatefulWidget {
  const _ChipsDemo();

  @override
  State<_ChipsDemo> createState() => _ChipsDemoState();
}

class _ChipsDemoState extends State<_ChipsDemo> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    return StaffFilterChips(
      options: const ['الكل', 'جديد', 'عرض سعر', 'متفق عليه'],
      selectedIndex: _selected,
      onSelect: (i) => setState(() => _selected = i),
      trailing: const StaffChip(
        label: 'المنتهى',
        selected: false,
        onTap: _noop,
      ),
    );
  }

  static void _noop() {}
}

class _ButtonsDemo extends StatelessWidget {
  const _ButtonsDemo();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        StaffButtonRow(
          children: [
            StaffButton(label: 'أساسي', onPressed: _noop),
            StaffButton(label: 'ثانوي', kind: StaffButtonKind.secondary, onPressed: _noop),
          ],
        ),
        SizedBox(height: 10),
        StaffButtonRow(
          children: [
            StaffButton(label: 'ثالثي', kind: StaffButtonKind.tertiary, onPressed: _noop),
            StaffButton(label: 'محذوف', kind: StaffButtonKind.destructive, onPressed: _noop),
          ],
        ),
        SizedBox(height: 10),
        StaffButton(label: 'معطّل', onPressed: null),
      ],
    );
  }

  static void _noop() {}
}

class _FilterBarDemo extends StatelessWidget {
  const _FilterBarDemo();

  @override
  Widget build(BuildContext context) {
    return StaffFilterBar(
      hint: 'ابحث برقم الطلب أو اسم العميل',
      selects: const [
        StaffSelectField(label: 'الحالة', value: 'الكل'),
        StaffSelectField(label: 'المسؤول', value: 'الكل'),
      ],
    );
  }
}

class _HeaderDemo extends StatelessWidget {
  const _HeaderDemo();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const StaffSectionHeader(
          title: 'الطلبات المفتوحة',
          qualifier: '٢٤',
          action: 'الكل',
        ),
        const SizedBox(height: 8),
        StaffCountRow(
          span: staffCountSpan(context, [('٩ طلبات · ', false), ('٢', true), (' محتاجين متابعة', false)]),
        ),
      ],
    );
  }
}

class _TabsDemo extends StatefulWidget {
  const _TabsDemo();

  @override
  State<_TabsDemo> createState() => _TabsDemoState();
}

class _TabsDemoState extends State<_TabsDemo> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    return StaffCard(
      padding: EdgeInsets.zero,
      child: StaffTabs(
        tabs: const ['الكل', 'مفتوحة', 'مقفولة'],
        selectedIndex: _selected,
        onSelect: (i) => setState(() => _selected = i),
      ),
    );
  }
}

class _SheetDemo extends StatelessWidget {
  const _SheetDemo();

  @override
  Widget build(BuildContext context) {
    return StaffButton(
      label: 'افتح الشيت',
      kind: StaffButtonKind.secondary,
      onPressed: () => staffShowSheet<void>(
        context,
        title: 'تغيير الحالة',
        onClose: () => Navigator.of(context).pop(),
        child: const StaffSheetKVGrid(
          items: [
            StaffSheetKV(key: 'الحالة الجديدة', value: 'معتمد'),
            StaffSheetKV(key: 'المسؤول', value: 'كريم'),
            StaffSheetKV(key: 'يبلّغ العميل', value: 'نعم'),
          ],
        ),
        actions: const [
          StaffButton(label: 'تأكيد', onPressed: _noop),
          StaffButton(label: 'رجوع', kind: StaffButtonKind.secondary, onPressed: _noop),
        ],
      ),
    );
  }

  static void _noop() {}
}

class _TimelineDemo extends StatelessWidget {
  const _TimelineDemo();

  @override
  Widget build(BuildContext context) {
    return const StaffCard(
      title: 'السجل',
      child: StaffTimeline(
        steps: [
          StaffTimelineStep(text: 'كتب السعر', time: 'اليوم ٩:٥٨ · كريم'),
          StaffTimelineStep(text: 'راجع البنود', time: 'اليوم ١٠:٠٥ · كريم'),
          StaffTimelineStep(text: 'اتبعت للعميل', time: 'اليوم ١٠:١٢ · كريم'),
          StaffTimelineStep(text: 'بانتظار التوقيع', time: 'من ٩:١٢', done: false),
        ],
      ),
    );
  }
}

class _PhotoDemo extends StatelessWidget {
  const _PhotoDemo();

  @override
  Widget build(BuildContext context) {
    return StaffPhotoGrid(
      itemCount: 2,
      crossAxisCount: StaffMetrics.photoColumns(StaffBreakpoints.of(context)),
      onAddTap: () {},
    );
  }
}

class _StatusChipsDemo extends StatelessWidget {
  const _StatusChipsDemo();

  @override
  Widget build(BuildContext context) {
    return const Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        StaffStatusChip(label: 'نشط', tone: StaffChipTone.green),
        StaffStatusChip(label: 'انتظار', tone: StaffChipTone.amber),
        StaffStatusChip(label: 'متأخر', tone: StaffChipTone.red),
        StaffStatusChip(label: 'محايد', tone: StaffChipTone.neutral),
        StaffStatusChip(label: 'مميز', tone: StaffChipTone.accent),
        StaffStatusChip(label: 'معلومة', tone: StaffChipTone.blue),
      ],
    );
  }
}

class _StatesDemo extends StatelessWidget {
  const _StatesDemo();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        SizedBox(height: 190, child: StaffEmptyState(title: 'مفيش طلبات لسه', message: 'أول ما يجيلك طلب هيظهر هنا.')),
        SizedBox(height: 8),
        StaffLoadingTable(rows: 3, columns: 3),
        SizedBox(height: 8),
        SizedBox(
          height: 190,
          child: StaffErrorState(message: 'معرفناش نجيب الطلبات. جرّب تاني.'),
        ),
        SizedBox(height: 8),
        StaffOfflineStrip(text: 'مفيش نت', queueText: '٢ في الطابور'),
      ],
    );
  }
}
