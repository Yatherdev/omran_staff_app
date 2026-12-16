// صفحة الوحدة — شاشة الموظف رقم ٣ (الخطوة ٥ في ملف البرومبت).
// الملف في المستودع: lib/presentation/staff/employee/employee_unit_screen.dart
// المرجع البصري: omran-unit-page.png (نفس الترتيب: هيدر ← صور ← مواصفات ← ملاحظات ← مالية ← شريط سفلي).
//
// بيستخدم من المستودع (من غير أي نسخة تانية منهم):
//   AppColors / AppSpacing / StaffMetrics / StaffText — الtheme
//   StaffScaffold, StaffBody, StaffIconButton, StaffBreakpoints — staff_scaffold.dart / staff_metrics.dart
//   StaffCard, StaffSectionHeader — staff_data_display.dart
//   StaffButton, StaffButtonRow — staff_controls.dart
//   StaffLoadingTable, StaffErrorState, StaffEmptyState — staff_feedback.dart
//   StaffPhotoViewerScreen, staffSignedUrlProvider, staffPhotoKey — staff_photo_gallery.dart
//   staffToast — staff_toast.dart
//   AppImage — widgets/app_image.dart
//   formatNumberAr, formatEgpAr — core/formatters.dart
//   buildRequestFieldGroups — staff_journey_v2.dart
//   authStateProvider — data/auth_repository.dart
//   staffDbTickProvider — staff_realtime.dart
//   EmployeeQuoteEditorScreen — employee_quote_editor_screens.dart
//
// محتاج حاجتين قبل ما يترجم:
//   ١) الأربع ألوان اللي في §2 من ملف البرومبت لسه مش في theme/colors.dart.
//      ضيفهم جوه AppColors مرة واحدة وبعدها الملف ده بيشتغل زي ما هو:
//        static const Color staffCta = Color(0xFFC46A34);
//        static const Color staffCtaPressed = Color(0xFFB0511F);
//        static const Color staffBadgeOrangeFill = Color(0xFFFBEDE1);
//        static const Color staffBadgeOrangeText = Color(0xFFB0511F);
//   ٢) الprovider اللي تحت مكتوب هنا مؤقتًا. §11.1 عايزه في
//      employee_repository.dart — انقله زي ما هو لما الشاشة تتسلم.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/formatters.dart';
import '../../../data/auth_repository.dart';
import '../../../core/theme/theme.dart';
import '../../../core/theme/theme.dart';
import '../../../core/theme/theme.dart';
import '../../widgets/app_image.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_journey_v2.dart';
import '../staff_metrics.dart';
import '../staff_photo_gallery.dart';
import '../staff_realtime.dart';
import '../staff_scaffold.dart';
import '../staff_toast.dart';
import 'employee_photo_notes_screen.dart';
import 'employee_quote_editor_screens.dart';

/// المسافة بين الصور في الشبكة (§11.3.1). مش في AppSpacing، فهي ثابت هنا.
const double _photoGap = 10;

/// مفتاح الوحدة: الطلب + صف request_rooms.
typedef UnitRef = ({String orderId, String unitId});

/// وحدة واحدة وكل اللي صفحة الوحدة بتعرضه (§11.1).
class EmployeeUnit {
  const EmployeeUnit({
    required this.id,
    required this.name,
    required this.orderNumber,
    required this.customerName,
    required this.status,
    required this.sizeText,
    required this.materialText,
    required this.colorText,
    required this.customerNote,
    required this.staffNote,
    required this.unitTotal,
    required this.photoPaths,
  });

  /// request_rooms.id
  final String id;

  /// categories.name_ar
  final String name;

  /// requests.order_number
  final String orderNumber;

  /// profiles.full_name
  final String customerName;

  /// requests.status
  final String status;

  /// request_field_values → «٢٤٠ × ٢٠٠»
  final String sizeText;

  /// request_material_choices → «المصنع · الكود»
  final String materialText;

  /// material_colors.name_ar
  final String colorText;

  /// request_rooms.notes_ar
  final String customerNote;

  /// request_rooms.staff_note_ar
  final String staffNote;

  /// SUM(quote_items.line_total) للوحدة، وبس لما العرض يكون متفق عليه (§5.6).
  final double? unitTotal;

  /// request_photos.storage_path بترتيب sort ثم created_at.
  final List<String> photoPaths;
}

