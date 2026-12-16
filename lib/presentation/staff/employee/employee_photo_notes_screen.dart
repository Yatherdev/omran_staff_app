// =============================================================================
// «الدبابيس على الصور» + شيت «دبوس جديد» — شاشة الموظف (خطوة ٦ في برومبت التصميم)
//
// مكان الملف في المستودع:
//   lib/presentation/staff/employee/employee_photo_notes_screen.dart
//   (بيستبدل الشاشة القديمة اللي كانت بتقرا العمود photo.annotations)
//
// بيعتمد على اللي موجود في المستودع (مش بيعيد بناءه):
//   AppColors (theme/colors.dart) · AppSpacing (theme/spacing.dart)
//   StaffText (theme/staff_type.dart) · StaffMetrics (staff/staff_metrics.dart)
//   StaffScaffold / StaffBody / StaffIconButton (staff/staff_scaffold.dart)
//   StaffCard (staff/staff_data_display.dart)
//   StaffLoadingTable / StaffEmptyState / StaffErrorState / StaffOfflineStrip
//     (staff/staff_feedback.dart)
//   StaffButton / StaffButtonKind (staff/staff_controls.dart)
//   staffShowSheet (staff/staff_overlays.dart)
//   staffToast / StaffToastKind / staffErrorMessage (staff/staff_toast.dart)
//   staffSignedUrlProvider / staffPhotoKey (staff/staff_photo_gallery.dart)
//   authStateProvider (data/auth_repository.dart) · staffDbTickProvider (staff/staff_realtime.dart)
//   formatNumberAr / formatDateAr / formatTimeAr / formatCountAr (core/formatters.dart)
//   requestStatusAr (staff/staff_labels.dart) · AppImage (widgets/app_image.dart)
//
// ملحوظة واحدة قبل التشغيل: الشاشة بتستخدم توكِنز §2 اللي بتتضاف مرة واحدة في
// colors.dart في خطوة ٣. لو لسه مش موجودة، ضيف التلاتة دول وبس:
//   static const Color staffCta = Color(0xFFC46A34);
//   static const Color staffBadgeOrangeFill = Color(0xFFFBEDE1);
//   static const Color staffBadgeOrangeText = Color(0xFFB0511F);
// =============================================================================

import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/formatters.dart';
import '../../../data/auth_repository.dart';
import '../../../core/theme/theme.dart';
import '../../../core/theme/theme.dart';
import '../../widgets/app_image.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_labels.dart';
import '../staff_metrics.dart';
import '../staff_overlays.dart';
import '../staff_photo_gallery.dart';
import '../staff_realtime.dart';
import '../staff_scaffold.dart';
import '../staff_toast.dart';

// ---------------------------------------------------------------------------
// ١) البيانات — صورة الوحدة ودبابيسها (§6 و §12.5)
// ---------------------------------------------------------------------------

/// دبوس واحد على صورة الوحدة. الإحداثيات نسبية ٠..١ مش بكسل (§6.2).
class UnitPin {
  const UnitPin({
    required this.id,
    required this.x,
    required this.y,
    required this.text,
    required this.authorName,
    required this.createdAt,
    required this.sent,
    this.reply,
  });

  final String id;
  final double x;
  final double y;
  final String text;
  final String authorName;
  final DateTime? createdAt;

  /// الدبوس اللي اتبعت للعميل (فيه sent_at).
  final bool sent;

  /// رد العميل لو موجود — بيتعرض تحت الملاحظة.
  final String? reply;
}

/// صورة من صور الوحدة + دبابيسها بترتيب الإضافة (الأقدم الأول).
class UnitPhoto {
  const UnitPhoto({
    required this.id,
    required this.path,
    required this.kind,
    this.note,
    this.pins = const [],
  });

  final String id;
  final String path;
  final String kind;
  final String? note;
  final List<UnitPin> pins;

  List<UnitPin> get unsentPins => [
        for (final pin in pins)
          if (!pin.sent) pin,
      ];
}

/// اللي الشاشة محتاجاه: اسم الوحدة، حالة الطلب، وصورها بدبابيسها.
class UnitPinsData {
  const UnitPinsData({
    required this.unitName,
    required this.status,
    required this.photos,
  });

