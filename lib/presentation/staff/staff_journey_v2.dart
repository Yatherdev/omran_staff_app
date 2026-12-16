import 'package:flutter/material.dart';

import '../../core/theme/theme.dart';
import 'staff_controls.dart';
import 'staff_data_display.dart';

/// Journey-v2 request data (photos-first flow): level, place readiness,
/// budget band, needs/priorities chips, per-field measurements with a
/// source badge, and bundle rooms.
///
/// Pure helpers + small presentational widgets shared by the employee
/// and manager order screens.

/// One answered measurement field (request_field_values row).
class RequestFieldRow {
  const RequestFieldRow({
    required this.label,
    required this.valueCm,
    required this.source,
    this.room,
  });

  final String label;
  final double? valueCm;
  final String source; // measured | estimated | unknown
  final String? room;
}

/// Fields grouped under a room name (bundle requests) or a section title.
class RequestFieldGroup {
  const RequestFieldGroup({required this.title, required this.rows});

  final String title;
  final List<RequestFieldRow> rows;
}

String? journeyLevelAr(String? v) => switch (v) {
      'economy' => 'اقتصادي',
      'balanced' => 'متوازن',
      'premium' => 'فاخر',
      'recommend' => 'رشّح لي الأنسب',
      _ => null,
    };

String? journeyPlaceAr(String? v) => switch (v) {
      'ready' => 'جاهز',
      'finishing' => 'تحت التشطيب',
      _ => null,
    };

String? journeyBudgetAr(String? v) => switch (v) {
      'lowest' => 'أقل تكلفة',
      'medium' => 'متوسطة',
      'higher' => 'أعلى جودة',
      'undecided' => 'لسه مش محدد',
      _ => null,
    };

String journeySourceAr(String source) => switch (source) {
      'measured' => 'مقيس',
      'estimated' => 'تقديري',
      _ => 'مش معروف',
    };

/// Builds room → field groups from raw request_field_values rows and
/// request_rooms rows. Bundle field_keys look like '{category_id}:{key}';
/// the prefix resolves to a room name via request_rooms → categories.
/// Rows without a prefix land in the 'القياسات' group.
List<RequestFieldGroup> buildRequestFieldGroups(
  List<dynamic> values,
  List<dynamic> rooms,
) {
  final roomNameByCat = <String, String>{};
  for (final r in rooms) {
    if (r is! Map) continue;
    final catId = r['category_id']?.toString();
    final cat = r['categories'];
    final name = cat is Map ? cat['name_ar']?.toString() : null;
    if (catId != null && name != null) roomNameByCat[catId] = name;
  }

  final groups = <String, List<RequestFieldRow>>{};
  final order = <String>[];
  void add(String title, RequestFieldRow row) {
    groups.putIfAbsent(title, () {
      order.add(title);
      return [];
    }).add(row);
  }

  for (final v in values) {
    if (v is! Map) continue;
    final fk = v['field_key']?.toString() ?? '';
    String? room;
    var fieldKey = fk;
    final idx = fk.indexOf(':');
    if (idx > 0) {
      final catId = fk.substring(0, idx);
      room = roomNameByCat[catId];
      fieldKey = fk.substring(idx + 1);
    }
    final valueCm = (v['value_cm'] as num?)?.toDouble();
    final source = v['source']?.toString() ?? 'unknown';
    // «مش معروف» is a valid answer — never render it as 0.
    final label = v['label_ar']?.toString().isNotEmpty == true
        ? v['label_ar'].toString()
        : fieldKey;
    add(room ?? 'القياسات', RequestFieldRow(
      label: label,
      valueCm: valueCm,
      source: source,
      room: room,
    ));
  }

  return [
    for (final t in order)
      RequestFieldGroup(title: t, rows: groups[t]!),
  ];
}

/// Card with the journey-v2 answers: المستوى، جاهزية المكان، شريحة
/// الميزانية، الاحتياجات والأولويات. Renders nothing when the request
/// predates v2 (all fields null/empty).
class StaffJourneyV2Card extends StatelessWidget {
  const StaffJourneyV2Card({
    super.key,
    this.level,
    this.placeReady,
    this.budgetBand,
    this.needs = const [],
    this.priorities = const [],
  });

  final String? level;
  final String? placeReady;
  final String? budgetBand;
  final List<String> needs;
  final List<String> priorities;

  bool get isEmpty =>
      level == null &&
      placeReady == null &&
      budgetBand == null &&
      needs.isEmpty &&
      priorities.isEmpty;

  @override
  Widget build(BuildContext context) {
    if (isEmpty) return const SizedBox.shrink();
    final levelAr = journeyLevelAr(level);
    final placeAr = journeyPlaceAr(placeReady);
    final budgetAr = journeyBudgetAr(budgetBand);
    return StaffKeyValueCard(
      title: 'تفاصيل الطلب',
      rows: [
        if (levelAr != null) StaffKeyValue(label: 'المستوى', value: levelAr),
        if (placeAr != null)
          StaffKeyValue(label: 'جاهزية المكان', value: placeAr),
        if (budgetAr != null)
          StaffKeyValue(label: 'الميزانية', value: budgetAr),
      ],
      footer: (needs.isNotEmpty || priorities.isNotEmpty)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (needs.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('الاحتياجات', style: StaffText.of(context).sheetKey),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final n in needs)
                        _Chip(label: n),
                    ],
                  ),
                ],
                if (priorities.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('الأولويات', style: StaffText.of(context).sheetKey),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final p in priorities)
                        _Chip(label: p),
                    ],
                  ),
                ],
              ],
            )
          : null,
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFEDE6DA),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFD8CDBB)),
      ),
      child: Text(label, style: StaffText.of(context).cardKey),
    );
  }
}

/// Measurement fields grouped by room/section, each row carrying its
/// source badge (مقيس / تقديري / مش معروف). Unknown values render as
/// «مش معروف» — never as 0.
class StaffFieldGroupsCard extends StatelessWidget {
  const StaffFieldGroupsCard({super.key, required this.groups});

  final List<RequestFieldGroup> groups;

  @override
  Widget build(BuildContext context) {
    if (groups.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        for (final g in groups) ...[
          StaffKeyValueCard(
            title: g.title,
            rows: [
              for (final r in g.rows)
                StaffKeyValue(
                  label: r.label,
                  value: r.valueCm != null
                      ? '${_fmtNum(r.valueCm!)} سم'
                      : '—',
                  badge: journeySourceAr(r.source),
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  static String _fmtNum(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();
}
