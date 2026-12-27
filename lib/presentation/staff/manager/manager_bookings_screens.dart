import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_labels.dart';
import '../staff_toast.dart';
import 'manager_followup_repository.dart';
import 'manager_repository.dart';

// ---------------------------------------------------------------------------
// M-37/38 الحجوزات
// ---------------------------------------------------------------------------

class ManagerBookingsScreen extends ConsumerStatefulWidget {
  const ManagerBookingsScreen({
    super.key,
    this.calendar = false,
    this.readOnly = true,
  });
  final bool calendar;

  /// المدير بيقرا بس؛ الموظف هو اللي بيأكد ويلغي.
  final bool readOnly;

  @override
  ConsumerState<ManagerBookingsScreen> createState() =>
      _ManagerBookingsScreenState();
}

class _ManagerBookingsScreenState
    extends ConsumerState<ManagerBookingsScreen> {
  String _search = '';
  String _kind = 'الكل';
  static const _kinds = ['الكل', 'معاينة', 'قياس', 'تسليم', 'تركيب'];

  // M-37 calendar state — Egypt week starts Saturday.
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? _selectedDay;
  static const _weekdays = ['س', 'ح', 'ن', 'ث', 'ر', 'خ', 'ج'];
  static const _monthsAr = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];

  @override
  Widget build(BuildContext context) {
    final bookings = ref.watch(managerBookingsProvider);
    final all = bookings.valueOrNull ?? const <Map<String, dynamic>>[];
    var list = all;
    if (_selectedDay != null) {
      list = list.where((b) {
        final at = DateTime.tryParse(b['scheduled_at']?.toString() ?? '');
        return at != null &&
            at.year == _selectedDay!.year &&
            at.month == _selectedDay!.month &&
            at.day == _selectedDay!.day;
      }).toList();
    }
    if (_kind != 'الكل') {
      list = list.where((b) => bookingKindAr(b['kind']?.toString()) == _kind).toList();
    }
    if (_search.isNotEmpty) {
      list = list
          .where((b) =>
              (b['customer_name']?.toString() ?? '').contains(_search))
          .toList();
    }
    final pending = all.where((b) => b['status'] == 'requested').length;
    final confirmed = all.where((b) => b['status'] == 'confirmed').length;
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: bookings,
      title: 'الحجوزات',
      subtitle: 'كل الحجوزات',
      loadingRows: 5,
      onRetry: () => ref.invalidate(managerBookingsProvider),
      children: (_) => [
            if (widget.calendar) ...[
              _buildMonthCard(all),
              const SizedBox(height: 8),
            ],
            StaffFilterBar(
              hint: 'ابحث باسم العميل',
              onChanged: (v) => setState(() => _search = v),
            ),
            const SizedBox(height: 8),
            StaffFilterChips(
              options: _kinds,
              selectedIndex: _kinds.indexOf(_kind),
              onSelect: (i) => setState(() => _kind = _kinds[i]),
            ),
            StaffCountRow(span: staffCountSpan(context, [
              ('$pending محتاج تأكيد', pending > 0),
              ('$confirmed مؤكد', false),
            ])),
            StaffTable(
              columns: const [
                StaffTableColumn(header: 'الموعد', flex: 2),
                StaffTableColumn(header: 'النوع والعميل', flex: 3),
                StaffTableColumn(header: 'الحالة', flex: 2),
              ],
              rows: [
                for (final b in list)
                  [
                    staffCellText(context, formatDateArOr(b['scheduled_at']?.toString())),
                    staffCellName(context, 
                        '${bookingKindAr(b['kind']?.toString())} · ${b['customer_name'] ?? ''}',
                        secondary: b['order_number']?.toString()),
                    staffCellText(context, bookingStatusAr(b['status'])),
                  ],
              ],
              onRowTap: (i) => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ManagerBookingDetailScreen(
                    readOnly: widget.readOnly,
                      bookingId: list[i]['id'].toString()),
                ),
              ),
            ),
      ],
    );
  }

  Widget _buildMonthCard(List<dynamic> all) {
    // bookings per day key 'yyyy-MM-dd'
    final perDay = <String, int>{};
    for (final b in all) {
      final at = DateTime.tryParse(b['scheduled_at']?.toString() ?? '');
      if (at == null) continue;
      final key =
          '${at.year}-${at.month.toString().padLeft(2, '0')}-${at.day.toString().padLeft(2, '0')}';
      perDay[key] = (perDay[key] ?? 0) + 1;
    }
    final first = DateTime(_month.year, _month.month);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final leading = (first.weekday + 1) % 7; // Egypt week: Sat=0
    final today = DateTime.now();

    Widget dayCell(int day) {
      final date = DateTime(_month.year, _month.month, day);
      final key =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      final count = perDay[key] ?? 0;
      final selected = _selectedDay != null &&
          _selectedDay!.year == date.year &&
          _selectedDay!.month == date.month &&
          _selectedDay!.day == date.day;
      final isToday = today.year == date.year &&
          today.month == date.month &&
          today.day == date.day;
      return InkWell(
        onTap: () => setState(() =>
            _selectedDay = selected ? null : DateTime(date.year, date.month, date.day)),
        child: Container(
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: selected
                ? Theme.of(context).colorScheme.primary
                : isToday
                    ? Theme.of(context).colorScheme.primaryContainer
                    : null,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$day',
                style: StaffText.of(context).cardBody.copyWith(
                  color: selected
                      ? Colors.white
                      : isToday
                          ? Theme.of(context).colorScheme.primary
                          : null,
                ),
              ),
              if (count > 0)
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? Colors.white : Colors.orange,
                  ),
                ),
            ],
          ),
        ),
      );
    }

    return StaffCard(
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: () => setState(() =>
                    _month = DateTime(_month.year, _month.month - 1)),
              ),
              Expanded(
                child: Text(
                  '${_monthsAr[_month.month - 1]} ${_month.year}',
                  textAlign: TextAlign.center,
                  style: StaffText.of(context).cardTitle,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: () => setState(() =>
                    _month = DateTime(_month.year, _month.month + 1)),
              ),
            ],
          ),
          Row(
            children: [for (final w in _weekdays) Expanded(child: Center(child: Text(w, style: StaffText.of(context).cardKey)))],
          ),
          const SizedBox(height: 4),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1,
            children: [
              for (var i = 0; i < leading; i++) const SizedBox.shrink(),
              for (var d = 1; d <= daysInMonth; d++) dayCell(d),
            ],
          ),
          if (_selectedDay != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'يوم ${_selectedDay!.day} · ${_selectedDay!.month}/${_selectedDay!.year}',
                style: StaffText.of(context).cardKey,
              ),
            ),
        ],
      ),
    );
  }

}

