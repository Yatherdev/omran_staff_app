part of 'employee_repository.dart';

// ---------------------------------------------------------------------------
// Order units (نظام الوحدات) — moved out of employee_order_detail_screen.
// ---------------------------------------------------------------------------

class OrderUnitData {
  const OrderUnitData({
    required this.id,
    required this.name,
    required this.notes,
    required this.sizeText,
    required this.materialText,
    required this.colorText,
    required this.photoPaths,
    required this.unlinkedPhotoCount,
    required this.price,
  });

  final String id;
  final String name;
  final String notes;
  final String sizeText;
  final String materialText;
  final String colorText;
  final List<String> photoPaths;

  /// صور من غير room_id اتحطت على أول وحدة (§5.5) — بنقول عددها بس.
  final int unlinkedPhotoCount;

  /// مجموع بنود عرض السعر اللي عليها room_id بتاع الوحدة دي.
  final double? price;

  int get photoCount => photoPaths.length;
}

/// كل اللي الشاشة بتحتاجه عن طلب واحد، في قراءة واحدة.
class OrderUnitsData {
  const OrderUnitsData({
    required this.orderNumber,
    required this.status,
    required this.customerName,
    required this.phone,
    required this.area,
    required this.submittedAtIso,
    required this.categoryName,
    required this.areaText,
    required this.budgetBand,
    required this.notes,
    required this.signedAtIso,
    required this.units,
    required this.photoTotal,
    required this.quoteTotal,
    required this.paid,
    this.transport = 0,
  });

  final String orderNumber;
  final String status;
  final String customerName;
  final String phone;
  final String area;
  final String? submittedAtIso;
  final String categoryName;
  final String areaText;
  final String? budgetBand;
  final String notes;
  final String? signedAtIso;
  final List<OrderUnitData> units;
  final int photoTotal;
  final double? quoteTotal;

  /// مصاريف النقل من نسخة العرض الحالية — بتظهر بسطر لوحدها في الفلوس.
  final double transport;
  final double paid;
}

String _nestedString(Map row, List<String> path) {
  Object? current = row;
  for (final key in path) {
    if (current is! Map) return '';
    current = current[key];
  }
  return current is String ? current : '';
}

String _distinctJoin(Iterable<String> values) {
  final out = <String>[];
  for (final value in values) {
    final trimmed = value.trim();
    if (trimmed.isNotEmpty && !out.contains(trimmed)) out.add(trimmed);
  }
  return out.join(' · ');
}