  final String unitName;
  final String status;
  final List<UnitPhoto> photos;

  /// كل الدبابيس اللي لسه ما اتبعتتش للعميل في الوحدة كلها (§6.6).
  List<UnitPin> get allUnsentPins => [
        for (final photo in photos) ...photo.unsentPins,
      ];

  List<UnitPhoto> get photosWithUnsentPins => [
        for (final photo in photos)
          if (photo.unsentPins.isNotEmpty) photo,
      ];
}

/// مفتاح البروفايدر: `orderId|roomId` — نفس أسلوب [staffPhotoKey].
String unitPinsKey(String orderId, String roomId) => '$orderId|$roomId';

/// وقت الدبوس بييجي نص: مرة ISO ومعاها Z ومرة من غيرها.
/// بنجرب الشكلين، ولو الاتنين فشلوا بنرجّع null عشان نعرض «—» (§12.7.3).
DateTime? _parsePinTime(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final direct = DateTime.tryParse(raw);
  final parsed = direct ?? DateTime.tryParse(raw.replaceFirst(' ', 'T'));
  return parsed?.toLocal();
}

/// دبابيس الوحدة: قراءة واحدة من `request_photo_annotations` + استعلام واحد
/// لأسماء الكتّاب. الشاشة مبتحاولش تقرا العمود annotations خالص (§6.2).
///
/// TODO(repo §12.1): البروفايدر ده مكانه employee_repository.dart — اتنقل هناك
/// مع باقي بروفايدرات الموظف.
final unitPinsProvider =
    FutureProvider.family<UnitPinsData, String>((ref, unitKey) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);

  final sep = unitKey.indexOf('|');
  final orderId = unitKey.substring(0, sep);
  final roomId = unitKey.substring(sep + 1);
  final client = Supabase.instance.client;
  const wait = Duration(seconds: 20);

  // (أ) وحدات الطلب — عشان نعرف اسم الوحدة وترتيبها.
  final roomRows = await client
      .from('request_rooms')
      .select('id, category_id, sort')
      .eq('request_id', orderId)
      .order('sort')
      .timeout(wait) as List;

  // (ب) الطلب: حالته (شارة الهيدر) وصنفه (لو الطلب نفسه من غير وحدات).
  final request = await client
      .from('requests')
      .select('status, category_id')
      .eq('id', orderId)
      .maybeSingle()
      .timeout(wait);
  final status = (request?['status'] as String?) ?? '';
  final requestCategoryId = request?['category_id'] as String?;

  // الوحدة المطلوبة. لو الشاشة اتفتحت من غير وحدة بناخد أول وحدة،
  // ولو الطلب نفسه من غير وحدات فالطلب كله وحدة واحدة (§5.3).
  var unitId = roomId;
  if (unitId.isEmpty && roomRows.isNotEmpty) {
    unitId = '${(roomRows.first as Map)['id']}';
  }

  String? categoryId;
  var isFirstUnit = roomRows.isEmpty;
  for (var i = 0; i < roomRows.length; i++) {
    final row = roomRows[i] as Map;
    if ('${row['id']}' == unitId) {
      isFirstUnit = i == 0;
      categoryId = row['category_id'] as String?;
    }
  }
  categoryId ??= requestCategoryId;

  // (ج) اسم الوحدة.
  var unitName = '';
  if (categoryId != null) {
    final category = await client
        .from('categories')
        .select('name_ar')
        .eq('id', categoryId)
        .maybeSingle()
        .timeout(wait);
    unitName = (category?['name_ar'] as String?)?.trim() ?? '';
  }

  // (د) صور الوحدة — من غير عمود annotations (§7.4).
  final photoRows = await client
      .from('request_photos')
      .select('id, storage_path, kind, note, sort, created_at, room_id')
      .eq('request_id', orderId)
      .order('sort')
      .order('created_at')
      .timeout(wait) as List;

  // (هـ) الدبابيس — الطريق الوحيد المسموح للقراءة.
  final pinPayload = await client.rpc(
    'request_photo_annotations',
    params: {'p_request_id': orderId},
  ).timeout(wait);

  final annotationsByPhoto = <String, List<Map<String, dynamic>>>{};
  for (final item in (pinPayload as List? ?? const [])) {
    final row = Map<String, dynamic>.from(item as Map);
    final photoId = '${row['photo_id']}';
    final list = row['annotations'] as List? ?? const [];
    annotationsByPhoto[photoId] = [
      for (final annotation in list) Map<String, dynamic>.from(annotation as Map),
    ];
  }

  // (و) أسماء الكتّاب — استعلام واحد لكل الدبابيس.
  final authorIds = <String>{};
  for (final list in annotationsByPhoto.values) {
    for (final annotation in list) {
      final id = '${annotation['created_by'] ?? ''}';
      if (id.isNotEmpty) authorIds.add(id);
    }
  }
  final authorNames = <String, String>{};
  if (authorIds.isNotEmpty) {
    final profiles = await client
        .from('profiles')
        .select('id, full_name')
        .inFilter('id', authorIds.toList())
        .timeout(wait) as List;
    for (final profile in profiles) {
      final row = profile as Map;
      authorNames['${row['id']}'] = (row['full_name'] as String?)?.trim() ?? '';
    }
  }

  // (ز) التركيب: صور الوحدة، والدبابيس جوّاها بترتيب المصفوفة.
  final photos = <UnitPhoto>[];
  for (final photoRow in photoRows) {
    final row = photoRow as Map;
    final photoRoomId = row['room_id'] as String?;
    // الصور اللي من غير وحدة بتنزل على الوحدة الأولى (§5.5).
    final belongsToUnit =
        photoRoomId == unitId || (photoRoomId == null && isFirstUnit);
    if (!belongsToUnit) continue;

    final photoId = '${row['id']}';
    final annotations = annotationsByPhoto[photoId] ?? const [];
    final pins = <UnitPin>[];
    for (final annotation in annotations) {
      final x = double.tryParse('${annotation['x']}') ?? 0.0;
      final y = double.tryParse('${annotation['y']}') ?? 0.0;
      pins.add(UnitPin(
        id: '${annotation['id']}',
        x: x.clamp(0.0, 1.0).toDouble(),
        y: y.clamp(0.0, 1.0).toDouble(),
        text: (annotation['text'] as String?)?.trim() ?? '',
        authorName: authorNames['${annotation['created_by']}'] ?? '',
        createdAt: _parsePinTime(annotation['created_at'] as String?),
        sent: (annotation['sent_at'] as String?)?.isNotEmpty ?? false,
        reply: (annotation['reply'] as String?)?.trim(),
      ));
    }

    photos.add(UnitPhoto(
      id: photoId,
      path: (row['storage_path'] as String?) ?? '',
      kind: (row['kind'] as String?) ?? '',
      note: row['note'] as String?,
      pins: pins,
    ));
  }

  return UnitPinsData(unitName: unitName, status: status, photos: photos);
});