/// الوحدة اتمسحت وهي مفتوحة (§11.5) — الشاشة بترجع لشاشة الطلب.
class UnitGoneException implements Exception {
  const UnitGoneException();
}

/// بيانات صفحة الوحدة كاملة.
// TODO(move): §11.1 عايز الprovider ده في employee/employee_repository.dart.
final employeeUnitProvider =
    FutureProvider.family<EmployeeUnit, UnitRef>((ref, unitRef) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);
  final client = Supabase.instance.client;
  const wait = Duration(seconds: 20);

  // ١) وحدات الطلب — منها اسم الوحدة وملاحظاتها.
  final roomRows = await client
      .from('request_rooms')
      .select('id, sort, category_id, notes_ar, staff_note_ar, '
          'categories(name_ar)')
      .eq('request_id', unitRef.orderId)
      .order('sort')
      .timeout(wait);

  Map<String, dynamic>? room;
  var firstRoomId = '';
  for (final row in roomRows as List) {
    final r = Map<String, dynamic>.from(row as Map);
    if (firstRoomId.isEmpty) firstRoomId = r['id'] as String;
    if (r['id'] == unitRef.unitId) room = r;
  }

  // طلب قديم من غير وحدات = الوحدة هي الطلب نفسه (§5.3).
  final hasRooms = firstRoomId.isNotEmpty;
  if (hasRooms && room == null) throw const UnitGoneException();
  final unitId = room?['id'] as String? ?? '';
  final isFirstUnit = !hasRooms || unitId == firstRoomId;

  // ٢) الطلب والعميل.
  final req = await client
      .from('requests')
      .select('order_number, status, category_id, width_cm, depth_cm, '
          'height_cm, notes, profiles!requests_customer_id_fkey(full_name)')
      .eq('id', unitRef.orderId)
      .single()
      .timeout(wait);
  final profile = req['profiles'] as Map?;

  // ٣) نوع الوحدة: من الوحدة، أو من تصنيف الطلب لو الطلب من غير وحدات.
  var unitName = (room?['categories'] as Map?)?['name_ar'] as String? ?? '';
  if (unitName.isEmpty) {
    final categoryId = req['category_id'] as String?;
    if (categoryId != null) {
      final category = await client
          .from('categories')
          .select('name_ar')
          .eq('id', categoryId)
          .maybeSingle()
          .timeout(wait);
      unitName = category?['name_ar'] as String? ?? '';
    }
  }

  // ٤) المقاس: حقول الوحدة، والتجميع من buildRequestFieldGroups (§3.1).
  final fieldRows = await client
      .from('request_field_values')
      .select('field_key, label_ar, value_cm, source, sort')
      .eq('request_id', unitRef.orderId)
      .order('sort')
      .timeout(wait);

  final sizeParts = <String>[];
  if (hasRooms) {
    final prefix = '${room!['category_id']}:';
    final unitValues = [
      for (final row in fieldRows as List)
        if ('${(row as Map)['field_key'] ?? ''}'.startsWith(prefix)) row,
    ];
    for (final group in buildRequestFieldGroups(unitValues, [room!])) {
      for (final fieldRow in group.rows) {
        if (fieldRow.valueCm != null) {
          sizeParts.add(formatNumberAr(fieldRow.valueCm));
        }
      }
    }
  } else {
    for (final cm in [req['width_cm'], req['depth_cm'], req['height_cm']]) {
      if (cm is num) sizeParts.add(formatNumberAr(cm));
    }
  }

  // ٥) الخامة واللون: اختيارات الوحدة بس (§5.4) — الوحدة ممكن يكون لها أكتر من اختيار.
  final materialRows = await client
      .from('request_material_choices')
      .select('id, note, sample_requested, room_id, '
          'material_colors(code, name_ar, manufacturers(name))')
      .eq('request_id', unitRef.orderId)
      .timeout(wait);

  final materials = <String>[];
  final colors = <String>[];
  for (final row in materialRows as List) {
    final r = row as Map;
    if (hasRooms && r['room_id'] != unitId) continue;
    final color = r['material_colors'] as Map?;
    final code = color?['code'] as String? ?? '';
    final colorName = color?['name_ar'] as String? ?? '';
    final maker = (color?['manufacturers'] as Map?)?['name'] as String? ?? '';
    final material = [maker, code].where((s) => s.isNotEmpty).join(' · ');
    if (material.isNotEmpty) materials.add(material);
    if (colorName.isNotEmpty) colors.add(colorName);
  }

  // ٦) الصور: صور الوحدة، والصور اللي من غير وحدة بتنزل على أول وحدة (§5.5).
  final photoRows = await client
      .from('request_photos')
      .select('id, storage_path, sort, created_at, room_id')
      .eq('request_id', unitRef.orderId)
      .order('sort')
      .order('created_at')
      .timeout(wait);

  final photoPaths = <String>[];
  for (final row in photoRows as List) {
    final r = row as Map;
    final path = r['storage_path'] as String? ?? '';
    if (path.isEmpty) continue;
    final roomId = r['room_id'] as String?;
    final mine = hasRooms
        ? roomId == unitId || (isFirstUnit && roomId == null)
        : true;
    if (mine) photoPaths.add(path);
  }

  // ٧) سعر الوحدة: مجموع بنود العرض الحالي للوحدة، وبس بعد الاتفاق (§5.6).
  final status = req['status'] as String? ?? '';
  double? unitTotal;
  if (_quoteAgreed(status)) {
    final quote = await client
        .from('quotes')
        .select('current_version_id')
        .eq('request_id', unitRef.orderId)
        .maybeSingle()
        .timeout(wait);
    final versionId = quote?['current_version_id'] as String?;
    if (versionId != null) {
      final itemRows = await client
          .from('quote_items')
          .select('room_id, line_total')
          .eq('version_id', versionId)
          .timeout(wait);
      var sum = 0.0;
      for (final row in itemRows as List) {
        final r = row as Map;
        if (hasRooms && r['room_id'] != unitId) continue;
        sum += (r['line_total'] as num?)?.toDouble() ?? 0;
      }
      // سعر صفر أو مفيش بنود = «—» و«لسه من غير سعر»، مش «٠ ج.م» (§4.1).
      unitTotal = sum > 0 ? sum : null;
    }
  }

  return EmployeeUnit(
    id: unitId,
    name: unitName,
    orderNumber: req['order_number'] as String? ?? '',
    customerName: profile?['full_name'] as String? ?? '',
    status: status,
    sizeText: sizeParts.join(' × '),
    materialText: materials.join(' · '),
    colorText: colors.join(' · '),
    customerNote: hasRooms
        ? (room?['notes_ar'] as String? ?? '')
        : (req['notes'] as String? ?? ''),
    staffNote: room?['staff_note_ar'] as String? ?? '',
    unitTotal: unitTotal,
    photoPaths: photoPaths,
  );
});