/// نفس قراءة employeeOrderDetailProvider لكن بنظام الوحدات: كل وحدة لوحدها.
/// المكان الطبيعي للـprovider ده في employee_repository.dart — موجود هنا
/// لأن التسليم ملف واحد، وبيقرأ نفس الجداول بنفس الأسماء.
///
/// الأعمدة الجديدة اللي بتيجي مع migration 20261216000001 (ملف A):
/// request_rooms.notes_ar · request_photos.room_id ·
/// request_material_choices.room_id · quote_items.room_id.
final employeeOrderUnitsProvider =
    FutureProvider.family<OrderUnitsData, String>((ref, orderId) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final client = Supabase.instance.client;

  final rows = await Future.wait<dynamic>([
    client
        .from('requests')
        .select('id, order_number, status, category_id, area_text, notes, '
            'budget_band, submitted_at, created_at, '
            'profiles!requests_customer_id_fkey(full_name, phone, area)')
        .eq('id', orderId)
        .single()
        .timeout(const Duration(seconds: 10)),
    client
        .rpc('staff_unit_rooms', params: {'p_request_id': orderId})
        .timeout(const Duration(seconds: 10)),
    client
        .from('request_photos')
        .select('id, storage_path, kind, sort, created_at, room_id')
        .eq('request_id', orderId)
        .order('sort')
        .order('created_at')
        .timeout(const Duration(seconds: 10)),
    client
        .from('request_field_values')
        .select('field_key, label_ar, value_cm, source, sort')
        .eq('request_id', orderId)
        .order('sort')
        .timeout(const Duration(seconds: 10)),
    client
        .from('request_material_choices')
        .select('room_id, material_colors(code, name_ar, manufacturers(name))')
        .eq('request_id', orderId)
        .timeout(const Duration(seconds: 10)),
    client
        .from('order_payments')
        .select('amount_egp, state')
        .eq('request_id', orderId)
        .timeout(const Duration(seconds: 10)),
    client
        .from('order_contracts')
        .select('signed_at')
        .eq('request_id', orderId)
        .maybeSingle()
        .timeout(const Duration(seconds: 10)),
  ]);

  final request = rows[0] as Map<String, dynamic>;
  final profile = request['profiles'] as Map<String, dynamic>?;
  final roomRows = [
    for (final r in rows[1] as List) Map<String, dynamic>.from(r as Map),
  ];
  final photoRows = [
    for (final r in rows[2] as List) Map<String, dynamic>.from(r as Map),
  ];
  final fieldRows = [
    for (final r in rows[3] as List) Map<String, dynamic>.from(r as Map),
  ];
  final choiceRows = [
    for (final r in rows[4] as List) Map<String, dynamic>.from(r as Map),
  ];

  var paid = 0.0;
  for (final row in rows[5] as List) {
    final payment = row as Map;
    if (payment['state'] == 'paid') {
      paid += (payment['amount_egp'] as num?)?.toDouble() ?? 0;
    }
  }
  final contract = rows[6] as Map<String, dynamic>?;

  // عرض لكل وحدة: الإجمالي مجموع نسخ كل العروض، والبنود لكل الوحدات.
  final quoteRows = await client
      .from('quotes')
      .select('current_version_id')
      .eq('request_id', orderId)
      .timeout(const Duration(seconds: 10));
  final versionIds = [
    for (final q in quoteRows as List)
      if ((q as Map)['current_version_id'] != null)
        q['current_version_id'] as String,
  ];
  double? quoteTotal;
  var transport = 0.0;
  final priceByRoom = <String, double>{};
  if (versionIds.isNotEmpty) {
    final versions = await client
        .from('quote_versions')
        .select('total, transport')
        .inFilter('id', versionIds)
        .timeout(const Duration(seconds: 10));
    var sum = 0.0;
    for (final v in versions as List) {
      sum += ((v as Map)['total'] as num?)?.toDouble() ?? 0;
      transport += ((v as Map)['transport'] as num?)?.toDouble() ?? 0;
    }
    quoteTotal = sum > 0 ? sum : null;
    final items = await client
        .from('quote_items')
        .select('room_id, line_total')
        .inFilter('version_id', versionIds)
        .timeout(const Duration(seconds: 10));
    for (final item in items as List) {
      final line = item as Map;
      final roomId = line['room_id'] as String?;
      final amount = (line['line_total'] as num?)?.toDouble();
      if (roomId == null || amount == null) continue;
      priceByRoom[roomId] = (priceByRoom[roomId] ?? 0) + amount;
    }
  }

  List<Map<String, dynamic>> valuesOfUnit(String categoryId, bool whole) {
    if (whole) return fieldRows;
    final prefix = '$categoryId:';
    return [
      for (final value in fieldRows)
        if ('${value['field_key']}'.startsWith(prefix)) value,
    ];
  }

  String sizeTextOf(List<Map<String, dynamic>> values) {
    final parts = <String>[];
    for (final value in values) {
      final cm = (value['value_cm'] as num?)?.toDouble();
      if (cm != null) parts.add(formatNumberAr(cm));
    }
    return parts.join(' × ');
  }

  List<Map<String, dynamic>> choicesOfUnit(String roomId, bool whole) {
    if (whole) return choiceRows;
    return [
      for (final choice in choiceRows)
        if (choice['room_id'] == roomId) choice,
    ];
  }

  OrderUnitData buildUnit({
    required String id,
    required String name,
    required String notes,
    required String categoryId,
    required bool whole,
    required bool isFirst,
  }) {
    final ownPhotos = whole
        ? photoRows
        : [
            for (final photo in photoRows)
              if (photo['room_id'] == id) photo,
          ];
    // صور المكان مش تابعة لأوضة بطبيعتها، فمابتتحسبش «صورة بدون وحدة».
    final unlinked = (isFirst && !whole)
        ? [
            for (final photo in photoRows)
              if (photo['room_id'] == null && photo['kind'] != 'place') photo,
          ]
        : const <Map<String, dynamic>>[];
    final paths = <String>[];
    for (final photo in [...ownPhotos, ...unlinked]) {
      final path = photo['storage_path'] as String? ?? '';
      if (path.isNotEmpty) paths.add(path);
    }
    final choices = choicesOfUnit(id, whole);
    return OrderUnitData(
      id: id,
      name: name,
      notes: notes,
      sizeText: sizeTextOf(valuesOfUnit(categoryId, whole)),
      materialText: _distinctJoin([
        for (final choice in choices)
          _nestedString(choice, ['material_colors', 'manufacturers', 'name']),
      ]),
      colorText: _distinctJoin([
        for (final choice in choices)
          _nestedString(choice, ['material_colors', 'name_ar']),
      ]),
      photoPaths: paths,
      unlinkedPhotoCount: unlinked.length,
      price: whole ? quoteTotal : priceByRoom[id],
    );
  }

  // نوع الطلب العام: categories.name_ar بتاع requests.category_id.
  final requestCategoryId = request['category_id'] as String?;
  var requestCategoryName = '';
  if (requestCategoryId != null) {
    final category = await client
        .from('categories')
        .select('name_ar')
        .eq('id', requestCategoryId)
        .maybeSingle()
        .timeout(const Duration(seconds: 10));
    requestCategoryName = category?['name_ar'] as String? ?? '';
  }

  final units = <OrderUnitData>[];
  if (roomRows.isEmpty) {
    // طلب من غير وحدات: الوحدة الواحدة هي نوع الطلب نفسه (§5.3).
    if (requestCategoryName.isNotEmpty) {
      units.add(buildUnit(
        id: '',
        name: requestCategoryName,
        notes: '',
        categoryId: requestCategoryId ?? '',
        whole: true,
        isFirst: true,
      ));
    }
  } else {
    for (var i = 0; i < roomRows.length; i++) {
      final room = roomRows[i];
      units.add(buildUnit(
        id: '${room['id']}',
        name: _nestedString(room, ['categories', 'name_ar']),
        notes: '${room['notes_ar'] ?? ''}',
        categoryId: '${room['category_id'] ?? ''}',
        whole: false,
        isFirst: i == 0,
      ));
    }
  }

  return OrderUnitsData(
    orderNumber: '${request['order_number'] ?? ''}',
    status: '${request['status'] ?? ''}',
    customerName: '${profile?['full_name'] ?? ''}',
    phone: '${profile?['phone'] ?? ''}',
    area: '${profile?['area'] ?? ''}',
    submittedAtIso: request['submitted_at']?.toString() ??
        request['created_at']?.toString(),
    categoryName: requestCategoryName,
    areaText: '${request['area_text'] ?? ''}',
    budgetBand: request['budget_band'] as String?,
    notes: '${request['notes'] ?? ''}',
    signedAtIso: contract?['signed_at']?.toString(),
    units: units,
    photoTotal: photoRows.length,
    quoteTotal: quoteTotal,
    transport: transport,
    paid: paid,
  );
});