// ---------------------------------------------------------------------------
// ٢) ويدجت مشترك
// ---------------------------------------------------------------------------

/// دبوس مرقّم على الصورة: دايرة ٢٨، خلفية cameraSurface ٩٢٪، حلقة ٢ staffCard.
///
/// TODO(repo §12.6): مكانه employee_units_widgets.dart مع باقي الويدجتس المشتركة.
class PinDot extends StatelessWidget {
  const PinDot({super.key, required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.cameraSurface.withValues(alpha: 0.92),
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.staffCard, width: 2),
      ),
      child: Text(
        formatCountAr(number),
        style: StaffText.of(context).s(11, FontWeight.w700, AppColors.staffOnAccent),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// ٣) الشاشة
// ---------------------------------------------------------------------------

/// «الدبابيس على الصور»: صورة الوحدة وعليها دبابيس مرقّمة، قايمة الملاحظات
/// تحت الصورة، وزرار واحد بيبعت ملاحظات الوحدة للعميل (§12.3).
class EmployeePhotoNotesScreen extends ConsumerStatefulWidget {
  const EmployeePhotoNotesScreen({
    super.key,
    required this.orderId,
    this.roomId,
  });

  /// الطلب (requests.id).
  final String orderId;

  /// الوحدة (request_rooms.id). لو مش متبعتة بنعرض أول وحدة في الطلب.
  final String? roomId;

  @override
  ConsumerState<EmployeePhotoNotesScreen> createState() =>
      _EmployeePhotoNotesScreenState();
}

class _EmployeePhotoNotesScreenState
    extends ConsumerState<EmployeePhotoNotesScreen> {
  int _photoIndex = 0;

  /// الموظف داس «أضف دبوس +» ومستني الضغطة على الصورة.
  bool _placing = false;

  /// فيه كتابة شغالة (حفظ دبوس / إرسال) — بتمنع الضغط المكرر.
  bool _busy = false;

  /// آخر كتابة فشلت — بيتعرض في StaffOfflineStrip تحت الهيدر (§14).
  String? _failedText;

  /// مفتاح الرسالة: بيتولد مرة ويتبعت زي ما هو لو الإرسال فشل في النص (§6.6).
  String? _clientMsgId;

  String get _providerKey =>
      unitPinsKey(widget.orderId, widget.roomId ?? '');

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(unitPinsProvider(_providerKey));
    final data = async.valueOrNull;

    final children = <Widget>[
      _PinsHeader(
        unitName: (data == null || data.unitName.isEmpty) ? '—' : data.unitName,
        status: data?.status ?? '',
        photoCount: data?.photos.length,
        onBack: () => Navigator.of(context).maybePop(),
      ),
      if (_failedText != null) StaffOfflineStrip(text: _failedText!),
    ];

    if (data == null && async.isLoading) {
      // نفس هندسة الشاشة وقت التحميل — مفيش spinner في نص صفحة فاضية (§14).
      children.add(const StaffLoadingTable(rows: 4));
    } else if (data == null) {
      children.add(StaffErrorState(
        message: 'حصل خطأ في تحميل صور الوحدة',
        onRetry: () => ref.invalidate(unitPinsProvider(_providerKey)),
      ));
    } else if (data.photos.isEmpty) {
      children.add(const StaffEmptyState(
        title: 'مفيش صور للوحدة دي',
        message: 'لما تترفع صور الوحدة، هتقدر تحدد عليها الدبابيس.',
        icon: Icons.photo_outlined,
      ));
    } else {
      final index = _photoIndex < data.photos.length ? _photoIndex : 0;
      final photo = data.photos[index];
      children.add(_photoCard(photo));
      if (data.photos.length > 1) children.add(_photoStrip(data, index));
      children.add(_notesCard(photo));
      children.add(_sendButton(data));
    }

    return StaffScaffold(body: StaffBody(children: children));
  }

  // ---- الصورة والدبابيس -------------------------------------------------

  Widget _photoCard(UnitPhoto photo) {
    final url = ref.watch(
      staffSignedUrlProvider(staffPhotoKey('request-media', photo.path)),
    );
    return StaffCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(StaffMetrics.radiusPhoto),
        child: url.when(
          data: (signedUrl) => _PhotoWithPins(
            url: signedUrl,
            pins: photo.pins,
            placing: _placing,
            onAddPin: _startPlacing,
            onTapPoint: (x, y) => _openNewPinSheet(photo, x, y),
          ),
          loading: () => const SizedBox(
            height: 220,
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          ),
          error: (_, __) => const SizedBox(
            height: 220,
            child: Center(
              child: Icon(Icons.broken_image_outlined,
                  color: AppColors.staffPlaceholderIcon),
            ),
          ),
        ),
      ),
    );
  }

  void _startPlacing() {
    if (_busy || _placing) return;
    setState(() => _placing = true);
  }

  /// شريط المصغّرات — بيظهر لما الوحدة فيها أكتر من صورة (§12.3.1).
  Widget _photoStrip(UnitPinsData data, int activeIndex) {
    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: data.photos.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) => _PhotoThumb(
          path: data.photos[i].path,
          active: i == activeIndex,
          onTap: () => setState(() => _photoIndex = i),
        ),
      ),
    );
  }

  // ---- قايمة الملاحظات --------------------------------------------------

  Widget _notesCard(UnitPhoto photo) {
    return StaffCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 14, 12),
            child: Row(
              children: [
                Text('ملاحظات على الصورة', style: StaffText.of(context).cardTitle),
                const Spacer(),
                _InternalNotesChip(count: photo.pins.length),
              ],
            ),
          ),
          Container(height: 1, color: AppColors.staffHairline),
          if (photo.pins.isEmpty)
            const StaffEmptyState(
              title: 'مفيش ملاحظات على الصورة دي',
              message: 'اضغط «أضف دبوس +» على الصورة عشان تحدد أول ملاحظة.',
              icon: Icons.push_pin_outlined,
            )
          else
            for (var i = 0; i < photo.pins.length; i++)
              _PinRow(
                number: i + 1,
                pin: photo.pins[i],
                isLast: i == photo.pins.length - 1,
              ),
        ],
      ),
    );
  }

  // ---- زرار الإرسال -----------------------------------------------------

  Widget _sendButton(UnitPinsData data) {
    final enabled = data.allUnsentPins.isNotEmpty && !_busy;
    final color = enabled ? AppColors.staffOnAccent : AppColors.staffPlaceholderIcon;
    return SizedBox(
      height: StaffMetrics.buttonHeight,
      child: Material(
        color: enabled ? AppColors.cameraSurface : AppColors.staffQuiet,
        borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
        child: InkWell(
          onTap: enabled ? () => _sendNotes(data) : null,
          borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  'ابعت الملاحظات للعميل',
                  style: StaffText.of(context).s(13, FontWeight.w700, color),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.send, size: 17, color: color),
            ],
          ),
        ),
      ),
    );
  }

  // ---- شيت «دبوس جديد» --------------------------------------------------

  Future<void> _openNewPinSheet(UnitPhoto photo, double x, double y) async {
    final controller = TextEditingController();
    final saved = await staffShowSheet<bool>(
      context,
      title: 'دبوس جديد',
      onClose: () => Navigator.of(context).maybePop(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // مكان الدبوس — للقراءة بس، ومبنعرضش إحداثيات خام (§12.4).
          Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.staffQuiet,
              borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
            ),
            child: Row(
              children: [
                const Icon(Icons.place_outlined,
                    size: 16, color: AppColors.staffQuietText),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'تم تحديد المكان على الصورة',
                    style: StaffText.of(context).cardBody,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(2, 0, 2, 4),
            child: Text(
              'الملاحظة',
              style: StaffText.of(context).s(11, FontWeight.w600, AppColors.staffLabel),
            ),
          ),
          TextField(
            controller: controller,
            autofocus: true,
            maxLines: 3,
            textAlign: TextAlign.start,
            style: StaffText.of(context).cardBody,
            decoration: InputDecoration(
              hintText: 'مثال: الدهان محتاج طبقة تانية',
              filled: true,
              fillColor: AppColors.staffQuiet,
              contentPadding: const EdgeInsets.all(12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
                borderSide: const BorderSide(color: AppColors.staffInputBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
                borderSide: const BorderSide(color: AppColors.staffInputBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
                borderSide:
                    const BorderSide(color: AppColors.primary, width: 1.5),
              ),
            ),
          ),
        ],
      ),
      actions: [
        StaffButton(
          label: 'إلغاء',
          kind: StaffButtonKind.secondary,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        // «حفظ الدبوس» مقفول طول ما الخانة فاضية.
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) => StaffButton(
            label: 'حفظ الدبوس',
            onPressed: value.text.trim().isEmpty
                ? null
                : () => Navigator.of(context).pop(true),
          ),
        ),
      ],
    );

    if (saved != true) {
      // إلغاء: بنرمي النقطة ونخرج من وضع التحديد (§12.4).
      if (mounted) setState(() => _placing = false);
      return;
    }
    await _savePin(photo, x, y, controller.text.trim());
  }

  Future<void> _savePin(
      UnitPhoto photo, double x, double y, String text) async {
    setState(() {
      _busy = true;
      _failedText = null;
    });
    try {
      await Supabase.instance.client.rpc('add_photo_annotation', params: {
        'p_photo_id': photo.id,
        'p_x': x,
        'p_y': y,
        'p_text': text,
      }).timeout(const Duration(seconds: 20));
      ref.invalidate(unitPinsProvider(_providerKey));
      if (mounted) {
        staffToast(context, 'اتضافت الملاحظة', kind: StaffToastKind.ok);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _failedText = staffErrorMessage(e));
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _placing = false;
        });
      }
    }
  }

  // ---- إرسال ملاحظات الوحدة للعميل (§6.6) -------------------------------

  Future<void> _sendNotes(UnitPinsData data) async {
    final unsent = data.allUnsentPins;
    if (unsent.isEmpty || _busy) return;

    // مفتاح واحد لكل محاولة: لو الإرسال فشل بعد ما الرسالة طلعت، الضغطة
    // التانية بتستخدم نفس المفتاح فالرسالة مش بتتكرر.
    _clientMsgId ??= _newClientMsgId();
    final clientMsgId = _clientMsgId!;

    setState(() {
      _busy = true;
      _failedText = null;
    });

    final client = Supabase.instance.client;
    const wait = Duration(seconds: 20);
    try {
      // ١) المحادثة.
      final conversationId = await client.rpc(
        'ensure_request_conversation',
        params: {'p_request_id': widget.orderId},
      ).timeout(wait);

      // ٢) رسالة واحدة للوحدة كلها، سطر لكل دبوس لسه ما اتبعتش.
      final unitName = data.unitName.isEmpty ? '—' : data.unitName;
      final body = StringBuffer('ملاحظات على صور «$unitName»:');
      for (var i = 0; i < unsent.length; i++) {
        body.write('\n${formatNumberAr(i + 1)}. ${unsent[i].text}');
      }

      await client.rpc('send_chat_message', params: {
        'p_conversation_id': conversationId,
        'p_body': body.toString(),
        'p_kind': 'text',
        'p_media_path': null,
        'p_client_msg_id': clientMsgId,
        'p_internal': false,
      }).timeout(wait);

      // ٣) تعليم دبابيس كل صورة فيها دبابيس لسه ما اتبعتتش.
      for (final photo in data.photosWithUnsentPins) {
        await client.rpc('send_photo_annotations', params: {
          'p_photo_id': photo.id,
        }).timeout(wait);
      }

      _clientMsgId = null;
      ref.invalidate(unitPinsProvider(_providerKey));
      if (mounted) {
        staffToast(context, 'اتبعتت الملاحظات للعميل', kind: StaffToastKind.ok);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _failedText = staffErrorMessage(e));
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// uuid v4 بسيط من غير أي حزمة زيادة (p_client_msg_id في send_chat_message).
  String _newClientMsgId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex =
        bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}

// ---------------------------------------------------------------------------
// ٤) أجزاء الشاشة
// ---------------------------------------------------------------------------

/// هيدر فاتح: رجوع + اسم الوحدة + شارة الحالة + شارة عدد الصور (§12.3).
class _PinsHeader extends StatelessWidget {
  const _PinsHeader({
    required this.unitName,
    required this.status,
    required this.photoCount,
    required this.onBack,
  });

  final String unitName;
  final String status;
  final int? photoCount;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        StaffIconButton(
          icon: Icons.chevron_right,
          onTap: onBack,
          color: AppColors.heading,
          fill: AppColors.staffCard,
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            unitName,
            style: StaffText.of(context).s(17, FontWeight.w700, AppColors.heading),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 10),
        _StatusBadge(status: status),
        const Spacer(),
        if (photoCount != null) _PhotoCountChip(count: photoCount!),
      ],
    );
  }
}