/// العرض بيتحسب «متفق عليه» بعد ما الطلب يدخل المراحل دي (§4 و§5.6).
bool _quoteAgreed(String status) => switch (status) {
      'awaiting_contract' ||
      'contracted' ||
      'in_production' ||
      'ready_for_delivery' ||
      'delivered' ||
      'closed' =>
        true,
      _ => false,
    };

/// صفحة الوحدة — وحدة واحدة لوحدها على الشاشة.
class EmployeeUnitScreen extends ConsumerStatefulWidget {
  const EmployeeUnitScreen({
    super.key,
    required this.orderId,
    required this.unitId,
  });

  final String orderId;
  final String unitId;

  @override
  ConsumerState<EmployeeUnitScreen> createState() => _EmployeeUnitScreenState();
}

class _EmployeeUnitScreenState extends ConsumerState<EmployeeUnitScreen> {
  /// عشان ما نرجّعش الشاشة مرتين لو الوحدة اتشالت.
  bool _leftBecauseGone = false;

  UnitRef get _unitRef => (orderId: widget.orderId, unitId: widget.unitId);

  void _handleUnitGone() {
    if (_leftBecauseGone) return;
    _leftBecauseGone = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      staffToast(context, 'الوحدة دي اتشالت', kind: StaffToastKind.error);
      Navigator.of(context).maybePop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(employeeUnitProvider(_unitRef));

    return StaffScaffold(
      body: Column(
        children: [
          _UnitHeader(unit: async.valueOrNull),
          Expanded(
            child: async.when(
              loading: () => const StaffBody(
                children: [StaffLoadingTable(rows: 4)],
              ),
              error: (error, _) {
                if (error is UnitGoneException) {
                  _handleUnitGone();
                  return const SizedBox.shrink();
                }
                return StaffBody(
                  children: [
                    StaffErrorState(
                      message: 'حصل خطأ في تحميل الوحدة',
                      onRetry: () =>
                          ref.invalidate(employeeUnitProvider(_unitRef)),
                    ),
                  ],
                );
              },
              data: (unit) => StaffBody(children: _sections(unit)),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _UnitBottomBar(orderId: widget.orderId),
    );
  }

  /// الأقسام الخمسة بترتيب التصميم (§11.3).
  List<Widget> _sections(EmployeeUnit unit) {
    return [
      // ١) الصور
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StaffSectionHeader(
            title: 'الصور',
            qualifier: 'صور الوحدة فقط',
            action: 'الدبابيس',
            onAction: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => EmployeePhotoNotesScreen(
                  orderId: widget.orderId,
                  roomId: unit.id.isEmpty ? null : unit.id,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.x2),
          if (unit.photoPaths.isEmpty)
            const StaffEmptyState(
              title: 'مفيش صور للوحدة دي',
              message: 'لما العميل يبعت صور للوحدة دي هتظهر هنا.',
              icon: Icons.photo_library_outlined,
            )
          else
            _UnitPhotoGrid(paths: unit.photoPaths),
        ],
      ),

      // ٢) المواصفات
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const StaffSectionHeader(
            title: 'المواصفات',
            qualifier: 'كما وصلت من العميل',
          ),
          const SizedBox(height: AppSpace.x2),
          StaffCard(
            child: Column(
              children: [
                _SpecRow(label: 'نوع الوحدة', value: unit.name),
                _SpecRow(label: 'المقاس (سم)', value: unit.sizeText, ltr: true),
                _SpecRow(label: 'الخامة', value: unit.materialText),
                _SpecRow(label: 'اللون', value: unit.colorText),
                // §11.4: تفاصيل إضافية وملاحظات العميل من نفس العمود notes_ar.
                _SpecRow(
                  label: 'تفاصيل إضافية',
                  value: unit.customerNote,
                  isLast: true,
                ),
              ],
            ),
          ),
        ],
      ),

      // ٣) الملاحظات
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const StaffSectionHeader(title: 'الملاحظات'),
          const SizedBox(height: AppSpace.x2),
          _NoteBox(
            label: 'ملاحظات العميل',
            rule: true,
            child: unit.customerNote.isEmpty
                ? Text('مفيش ملاحظات', style: StaffText.of(context).cardKey)
                : Text(unit.customerNote, style: StaffText.of(context).cardBody),
          ),
          const SizedBox(height: AppSpace.x3),
          _NoteBox(
            label: 'ملاحظات الموظف',
            child: _ValueOrMissing(value: unit.staffNote),
          ),
        ],
      ),

      // ٤) المالية
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const StaffSectionHeader(title: 'المالية'),
          const SizedBox(height: AppSpace.x2),
          StaffCard(
            child: _SpecRow(
              label: 'سعر الوحدة',
              value: unit.unitTotal == null
                  ? ''
                  : formatEgpAr(unit.unitTotal),
              pill: 'لسه من غير سعر',
              bold: true,
              isLast: true,
            ),
          ),
          const SizedBox(height: AppSpace.x2),
          // المكان الوحيد اللي «(ج.م)» تظهر فيه كوحدة، والمبلغ نفسه شايل «ج.م» مرة واحدة.
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Text(
              'الأسعار بالجنيه المصري (ج.م)',
              style: StaffText.of(context).s(
                10.5,
                FontWeight.w400,
                AppColors.staffQuietText,
              ),
            ),
          ),
        ],
      ),
    ];
  }
}

