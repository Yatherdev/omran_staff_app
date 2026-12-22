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
      .limit(1).timeout(const Duration(seconds: 10));
  if ((reviews as List).isEmpty) return {'review': null, 'notes': [], 'changes': []};
  final review = reviews.first as Map;
  final rid = review['id'] as String;
  final notes = await client
      .from('order_review_notes')
      .select('position, body_ar')
      .eq('review_id', rid)
      .order('position').timeout(const Duration(seconds: 10));
  final changes = await client
      .from('order_change_requests')
      .select('from_ar, to_ar, saving_egp, state, decided_at, decided_note')
      .eq('request_id', orderId)
      .order('created_at').timeout(const Duration(seconds: 10));
  return {'review': review, 'notes': notes, 'changes': changes};
});
// ---------------------------------------------------------------------------
// E-05 معاينة الطلب
// ---------------------------------------------------------------------------

// ---------------------------------------------------------------------------
// Quote providers (E-09..E-12)
// ---------------------------------------------------------------------------
/// مستند العرض لنسخة محددة — نفس رد `get_quote` من خلال `staff_get_quote`،
/// فالستاف بيقرا نفس اللي العميل بيقراه بالحرف.
final staffQuoteDocForVersionProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, versionId) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  if (versionId.isEmpty) return const {};
  final raw = await Supabase.instance.client
      .rpc<dynamic>('staff_get_quote', params: {'p_version_id': versionId})
      .timeout(const Duration(seconds: 10));
  return raw is Map ? Map<String, dynamic>.from(raw) : const {};
});

/// بنود النسخة وحالة الإتاحة والجدوى لكل بند (فحص الستاف).
final quoteVersionChecksProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String>(
        (ref, versionId) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  if (versionId.isEmpty) return const [];
  final rows = await Supabase.instance.client
      .from('quote_items')
      .select('id, title, availability_status, feasibility_status')
      .eq('version_id', versionId)
      .order('sort').timeout(const Duration(seconds: 10));
  return [for (final r in rows as List) Map<String, dynamic>.from(r as Map)];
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
      .order('code').timeout(const Duration(seconds: 10));
  return [for (final r in rows as List) Map<String, dynamic>.from(r as Map)];
});