/// شارة حالة الطلب — نفس توزيع §9.4، والدبوس البرتقالي في آخر الشارة.
///
/// TODO(repo §12.6): بتتحول لـ OrderStatusBadge في employee_units_widgets.dart.
class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (fill, textColor, dotColor) = switch (status) {
      'submitted' || 'in_review' || 'in_production' => (
          AppColors.staffBadgeOrangeFill,
          AppColors.staffBadgeOrangeText,
          AppColors.staffCta,
        ),
      'awaiting_customer' ||
      'quoted' ||
      'negotiating' ||
      'verification_requested' =>
        (AppColors.staffAmberFill, AppColors.staffAmberText, AppColors.staffAmberText),
      'awaiting_contract' || 'contracted' || 'ready_for_delivery' =>
        (AppColors.staffOkFill, AppColors.staffOkText, AppColors.staffOkText),
      'delivered' =>
        (AppColors.staffBlueChipFill, AppColors.staffBlueChipText, AppColors.staffBlueChipText),
      _ => (AppColors.staffQuiet, AppColors.staffLabel, AppColors.staffPlaceholderIcon),
    };
    // «قيد المعاينة» على شاشة الدبابيس مش «قيد المراجعة» (§12.3).
    final label = status == 'in_review' ? 'قيد المعاينة' : requestStatusAr(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: StaffText.of(context).s(11, FontWeight.w600, textColor),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(width: 6),
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
        ],
      ),
    );
  }
}

