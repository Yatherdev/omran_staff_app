part of 'employee_repository.dart';

// ---------------------------------------------------------------------------
// Unit page data — moved out of employee_unit_screen.
// ---------------------------------------------------------------------------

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
final employeeUnitProvider =
    FutureProvider.family<EmployeeUnit, UnitRef>((ref, unitRef) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final client = Supabase.instance.client;
  const wait = Duration(seconds: 20);

  // ١) وحدات الطلب — منها اسم الوحدة وملاحظاتها.
  // الوحدات من الدالة المحمية: staff_note_ar مش متاح للقراءة من الجدول.
  final roomRows = await client
      .rpc('staff_unit_rooms', params: {'p_request_id': unitRef.orderId})
      .timeout(wait) as List;

  Map<String, dynamic>? room;
  var firstRoomId = '';
  for (final row in roomRows) {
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
    final quoteRows = await client
        .from('quotes')
        .select('current_version_id')
        .eq('request_id', unitRef.orderId)
        .order('created_at')
        .timeout(wait);
    final versionIds = [
      for (final q in quoteRows as List)
        if ((q as Map)['current_version_id'] != null)
          (q as Map)['current_version_id'] as String,
    ];
    if (versionIds.isNotEmpty) {
      final itemRows = await client
          .from('quote_items')
          .select('room_id, line_total')
          .inFilter('version_id', versionIds)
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


/// مواصفات الوحدة زي ما هي مخزنة في `requests.rooms` — نفس الشكل اللي
/// `staff_update_unit` بتقراه وترجّعه.
class UnitSpecs {
  const UnitSpecs({
    required this.name,
    required this.fields,
    required this.notes,
    required this.staffNote,
    required this.placeReady,
  });

  final String name;

  /// مفتاح الحقل → {label, value_cm, source}
  final Map<String, dynamic> fields;
  final String notes;
  final String staffNote;
  final String placeReady;

  bool get isEmpty => fields.isEmpty && notes.isEmpty && staffNote.isEmpty;
}

/// الوحدة (request_rooms) + مواصفاتها من requests.rooms.
///
/// الدالة في القاعدة بتحدد مكان الوحدة بالمفتاح لو موجود، وإلا بترتيب صف
/// الوحدة. نفس المنطق هنا عشان الشاشة تعرض اللي هيتعدّل بالظبط.
final unitSpecsProvider =
    FutureProvider.family<UnitSpecs, UnitRef>((ref, unitRef) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final client = Supabase.instance.client;

  final roomRows = await client
      .from('request_rooms')
      .select('id, sort, room_key, notes_ar, staff_note_ar, place_ready')
      .eq('id', unitRef.unitId)
      .eq('request_id', unitRef.orderId)
      .limit(1).timeout(const Duration(seconds: 20));
  final room = (roomRows as List).isEmpty
      ? const <String, dynamic>{}
      : Map<String, dynamic>.from(roomRows.first as Map);

  final reqRows = await client
      .from('requests')
      .select('rooms')
      .eq('id', unitRef.orderId)
      .limit(1).timeout(const Duration(seconds: 20));
  final rooms = (reqRows as List).isEmpty
      ? const <dynamic>[]
      : ((reqRows.first as Map)['rooms'] as List? ?? const []);

  Map<String, dynamic> picked = const {};
  final key = (room['room_key'] ?? '').toString().trim();
  if (key.isNotEmpty) {
    for (final r in rooms) {
      if ((r as Map)['room_key']?.toString().trim() == key) {
        picked = Map<String, dynamic>.from(r);
        break;
      }
    }
  }
  if (picked.isEmpty) {
    final sort = (room['sort'] as num?)?.toInt();
    if (sort != null && sort >= 0 && sort < rooms.length) {
      picked = Map<String, dynamic>.from(rooms[sort] as Map);
    }
  }

  return UnitSpecs(
    name: (picked['name_ar'] ?? room['room_key'] ?? '').toString(),
    fields: Map<String, dynamic>.from(
        (picked['fields'] as Map?) ?? const <String, dynamic>{}),
    notes: (room['notes_ar'] ?? picked['notes'] ?? '').toString(),
    staffNote: (room['staff_note_ar'] ?? '').toString(),
    placeReady: (room['place_ready'] ?? '').toString(),
  );
});

/// تعديل مواصفات وحدة عبر `staff_update_unit`.
/// الأخطاء بترجع من القاعدة بأكواد (forbidden, bad_measurement, ...)
/// و`staffErrorMessage` بيترجمها لعربي.
Future<void> staffUpdateUnit({
  required String orderId,
  required String unitId,
  required Map<String, dynamic> fields,
  String? notes,
  String? staffNote,
}) async {
  final specs = <String, dynamic>{
    'fields': {
      for (final entry in fields.entries)
        entry.key: {'value_cm': entry.value},
    },
    if (notes != null) 'notes': notes,
    if (staffNote != null) 'staff_note': staffNote,
  };
  await Supabase.instance.client.rpc('staff_update_unit', params: {
    'p_request_id': orderId,
    'p_room_id': unitId,
    'p_specs': specs,
  }).timeout(const Duration(seconds: 30));
}