/// الهيدر الفاتح: رجوع + اسم الوحدة + شارة الحالة + عدّاد الصور + سطر العميل.
class _UnitHeader extends StatelessWidget {
  const _UnitHeader({required this.unit});

  /// null وقت التحميل والخطأ — الهيدر بيفضل بنفس طوله.
  final EmployeeUnit? unit;

  @override
  Widget build(BuildContext context) {
    final unit = this.unit;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.page,
        border: Border(bottom: BorderSide(color: AppColors.staffBorder)),
      ),
      child: _BodyAligned(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                StaffIconButton(
                  icon: Icons.chevron_right,
                  color: AppColors.heading,
                  fill: AppColors.staffCard,
                  onTap: () => Navigator.of(context).maybePop(),
                ),
                const SizedBox(width: AppSpace.x2),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          unit?.name ?? '',
                          style: StaffText.of(context).s(
                            17,
                            FontWeight.w700,
                            AppColors.heading,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (unit != null) ...[
                        const SizedBox(width: AppSpace.x2),
                        _OrderStatusBadge(status: unit.status),
                      ],
                    ],
                  ),
                ),
                if (unit != null) ...[
                  const SizedBox(width: AppSpace.x2),
                  _PhotoCountChip(count: unit.photoPaths.length),
                ],
              ],
            ),
            const SizedBox(height: AppSpace.x2),
            if (unit == null)
              const SizedBox(height: 15)
            else
              _CustomerLine(unit: unit),
          ],
        ),
      ),
    );
  }
}

