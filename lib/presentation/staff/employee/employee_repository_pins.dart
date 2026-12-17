part of 'employee_repository.dart';

// ---------------------------------------------------------------------------
// Photo pins — moved out of employee_photo_notes_screen.
// ---------------------------------------------------------------------------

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
