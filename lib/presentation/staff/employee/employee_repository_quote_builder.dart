part of 'employee_repository.dart';

// ---------------------------------------------------------------------------
// Quote builder data — moved out of employee_quote_builder_screens.
// ---------------------------------------------------------------------------

class QuoteBuilderData {
  const QuoteBuilderData({
    required this.requestId,
    required this.orderNumber,
    required this.customerName,
    required this.rooms,
    required this.quotes,
  });

  final String requestId;
  final String orderNumber;
  final String customerName;
  final List<QuoteRoomOption> rooms;
  final List<QuoteSummary> quotes;
}

class QuoteDraftItem {
  QuoteDraftItem({
    this.title = '',
    this.pricingMethod = '',
    this.basisLine = '',
    this.qty = 1,
    this.unit = '',
    this.unitPrice = 0,
    this.storeys = 1,
    this.kind = 'unit',
  });

  String title;
  String pricingMethod;
  String basisLine;
  double qty;
  String unit;
  double unitPrice;
  int storeys;
  String kind;

  /// نفس معادلة القاعدة (`_quote_line_total`): round(qty × price × storeys, 2).
  double get lineTotal =>
      quoteLineTotal(qty: qty, unitPrice: unitPrice, storeys: storeys);
}

class QuoteDraftMaterial {
  QuoteDraftMaterial({this.name = '', this.code = '', this.kind = ''});

  String name;
  String code;
  String kind;
}

class QuoteDraftData {
  const QuoteDraftData({
    required this.quoteId,
    required this.roomName,
    required this.versionId,
    required this.status,
    required this.offerNumber,
    required this.items,
    required this.materials,
    required this.paymentTerms,
    required this.warrantyTerms,
    required this.executionPeriod,
    required this.exclusions,
    required this.pricingConfidence,
    required this.depositPercent,
    required this.validUntil,
    required this.total,
    this.leadDays,
    this.warrantyMonths,
    this.replacementDays,
  });

  final String quoteId;
  final String roomName;
  final String? versionId;
  final String status;
  final String offerNumber;
  final List<QuoteDraftItem> items;
  final List<QuoteDraftMaterial> materials;
  final String paymentTerms;
  final String warrantyTerms;
  final String executionPeriod;
  final String exclusions;
  final String? pricingConfidence;
  final int? depositPercent;

  /// `quote_versions.valid_until` بصيغة `yyyy-mm-dd`، فاضي لو مش متحدد.
  final String validUntil;

  /// أرقام العقد اللي بتتكتب لكل طلب: مدة التسليم بالأيام، الضمان بالشهور،
  /// ومدة الاستبدال بالأيام. دي اللي بتوصل لعقد العميل، مش النصوص الحرة.
  final int? leadDays;
  final int? warrantyMonths;
  final int? replacementDays;
  final double total;

  bool get isEditable => versionId == null || status == 'draft';
}

// --- providers -----------------------------------------------------------

final quoteBuilderProvider =
    FutureProvider.family<QuoteBuilderData, String>((ref, orderId) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final client = Supabase.instance.client;

  final req = await client
      .from('requests')
      .select('id, rooms, customer_id')
      .eq('id', orderId)
      .maybeSingle()
      .timeout(const Duration(seconds: 20));

  // Staff read profiles for the customers they work with (20261208000029).
  var customerName = '';
  final customerId = req?['customer_id'] as String?;
  if (customerId != null) {
    final p = await client
        .from('profiles')
        .select('full_name')
        .eq('id', customerId)
        .maybeSingle()
        .timeout(const Duration(seconds: 20));
    customerName = (p?['full_name'] as String? ?? '').trim();
  }

  final rooms = <QuoteRoomOption>[];
  try {
    final rows = await client
        .from('request_rooms')
        .select('id, sort, categories(name_ar)')
        .eq('request_id', orderId)
        .order('sort')
        .timeout(const Duration(seconds: 20));
    for (final r in rows) {
      final cat = (r['categories'] as Map?)?.cast<String, dynamic>();
      final name = (cat?['name_ar'] as String? ?? '').trim();
      if (name.isNotEmpty) {
        rooms.add(QuoteRoomOption(
          name: name,
          requestRoomId: r['id'] as String?,
        ));
      }
    }
  } catch (_) {
    // No request_rooms rows is normal for a single-room request.
  }
  final payloadRooms = (req?['rooms'] as List?) ?? const [];
  for (final r in payloadRooms) {
    final name = ((r as Map)['name_ar'] as String? ?? '').trim();
    if (name.isEmpty) continue;
    if (rooms.any((x) => x.name == name)) continue;
    rooms.add(QuoteRoomOption(name: name));
  }

  final quotes = <QuoteSummary>[];
  final qRows = await client
      .from('quotes')
      .select('id, room_name, current_version_id, created_at')
      .eq('request_id', orderId)
      .order('created_at')
      .timeout(const Duration(seconds: 20));
  if (qRows.isNotEmpty) {
    final ids = [for (final q in qRows) q['id'] as String];
    final vRows = await client
        .from('quote_versions')
        .select('id, quote_id, status, offer_number, total, version_no')
        .inFilter('quote_id', ids)
        .order('version_no')
        .timeout(const Duration(seconds: 20));
    for (final q in qRows) {
      final qid = q['id'] as String;
      final current = q['current_version_id'] as String?;
      Map<String, dynamic>? v;
      for (final row in vRows) {
        if (row['id'] == current) {
          v = row;
          break;
        }
      }
      v ??= vRows.where((row) => row['quote_id'] == qid).fold<Map<String, dynamic>?>(
          null, (acc, row) => row);
      quotes.add(QuoteSummary(
        quoteId: qid,
        roomName: (q['room_name'] as String? ?? '').trim(),
        status: v?['status'] as String? ?? 'draft',
        offerNumber: v?['offer_number'] as String? ?? '',
        total: (v?['total'] as num?)?.toDouble() ?? 0,
        versionId: v?['id'] as String?,
      ));
    }
  }

  return QuoteBuilderData(
    requestId: orderId,
    orderNumber: orderId.length >= 6
        ? orderId.replaceAll('-', '').substring(0, 6).toUpperCase()
        : orderId,
    customerName: customerName,
    rooms: rooms,
    quotes: quotes,
  );
});