/// «العميل: <الاسم> · طلب رقم <الرقم>» — الناقص «—» وجنبه «ناقص».
class _CustomerLine extends StatelessWidget {
  const _CustomerLine({required this.unit});

  final EmployeeUnit unit;

  @override
  Widget build(BuildContext context) {
    final style = StaffText.of(context).s(11.5, FontWeight.w400, AppColors.staffQuietText);
    final nameMissing = unit.customerName.isEmpty;
    final numberMissing = unit.orderNumber.isEmpty;
    return Wrap(
      alignment: WrapAlignment.start,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpace.x1,
      runSpacing: AppSpace.x1,
      children: [
        Text(
          nameMissing ? 'العميل: —' : 'العميل: ${unit.customerName}',
          style: style,
        ),
        if (nameMissing) const _NadaPill(label: 'ناقص'),
        Text('·', style: style),
        Text(
          numberMissing
              ? 'طلب رقم —'
              : 'طلب رقم ${ltrIsolate(toArabicDigits(unit.orderNumber))}',
          style: style,
        ),
        if (numberMissing) const _NadaPill(label: 'ناقص'),
      ],
    );
  }
}

/// شريط سفلي ثابت: «تعديل المواصفات» ثانوي + «عرض سعر الوحدة» أساسي.
class _UnitBottomBar extends StatelessWidget {
  const _UnitBottomBar({required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.staffCard,
        border: Border(top: BorderSide(color: AppColors.staffBorder)),
      ),
      child: SafeArea(
        top: false,
        child: _BodyAligned(
          child: StaffButtonRow(
            children: [
              // مفيش شاشة لتعديل المقاسات في المستودع، فبنقفل الزر بنصيحة (§11.3.5).
              const Tooltip(
                message: 'مش متاح للطلب ده',
                child: StaffButton(
                  label: 'تعديل المواصفات',
                  kind: StaffButtonKind.secondary,
                  onPressed: null,
                ),
              ),
              StaffButton(
                label: 'عرض سعر الوحدة',
                icon: Icons.receipt_long,
                kind: StaffButtonKind.primary,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => EmployeeQuoteEditorScreen(orderId: orderId),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// بيلفّ أي محتوى بنفس عرض وهومش StaffBody، عشان الهيدر والشريط السفلي
/// يفضلوا متطابقين مع جسم الشاشة على التابلت.
class _BodyAligned extends StatelessWidget {
  const _BodyAligned({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bp = StaffBreakpoints.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: StaffMetrics.contentList),
        child: Padding(
          padding: StaffMetrics.bodyPadding(bp),
          child: child,
        ),
      ),
    );
  }
}

/// شبكة صور الوحدة: أول صورتين جنب بعض ٣:٢، والباقي بعرض كامل (§11.3.1).
class _UnitPhotoGrid extends StatelessWidget {
  const _UnitPhotoGrid({required this.paths});

  final List<String> paths;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[
      Row(
        children: [
          Expanded(child: _UnitPhotoTile(paths: paths, index: 0)),
          if (paths.length > 1) ...[
            const SizedBox(width: _photoGap),
            Expanded(child: _UnitPhotoTile(paths: paths, index: 1)),
          ],
        ],
      ),
    ];
    for (var i = 2; i < paths.length; i++) {
      rows.add(
        Padding(
          padding: const EdgeInsetsDirectional.only(top: _photoGap),
          child: _UnitPhotoTile(paths: paths, index: i),
        ),
      );
    }
    return Column(children: rows);
  }
}

/// صورة واحدة: رقمها فوق عند البداية، وزر «تكبير» تحت عند البداية.
class _UnitPhotoTile extends ConsumerWidget {
  const _UnitPhotoTile({required this.paths, required this.index});

  final List<String> paths;
  final int index;

  void _openViewer(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StaffPhotoViewerScreen(
          paths: paths,
          bucket: 'request-media',
          initialIndex: index,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedUrl = ref.watch(
      staffSignedUrlProvider(staffPhotoKey('request-media', paths[index])),
    );
    return AspectRatio(
      aspectRatio: 3 / 2,
      child: GestureDetector(
        onTap: () => _openViewer(context),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(StaffMetrics.radiusPhoto),
          child: Stack(
            fit: StackFit.expand,
            children: [
              signedUrl.when(
                data: (url) => AppImage(url: url, memCacheWidth: 600),
                loading: () => const ColoredBox(color: AppColors.staffQuiet),
                error: (_, __) => const ColoredBox(
                  color: AppColors.staffQuiet,
                  child: Center(
                    child: Icon(
                      Icons.broken_image_outlined,
                      size: 18,
                      color: AppColors.staffPlaceholderIcon,
                    ),
                  ),
                ),
              ),
              PositionedDirectional(
                top: AppSpace.x2,
                start: AppSpace.x2,
                child: _PhotoNumberBadge(number: index + 1),
              ),
              PositionedDirectional(
                bottom: AppSpace.x2,
                start: AppSpace.x2,
                child: _ZoomPill(onTap: () => _openViewer(context)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// دايرة بيضا ٢٢ فيها رقم الصورة.
class _PhotoNumberBadge extends StatelessWidget {
  const _PhotoNumberBadge({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.staffCard,
        shape: BoxShape.circle,
      ),
      child: Text(
        formatNumberAr(number),
        style: StaffText.of(context).s(12, FontWeight.w700, AppColors.heading),
      ),
    );
  }
}

/// شريحة «تكبير» اللي بتفتح الصورة على الشاشة الكاملة.
class _ZoomPill extends StatelessWidget {
  const _ZoomPill({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 8,
          vertical: 4,
        ),
        decoration: BoxDecoration(
          color: AppColors.staffCard.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(AppRadius.chip),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.zoom_out_map,
              size: 13,
              color: AppColors.heading,
            ),
            const SizedBox(width: 4),
            Text(
              'تكبير',
              style: StaffText.of(context).s(10.5, FontWeight.w600, AppColors.heading),
            ),
          ],
        ),
      ),
    );
  }
}

/// صف مواصفة: الاسم عند البداية والقيمة عند النهاية، وخط فاصل بين الصفوف.
class _SpecRow extends StatelessWidget {
  const _SpecRow({
    required this.label,
    required this.value,
    this.isLast = false,
    this.ltr = false,
    this.pill = 'ناقص',
    this.bold = false,
  });

  final String label;
  final String value;
  final bool isLast;
  final bool ltr;

  /// شريحة القيمة الناقصة — «ناقص» أو «لسه من غير سعر».
  final String pill;
  final bool bold;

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
            child: _ValueOrMissing(
              value: value,
              pill: pill,
              bold: bold,
              ltr: ltr,
            ),
          ),
        ],
      ),
    );
  }
}

/// القيمة لو موجودة، أو «—» وجنبها شريحة صغيرة لو ناقصة (§1.6).
class _ValueOrMissing extends StatelessWidget {
  const _ValueOrMissing({
    required this.value,
    this.pill = 'ناقص',
    this.bold = false,
    this.ltr = false,
  });

  final String? value;
  final String pill;
  final bool bold;
  final bool ltr;

  @override
  Widget build(BuildContext context) {
    final text = value ?? '';
    final missing = text.isEmpty;
    final valueText = Text(
      missing ? '—' : text,
      style: bold ? StaffText.of(context).cardValueBold : StaffText.of(context).cardValue,
      textAlign: TextAlign.end,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: ltr ? StaffLtr(child: valueText) : valueText),
        if (missing) ...[
          const SizedBox(width: 6),
          _NadaPill(label: pill),
        ],
      ],
    );
  }
}

/// شريحة «ناقص» / «لسه من غير سعر».
class _NadaPill extends StatelessWidget {
  const _NadaPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 8,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.staffBadgeOrangeFill,
        borderRadius: BorderRadius.circular(StaffMetrics.radiusChip),
      ),
      child: Text(
        label,
        style: StaffText.of(context).s(
          10.5,
          FontWeight.w600,
          AppColors.staffBadgeOrangeText,
        ),
      ),
    );
  }
}

