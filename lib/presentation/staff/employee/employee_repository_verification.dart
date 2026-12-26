part of 'employee_repository.dart';

// ---------------------------------------------------------------------------
// طلبات التحقق (verification_requests)
// ---------------------------------------------------------------------------

/// طلب تحقق على عرض سعر: مين طلبه، وأنهي طلب، وحالته.
class VerificationItem {
  const VerificationItem({
    required this.id,
    required this.status,
    required this.createdAt,
    required this.orderNumber,
    required this.requestId,
    required this.requestedBy,
    required this.versionNo,
    required this.total,
  });

  final String id;
  final String status;
  final DateTime? createdAt;
  final String orderNumber;
  final String requestId;
  final String requestedBy;
  final int versionNo;
  final double total;
}

String? _nested(Map row, List<String> path) {
  Object? cur = row;
  for (final key in path) {
    if (cur is! Map) return null;
    cur = cur[key];
  }
  return cur?.toString();
}

final verificationsProvider =
    FutureProvider<List<VerificationItem>>((ref) async {
  ref.watch(staffOrdersTickProvider);
  final client = Supabase.instance.client;
  final rows = await client
      .from('verification_requests')
      // العلاقة بين quote_versions وquotes ليها مسارين (quote_id، و
      // quotes.current_version_id)، فمن غير اسم العلاقة PostgREST بيرمي
      // PGRST201 والشاشة كلها تفشل. بنسمّي المسار الصح صراحةً.
      .select('''
        id, status, created_at,
        quote_versions(version_no, total,
          quotes!quote_versions_quote_id_fkey(request_id,
            requests(order_number))),
        profiles!requested_by(full_name)
      ''')
      .inFilter('status', ['pending', 'in_progress'])
      .order('created_at')
      .timeout(const Duration(seconds: 10));

  return [
    for (final r in rows as List)
      VerificationItem(
        id: (r as Map)['id'] as String,
        status: r['status'] as String? ?? '',
        createdAt: DateTime.tryParse('${r['created_at']}'),
        orderNumber: _nested(r, ['quote_versions', 'quotes', 'requests',
                'order_number']) ??
            '—',
        requestId: _nested(r, ['quote_versions', 'quotes', 'request_id']) ?? '',
        requestedBy: _nested(r, ['profiles', 'full_name']) ?? '—',
        versionNo: int.tryParse(
                _nested(r, ['quote_versions', 'version_no']) ?? '') ??
            0,
        total: double.tryParse(
                _nested(r, ['quote_versions', 'total']) ?? '') ??
            0,
      ),
  ];
});

Future<void> resolveVerification(String id, String note) async {
  await Supabase.instance.client.rpc<dynamic>(
    'staff_resolve_verification',
    params: {'p_verification_id': id, 'p_note': note},
  ).timeout(const Duration(seconds: 10));
}