final quoteDraftProvider =
    FutureProvider.family<QuoteDraftData, String>((ref, quoteId) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final client = Supabase.instance.client;

  final q = await client
      .from('quotes')
      .select('id, room_name, current_version_id')
      .eq('id', quoteId)
      .maybeSingle()
      .timeout(const Duration(seconds: 20));
  final versionId = q?['current_version_id'] as String?;

  Map<String, dynamic>? v;
  if (versionId != null) {
    v = await client
        .from('quote_versions')
        .select('id, status, offer_number, total, payment_terms, '
            'warranty_terms, execution_period, exclusions_ar, '
            'pricing_confidence, deposit_percent, valid_until, '
            'lead_days, warranty_months, replacement_days')
        .eq('id', versionId)
        .maybeSingle()
        .timeout(const Duration(seconds: 20));
  }

  final items = <QuoteDraftItem>[];
  final materials = <QuoteDraftMaterial>[];
  if (versionId != null) {
    final iRows = await client
        .from('quote_items')
        .select('title, kind, pricing_method, basis_line, qty, unit, '
            'unit_price, storeys, sort')
        .eq('version_id', versionId)
        .order('sort')
        .timeout(const Duration(seconds: 20));
    for (final r in iRows) {
      items.add(QuoteDraftItem(
        title: r['title'] as String? ?? '',
        kind: r['kind'] as String? ?? 'unit',
        pricingMethod: r['pricing_method'] as String? ?? '',
        basisLine: r['basis_line'] as String? ?? '',
        qty: (r['qty'] as num?)?.toDouble() ?? 1,
        unit: r['unit'] as String? ?? '',
        unitPrice: (r['unit_price'] as num?)?.toDouble() ?? 0,
        storeys: (r['storeys'] as num?)?.toInt() ?? 1,
      ));
    }
    final mRows = await client
        .from('quote_materials')
        .select('name_ar, code, kind, sort')
        .eq('version_id', versionId)
        .order('sort')
        .timeout(const Duration(seconds: 20));
    for (final r in mRows) {
      materials.add(QuoteDraftMaterial(
        name: r['name_ar'] as String? ?? '',
        code: r['code'] as String? ?? '',
        kind: r['kind'] as String? ?? '',
      ));
    }
  }

  return QuoteDraftData(
    quoteId: quoteId,
    roomName: (q?['room_name'] as String? ?? '').trim(),
    versionId: versionId,
    status: v?['status'] as String? ?? 'draft',
    offerNumber: v?['offer_number'] as String? ?? '',
    items: items,
    materials: materials,
    paymentTerms: v?['payment_terms'] as String? ?? '',
    warrantyTerms: v?['warranty_terms'] as String? ?? '',
    executionPeriod: v?['execution_period'] as String? ?? '',
    exclusions: v?['exclusions_ar'] as String? ?? '',
    pricingConfidence: v?['pricing_confidence'] as String?,
    depositPercent: (v?['deposit_percent'] as num?)?.toInt(),
    validUntil: v?['valid_until']?.toString() ?? '',
    total: (v?['total'] as num?)?.toDouble() ?? 0,
    leadDays: (v?['lead_days'] as num?)?.toInt(),
    warrantyMonths: (v?['warranty_months'] as num?)?.toInt(),
    replacementDays: (v?['replacement_days'] as num?)?.toInt(),
  );
});

/// أرقام العقد التلاتة للنسخة، مقروءة من `quote_versions` مباشرة — عشان تظهر
/// في وثيقة العرض من غير ما نعتمد على شكل رد `staff_get_quote`.
final quoteNumbersProvider =
    FutureProvider.family<Map<String, int?>, String>((ref, versionId) async {
  ref.watch(staffOrdersTickProvider);
  if (versionId.isEmpty) return const {};
  final row = await Supabase.instance.client
      .from('quote_versions')
      .select('lead_days, warranty_months, replacement_days')
      .eq('id', versionId)
      .maybeSingle()
      .timeout(const Duration(seconds: 20));
  return {
    'lead_days': (row?['lead_days'] as num?)?.toInt(),
    'warranty_months': (row?['warranty_months'] as num?)?.toInt(),
    'replacement_days': (row?['replacement_days'] as num?)?.toInt(),
  };
});