/// شارة «٤ صور» في الطرف المقابل للهيدر.
class _PhotoCountChip extends StatelessWidget {
  const _PhotoCountChip({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.staffCard,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.staffBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.image_outlined, size: 14, color: AppColors.staffLabel),
          const SizedBox(width: 4),
          Text(
            '${formatCountAr(count)} صور',
            style: StaffText.of(context).s(11, FontWeight.w600, AppColors.staffLabel),
            maxLines: 1,
          ),
        ],
      ),
    );
  }
}

/// الصورة نفسها + الدبابيس فوقيها + زرار «أضف دبوس +».
class _PhotoWithPins extends StatefulWidget {
  const _PhotoWithPins({
    required this.url,
    required this.pins,
    required this.placing,
    required this.onAddPin,
    required this.onTapPoint,
  });

  final String url;
  final List<UnitPin> pins;
  final bool placing;
  final VoidCallback onAddPin;
  final void Function(double x, double y) onTapPoint;

  @override
  State<_PhotoWithPins> createState() => _PhotoWithPinsState();
}

class _PhotoWithPinsState extends State<_PhotoWithPins> {
  /// نسبة الصورة الأصلية — ٤:٣ لحد ما الصورة تحمّل (§12.3.1).
  double _aspect = 4 / 3;
  ImageStream? _stream;
  late final ImageStreamListener _listener;