/// صندوق ملاحظة: عنوان صغير فوق والنص تحته.
class _NoteBox extends StatelessWidget {
  const _NoteBox({
    required this.label,
    required this.child,
    this.rule = false,
  });

  final String label;
  final Widget child;

  /// شريط برتقالي ٣px على حرف البداية — لملاحظات العميل بس.
  final bool rule;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.staffCard,
        border: Border.all(color: AppColors.staffBorder),
        borderRadius: BorderRadius.circular(StaffMetrics.radiusCard),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (rule) Container(width: 3, color: AppColors.staffCta),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(AppSpace.x4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: StaffText.of(context).s(
                        11.5,
                        FontWeight.w400,
                        AppColors.staffQuietText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    child,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// شارة حالة الطلب: نقطة + تسمية، بلون §9.4.
class _OrderStatusBadge extends StatelessWidget {
  const _OrderStatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final tone = _badgeTone(status);
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 8,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: tone.fill,
        borderRadius: BorderRadius.circular(StaffMetrics.radiusStatusChip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(color: tone.dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            _badgeLabel(status),
            style: StaffText.of(context).statusChip.copyWith(color: tone.text),
          ),
        ],
      ),
    );
  }
}

/// تسمية الشارة من جدول §9.4.
String _badgeLabel(String status) => switch (status) {
      'submitted' || 'in_review' => 'طلب جديد',
      'awaiting_customer' ||
      'quoted' ||
      'negotiating' ||
      'verification_requested' =>
        'عرض سعر',
      'awaiting_contract' || 'contracted' => 'متفق عليه',
      'in_production' => 'في التصنيع',
      'ready_for_delivery' => 'جاهز للتسليم',
      'delivered' => 'متسلم',
      _ => 'خلصت',
    };

