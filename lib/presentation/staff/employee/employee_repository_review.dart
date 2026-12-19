part of 'employee_repository.dart';

// ---------------------------------------------------------------------------
// Review providers (E-07/E-08)
// ---------------------------------------------------------------------------
/// Latest review round + its notes + change requests (E-08, E-07 state).
final employeeReviewProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, orderId) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final client = Supabase.instance.client;
  final reviews = await client
      .from('order_reviews')
      .select('id, round, reviewed_at')
      .eq('request_id', orderId)
      .order('round', ascending: false)
      .limit(1).timeout(const Duration(seconds: 20));
  if ((reviews as List).isEmpty) return {'review': null, 'notes': [], 'changes': []};
  final review = reviews.first as Map;
  final rid = review['id'] as String;
  final notes = await client
      .from('order_review_notes')
      .select('position, body_ar')
      .eq('review_id', rid)
      .order('position').timeout(const Duration(seconds: 20));
  final changes = await client
      .from('order_change_requests')
      .select('from_ar, to_ar, saving_egp, state, decided_at, decided_note')
      .eq('request_id', orderId)
      .order('created_at').timeout(const Duration(seconds: 20));
  return {'review': review, 'notes': notes, 'changes': changes};
});
// ---------------------------------------------------------------------------
// E-05 معاينة الطلب
// ---------------------------------------------------------------------------

// ---------------------------------------------------------------------------
// Quote providers (E-09..E-12)
// ---------------------------------------------------------------------------
/// Draft (or latest) quote version + items for the editor (E-09..E-11).
class QuoteDraft {
  const QuoteDraft({
    required this.versionId,
    required this.status,
    required this.validUntil,
    required this.items,
    required this.warrantyMonths,
    required this.depositPercent,
    this.depositEgp,
  });
  final String? versionId;
  final String status;
  final String validUntil;
  final List<Map<String, dynamic>> items;
  final int? warrantyMonths;
  final int depositPercent;

  /// المقدم المسجّل على العرض نفسه — العميل بيشوف ده، مش حساب الشاشة.
  final double? depositEgp;
}

final employeeQuoteProvider =
    FutureProvider.family<QuoteDraft, String>((ref, orderId) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final client = Supabase.instance.client;

  final req = await client
      .from('requests')
      .select('id, warranty_months')
      .eq('id', orderId)
      .single().timeout(const Duration(seconds: 20));

  // A request can carry several quotes — one per room. Never assume a
  // single row: read them all and prefer the accepted version.
  final quotes = await client
      .from('quotes')
      .select('id, current_version_id, created_at')
      .eq('request_id', orderId)
      .order('created_at')
      .timeout(const Duration(seconds: 20));
  final versionIds = <String>[
    for (final q in quotes)
      if (q['current_version_id'] != null) q['current_version_id'] as String,
  ];
  String? versionId;
  String status = 'none';
  String validUntil = '';
  String? vid = versionIds.isEmpty ? null : versionIds.last;
  if (versionIds.isNotEmpty) {
    final statuses = await client
        .from('quote_versions')
        .select('id, status')
        .inFilter('id', versionIds)
        .timeout(const Duration(seconds: 20));
    for (final s in statuses) {
      if (s['status'] == 'accepted') vid = s['id'] as String;
    }
  }
  int? quoteDepositPercent;
  double? quoteDepositEgp;
  if (vid != null) {
    final v = await client
        .from('quote_versions')
        .select('id, status, valid_until')
        .eq('id', vid)
        .maybeSingle().timeout(const Duration(seconds: 20));
    if (v != null) {
      versionId = v['id'] as String;
      status = v['status'] as String;
      validUntil = v['valid_until']?.toString() ?? '';
      quoteDepositPercent = (v['deposit_percent'] as num?)?.toInt();
      quoteDepositEgp = (v['deposit_egp'] as num?)?.toDouble();
    }
  }
  List<Map<String, dynamic>> items = const [];
  if (versionId != null) {
    final rows = await client
        .from('quote_items')
        .select('id, kind, title, qty, unit, unit_price, line_total, '
            'availability_status, feasibility_status')
        .eq('version_id', versionId)
        .order('sort').timeout(const Duration(seconds: 20));
    items = [for (final r in rows as List) Map<String, dynamic>.from(r as Map)];
  }
  // المقدم مسجّل على نسخة العرض نفسها (quote_versions)، مش على العرض.
  final cfg = await client
      .from('app_config')
      .select('value')
      .eq('key', 'payment_deposit_percent')
      .maybeSingle().timeout(const Duration(seconds: 20));
  var deposit = 40;
  try {
    deposit = int.tryParse(
            jsonDecode(cfg?['value']?.toString() ?? '40').toString()) ??
        40;
  } catch (_) {}
  return QuoteDraft(
    versionId: versionId,
    status: status,
    validUntil: validUntil,
    items: items,
    warrantyMonths: req['warranty_months'] as int?,
    depositPercent: quoteDepositPercent ?? deposit,
    depositEgp: quoteDepositEgp,
  );
});

/// مستند العرض زي ما العميل بيشوفه بالحرف — نفس رد `get_quote` من خلال
/// `staff_get_quote`، فمفيش نسخة تانية من المستند.
final staffQuoteDocProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, orderId) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final draft = await ref.watch(employeeQuoteProvider(orderId).future);
  if (draft.versionId == null) return const {};
  final raw = await Supabase.instance.client.rpc<dynamic>(
    'staff_get_quote',
    params: {'p_version_id': draft.versionId},
  );
  if (raw is! Map) return const {};
  return Map<String, dynamic>.from(raw);
});

/// Materials picker data (material_colors — public read).
final employeeMaterialsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final client = Supabase.instance.client;
  final rows = await client
      .from('material_colors')
      .select('id, code, name_ar, manufacturer_id, board_price, price_unit')
      .eq('is_active', true)
      .order('code').timeout(const Duration(seconds: 20));
  return [for (final r in rows as List) Map<String, dynamic>.from(r as Map)];
});