  @override
  void initState() {
    super.initState();
    _listener = ImageStreamListener(
      (info, _) {
        final ratio = info.image.width / info.image.height;
        if (mounted && ratio > 0 && (ratio - _aspect).abs() > 0.001) {
          setState(() => _aspect = ratio);
        }
      },
      onError: (_, __) {},
    );
    _resolve();
  }

  void _resolve() {
    final stream =
        CachedNetworkImageProvider(widget.url).resolve(const ImageConfiguration());
    _stream = stream;
    stream.addListener(_listener);
  }

  @override
  void didUpdateWidget(covariant _PhotoWithPins oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _stream?.removeListener(_listener);
      _aspect = 4 / 3;
      _resolve();
    }
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: _aspect,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return GestureDetector(
            // بره وضع التحديد الضغطة على الصورة مبتعملش حاجة (§12.3.1).
            behavior: HitTestBehavior.opaque,
            onTapDown: widget.placing
                ? (details) {
                    final x = (details.localPosition.dx / constraints.maxWidth)
                        .clamp(0.0, 1.0)
                        .toDouble();
                    final y = (details.localPosition.dy / constraints.maxHeight)
                        .clamp(0.0, 1.0)
                        .toDouble();
                    widget.onTapPoint(x, y);
                  }
                : null,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AppImage(url: widget.url, fit: BoxFit.cover),
                // الدبابيس: AlignmentDirectional عشان تنعكس مع RTL صح.
                Positioned.fill(
                  child: IgnorePointer(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        for (var i = 0; i < widget.pins.length; i++)
                          Align(
                            alignment: AlignmentDirectional(
                              widget.pins[i].x * 2 - 1,
                              widget.pins[i].y * 2 - 1,
                            ),
                            child: PinDot(number: i + 1),
                          ),
                      ],
                    ),
                  ),
                ),
                if (widget.placing)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius:
                              BorderRadius.circular(StaffMetrics.radiusPhoto),
                          border: Border.all(color: AppColors.staffCta, width: 2),
                        ),
                      ),
                    ),
                  ),
                PositionedDirectional(
                  end: 12,
                  bottom: 12,
                  child: _AddPinPill(
                    placing: widget.placing,
                    onTap: widget.onAddPin,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// الزرار البرتقالي اللي على الصورة: «أضف دبوس +» / «اضغط على الصورة».
class _AddPinPill extends StatelessWidget {
  const _AddPinPill({required this.placing, required this.onTap});

  final bool placing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.staffCta,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                placing ? 'اضغط على الصورة' : 'أضف دبوس',
                style: StaffText.of(context).s(12, FontWeight.w700, AppColors.white),
                maxLines: 1,
              ),
              if (!placing) ...[
                const SizedBox(width: 4),
                const Icon(Icons.add, size: 14, color: AppColors.white),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// مصغّرة صورة في شريط التبديل بين صور الوحدة.
class _PhotoThumb extends ConsumerWidget {
  const _PhotoThumb({
    required this.path,
    required this.active,
    required this.onTap,
  });

  final String path;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(
      staffSignedUrlProvider(staffPhotoKey('request-media', path)),
    );
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(StaffMetrics.radiusChip),
          border: Border.all(
            color: active ? AppColors.primary : AppColors.staffBorder,
            width: active ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: url.when(
          data: (signedUrl) => AppImage(url: signedUrl, memCacheWidth: 160),
          loading: () => const ColoredBox(color: AppColors.staffQuiet),
          error: (_, __) => const Icon(
            Icons.broken_image_outlined,
            size: 16,
            color: AppColors.staffPlaceholderIcon,
          ),
        ),
      ),
    );
  }
}

/// شارة «<n> ملاحظة داخلية» في هيدر كارت الملاحظات.
class _InternalNotesChip extends StatelessWidget {
  const _InternalNotesChip({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.staffQuiet,
        borderRadius: BorderRadius.circular(StaffMetrics.radiusChip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.lock_outline, size: 12, color: AppColors.staffLabel),
          const SizedBox(width: 4),
          Text(
            '${formatCountAr(count)} ملاحظة داخلية',
            style: StaffText.of(context).s(11, FontWeight.w600, AppColors.staffLabel),
            maxLines: 1,
          ),
        ],
      ),
    );
  }
}