/// M-39 حجز · التفاصيل
class ManagerBookingDetailScreen extends ConsumerWidget {
  const ManagerBookingDetailScreen({
    super.key,
    required this.bookingId,
    this.readOnly = true,
  });

  final bool readOnly;
  final String bookingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookings = ref.watch(managerBookingsProvider);
    final list0 = bookings.valueOrNull ?? const <Map<String, dynamic>>[];
    final b0 = list0.firstWhere((x) => x['id'] == bookingId,
        orElse: () => <String, dynamic>{});
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: bookings,
      title: 'حجز · التفاصيل',
      subtitle: formatDateAr(b0['scheduled_at']?.toString()),
      loadingRows: 3,
      children: (list) {
        final b = list.firstWhere((x) => x['id'] == bookingId,
            orElse: () => <String, dynamic>{});
        if (b.isEmpty) {
          return const [StaffEmptyState(title: 'الحجز مش موجود')];
        }
        return [
            StaffKeyValueCard(
              title: 'الحجز',
              rows: [
                StaffKeyValue(
                    label: 'النوع',
                    value: bookingKindAr(
                        b['kind']?.toString())),
                StaffKeyValue(
                    label: 'العميل',
                    value:
                        '${b['customer_name'] ?? ''} · ${b['phone'] ?? ''}'),
                StaffKeyValue(
                    label: 'الموعد',
                    value: formatDateArOr(b['scheduled_at']?.toString())),
                StaffKeyValue(
                    label: 'الحالة',
                    value: bookingStatusAr(
                        b['status']?.toString())),
                StaffKeyValue(
                    label: 'الطلب', value: b['order_number']?.toString() ?? '—'),
              ],
            ),
            const SizedBox(height: 16),
            if (readOnly)
              const StaffNote(
                text: 'تأكيد الحجوزات وإلغاؤها من شاشة الموظف · هنا للعرض بس.',
              )
            else if (b['status'] == 'requested')
              StaffButton(
                label: 'تأكيد الحجز',
                onPressed: () async {
                  try {
                    await staffConfirmBooking(
                        bookingId: bookingId, confirm: true);
                    ref.invalidate(managerBookingsProvider);
                  } catch (e) {
                    if (context.mounted) {
                      staffToast(context, 'فشل: ${staffErrorMessage(e)}',
                          kind: StaffToastKind.error);
                    }
                  }
                },
              )
            else if (b['status'] == 'confirmed')
              StaffButton(
                label: 'ألغِ الحجز',
                kind: StaffButtonKind.destructive,
                onPressed: () async {
                  try {
                    await staffConfirmBooking(
                        bookingId: bookingId, confirm: false);
                    ref.invalidate(managerBookingsProvider);
                  } catch (e) {
                    if (context.mounted) {
                      staffToast(context, 'فشل: ${staffErrorMessage(e)}',
                          kind: StaffToastKind.error);
                    }
                  }
                },
              ),
        ];
      },
    );
  }

}

// ---------------------------------------------------------------------------
// M-40 إعدادات الفتحات
// ---------------------------------------------------------------------------

class ManagerSlotSettingsScreen extends ConsumerWidget {
  const ManagerSlotSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hours = ref.watch(managerWorkingHoursProvider);
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: hours,
      title: 'إعدادات الفتحات',
      loadingRows: 5,
      onRetry: () => ref.invalidate(managerWorkingHoursProvider),
      children: (list) => [
          StaffTable(
            columns: const [
              StaffTableColumn(header: 'اليوم', flex: 2),
              StaffTableColumn(header: 'الفتحات', flex: 1),
              StaffTableColumn(header: 'الحالة', flex: 2),
            ],
            rows: [
              for (final h in list)
                [
                  staffCellText(context, h['day_ar']?.toString() ?? ''),
                  staffCellText(
                      context, slotsPerDay(h['opens_at'], h['closes_at'],
                          h['slot_minutes'])),
                  staffCellText(
                      context,
                      h['open'] == true
                          ? 'متاح · ${h['capacity_per_slot'] ?? '—'} للفتحة'
                          : 'مقفول'),
                ],
            ],
          ),
          const SizedBox(height: 12),
          const StaffNote(
            text:
                'الفتحات للمعاينات والقياسات بس · التسليم والتركيب بيتسجلوا من الموظف مباشرة.',
          ),
      ],
    );
  }

}
