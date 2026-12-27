// عروض السعر: مكان واحد بيجمع كل عرض اتعمل، بأي حالة، مع بحث وتجميع.
//
// الفجوة اللي بيحلها: العرض كان بيتحفظ في القاعدة وبيتقفل وراه الباب —
// مفيش قايمة تجيبه تاني. اللي بيدور على عرض قديم كان لازم يفتكر الطلب
// الأول. دلوقتي العروض كلها هنا، والفلتر بيقول كل حالة وعددها.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/formatters.dart';
import '../../../core/num_parse.dart';
import '../../data/auth_repository.dart';
import '../../presentation/staff/staff_controls.dart';
import '../../presentation/staff/staff_realtime.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';
import 'd1_quote_editor.dart';

/// صف في قايمة العروض.
class QuoteListRow {
  const QuoteListRow({
    required this.quoteId,
    required this.orderId,
    required this.orderNumber,
    required this.customerName,
    required this.roomName,
    required this.status,
    required this.offerNumber,
    required this.total,
    required this.versions,
    required this.createdAt,
  });

  final String quoteId;
  final String orderId;
  final String orderNumber;
  final String customerName;
  final String roomName;
  final String status;
  final String offerNumber;
  final double total;
  final int versions;
  final String createdAt;

  /// عرض لسه ماتحفظش فيه ولا نسخة: اتعمل واتساب.
  bool get isEmpty => versions == 0;
}

final staffQuotesListProvider =
    FutureProvider<List<QuoteListRow>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final client = Supabase.instance.client;

  final qRows = await client
      .from('quotes')
      .select('id, request_id, room_name, current_version_id, created_at')
      .order('created_at', ascending: false)
      .limit(200).timeout(const Duration(seconds: 10));
  if (qRows.isEmpty) return const <QuoteListRow>[];

  final quoteIds = [for (final q in qRows) q['id'] as String];
  final reqIds = {for (final q in qRows) q['request_id'] as String}.toList();

  final vRows = await client
      .from('quote_versions')
      .select('id, quote_id, status, offer_number, total, version_no')
      .inFilter('quote_id', quoteIds)
      .order('version_no').timeout(const Duration(seconds: 10));

  final rRows = await client
      .from('requests')
      .select('id, order_number, customer_id')
      .inFilter('id', reqIds).timeout(const Duration(seconds: 10));

  final custIds = {
    for (final r in rRows)
      if (r['customer_id'] != null) r['customer_id'] as String,
  }.toList();
  final pRows = custIds.isEmpty
      ? const <Map<String, dynamic>>[]
      : [
          for (final p in await client
              .from('profiles')
              .select('id, full_name')
              .inFilter('id', custIds).timeout(const Duration(seconds: 10)))
            Map<String, dynamic>.from(p as Map),
        ];

  final orderOf = {for (final r in rRows) r['id']: r};
  final nameOf = {for (final p in pRows) p['id']: (p['full_name'] ?? '')};
  final versionsOf = <String, List<Map<String, dynamic>>>{};
  for (final v in vRows) {
    final qid = v['quote_id'] as String;
    (versionsOf[qid] ??= []).add(Map<String, dynamic>.from(v as Map));
  }

  final rows = <QuoteListRow>[];
  for (final q in qRows) {
    final qid = q['id'] as String;
    final req = orderOf[q['request_id']];
    final versions = versionsOf[qid] ?? const <Map<String, dynamic>>[];
    // النسخة السارية: اللي القاعدة شايفاها، وإلا آخر نسخة.
    Map<String, dynamic>? current;
    for (final v in versions) {
      if (v['id'] == q['current_version_id']) current = v;
    }
    current ??= versions.isEmpty ? null : versions.last;
    final customerId = req?['customer_id'] as String?;
    rows.add(QuoteListRow(
      quoteId: qid,
      orderId: q['request_id'] as String,
      orderNumber: (req?['order_number'] ?? '').toString(),
      customerName: (nameOf[customerId] ?? '').toString(),
      roomName: (q['room_name'] ?? '').toString().trim(),
      status: (current?['status'] ?? 'draft').toString(),
      offerNumber: (current?['offer_number'] ?? '').toString(),
      total: numOrNull(current?['total']) ?? 0,
      versions: versions.length,
      createdAt: (q['created_at'] ?? '').toString(),
    ));
  }
  return rows;
});

class D1QuotesListScreen extends ConsumerStatefulWidget {
  const D1QuotesListScreen({super.key});

  @override
  ConsumerState<D1QuotesListScreen> createState() => _D1QuotesListScreenState();
}

class _D1QuotesListScreenState extends ConsumerState<D1QuotesListScreen> {
  String _query = '';
  String _status = 'all';

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(staffQuotesListProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'عروض السعر', subtitle: 'كل عرض اتعمل'),
      onRefresh: () async {
        ref.invalidate(staffQuotesListProvider);
        try {
          await ref.read(staffQuotesListProvider.future);
        } catch (_) {
          // الخطأ بيظهر في حالة الشاشة.
        }
      },
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(staffQuotesListProvider),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const D1Empty(
              title: 'مفيش عروض لسه',
              message: 'أول عرض هيتعمل هيظهر هنا، وتقدر ترجع له في أي وقت.',
            );
          }
          final q = _query.trim().toLowerCase();
          final statuses = <String, int>{};
          for (final r in list) {
            statuses[r.status] = (statuses[r.status] ?? 0) + 1;
          }
          final shown = [
            for (final r in list)
              if ((_status == 'all' || r.status == _status) &&
                  (q.isEmpty ||
                      r.orderNumber.toLowerCase().contains(q) ||
                      r.customerName.toLowerCase().contains(q) ||
                      r.roomName.toLowerCase().contains(q)))
                r,
          ];
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  hintText: 'دوّر برقم الطلب أو اسم العميل أو الوحدة',
                  prefixIcon: Icon(Icons.search),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  StaffChip(
                    label: 'الكل',
                    count: list.length,
                    selected: _status == 'all',
                    onTap: () => setState(() => _status = 'all'),
                  ),
                  for (final s in statuses.keys.toList()..sort())
                    StaffChip(
                      label: d1StatusAr(s),
                      count: statuses[s] ?? 0,
                      selected: _status == s,
                      onTap: () => setState(() => _status = s),
                    ),
                ],
              ),
              const SizedBox(height: D1.gap),
              if (shown.isEmpty)
                const D1Empty(
                  title: 'مفيش عرض بالوصف ده',
                  message: 'جرّب رقم طلب تاني أو اختار «الكل».',
                ),
              for (final r in shown) ...[
                D1RowCard(
                  title: '${r.orderNumber}${r.roomName.isEmpty ? '' : ' · ${r.roomName}'}',
                  subtitle: [
                    r.customerName,
                    r.isEmpty
                        ? 'اتعمل وماتحفظش فيه حاجة'
                        : '${formatNumberAr(r.versions)} نسخة',
                    if (r.offerNumber.isNotEmpty) 'عرض ${r.offerNumber}',
                  ].where((x) => x.isNotEmpty).join(' · '),
                  status: r.isEmpty ? 'مسودة فاضية' : d1StatusAr(r.status),
                  amount: r.total > 0 ? formatEgpAr(r.total) : '',
                  onTap: () => _open(r),
                ),
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _open(QuoteListRow r) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => EmployeeQuoteBuilderScreen(
        orderId: r.orderId,
        quoteId: r.quoteId,
      ),
    ));
    ref.invalidate(staffQuotesListProvider);
  }
}