/// ألوان الشارة (تعبئة / نص / نقطة) من جدول §9.4.
({Color fill, Color text, Color dot}) _badgeTone(String status) =>
    switch (status) {
      'submitted' || 'in_review' => (
          fill: AppColors.staffBadgeOrangeFill,
          text: AppColors.staffBadgeOrangeText,
          dot: AppColors.staffCta,
        ),
      'awaiting_customer' ||
      'quoted' ||
      'negotiating' ||
      'verification_requested' =>
        (
          fill: AppColors.staffAmberFill,
          text: AppColors.staffAmberText,
          dot: AppColors.staffAmberText,
        ),
      'awaiting_contract' || 'contracted' => (
          fill: AppColors.staffOkFill,
          text: AppColors.staffOkText,
          dot: AppColors.staffOkText,
        ),
      'in_production' => (
          fill: AppColors.staffBadgeOrangeFill,
          text: AppColors.staffBadgeOrangeText,
          dot: AppColors.staffBadgeOrangeText,
        ),
      'ready_for_delivery' => (
          fill: AppColors.staffOkFill,
          text: AppColors.staffOkText,
          dot: AppColors.staffOkText,
        ),
      'delivered' => (
          fill: AppColors.staffBlueChipFill,
          text: AppColors.staffBlueChipText,
          dot: AppColors.staffBlueChipText,
        ),
      _ => (
          fill: AppColors.staffQuiet,
          text: AppColors.staffLabel,
          dot: AppColors.staffPlaceholderIcon,
        ),
    };

/// شريحة عدد الصور في الهيدر.
class _PhotoCountChip extends StatelessWidget {
  const _PhotoCountChip({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: AppColors.staffQuiet,
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _photosChipAr(count),
            style: StaffText.of(context).s(11.5, FontWeight.w600, AppColors.staffLabel),
          ),
          const SizedBox(width: 5),
          const Icon(
            Icons.photo_library_outlined,
            size: 13,
            color: AppColors.staffLabel,
          ),
        ],
      ),
    );
  }
}

/// «٣ صور» / «صورتين» / «صورة واحدة» / «مفيش صور».
String _photosChipAr(int count) => switch (count) {
      0 => 'مفيش صور',
      1 => 'صورة واحدة',
      2 => 'صورتين',
      _ => '${formatNumberAr(count)} صور',
    };