/// سطر دبوس واحد في القايمة: الرقم + الملاحظة + الكاتب + الوقت.
class _PinRow extends StatelessWidget {
  const _PinRow({
    required this.number,
    required this.pin,
    required this.isLast,
  });

  final int number;
  final UnitPin pin;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final reply = pin.reply ?? '';
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 14, 10),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(
                bottom: BorderSide(color: AppColors.staffHairline),
              ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 20,
            height: 20,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: Text(
              formatCountAr(number),
              style: StaffText.of(context).s(11, FontWeight.w700, AppColors.staffOnAccent),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pin.text.isEmpty ? '—' : pin.text,
                  style: StaffText.of(context).s(12.5, FontWeight.w400,
                      AppColors.staffBodyStrong,
                      height: 1.6),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    if (pin.authorName.isNotEmpty)
                      Flexible(
                        child: Text(
                          pin.authorName,
                          style: StaffText.of(context).s(
                              10.5, FontWeight.w400, AppColors.staffQuietText),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    if (pin.sent) ...[
                      if (pin.authorName.isNotEmpty) const SizedBox(width: 6),
                      Text(
                        'اتبعتت',
                        style: StaffText.of(context).s(
                            10.5, FontWeight.w600, AppColors.staffOkText),
                      ),
                    ],
                  ],
                ),
                if (reply.isNotEmpty)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(top: 2),
                    child: Text('رد العميل: $reply', style: StaffText.of(context).noteGreen),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _pinTimeText(pin.createdAt),
            style: StaffText.of(context).s(11.5, FontWeight.w400, AppColors.staffQuietText),
          ),
        ],
      ),
    );
  }
}

/// وقت الدبوس: الساعة لو النهارده، والتاريخ لو يوم تاني، و«—» لو مش مقروء.
String _pinTimeText(DateTime? at) {
  if (at == null) return '—';
  final now = DateTime.now();
  final isToday =
      at.year == now.year && at.month == now.month && at.day == now.day;
  final iso = at.toIso8601String();
  return isToday ? formatTimeAr(iso) : formatDateAr(iso);
}
