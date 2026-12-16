import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/formatters.dart';
import '../../../data/auth_repository.dart';
import '../../../core/theme/theme.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_realtime.dart';
import '../staff_scaffold.dart';
import '../staff_toast.dart';

// ---------------------------------------------------------------------------
// E-10 عرض السعر — the employee's quote builder.
//
// Rules this screen obeys, all enforced again in the database:
//   * One quote = one unit/room. A full-furnishing order gets several quotes.
//   * Every بند has its own pricing method, chosen by the employee: per linear
//     metre (qty × price × storeys), per square metre, per unit, a flat amount,
//     or any method he types.
//   * Nothing is priced, split or defaulted automatically.
//   * A sent quote is a document: editing it opens a NEW version with its own
//     number, and the old one stays in the سجل.
//
// MONEY: always `formatEgpAr` (it appends «ج.م» once). Never `staffMoneyAr`
// from staff_labels.dart — it appends «ج.م» a second time and prints
// «٦٥٬٤٠٠ ج.م ج.م».
// ---------------------------------------------------------------------------

// --- data ----------------------------------------------------------------

class QuoteRoomOption {
  const QuoteRoomOption({required this.name, this.requestRoomId});

  final String name;
  final String? requestRoomId;
}

class QuoteSummary {
  const QuoteSummary({
    required this.quoteId,
    required this.roomName,
    required this.status,
    required this.offerNumber,
    required this.total,
    required this.versionId,
  });

  final String quoteId;
  final String roomName;
  final String status;
  final String offerNumber;
  final double total;
  final String? versionId;

  bool get isDraft => status == 'draft';
  String get statusAr => switch (status) {
        'draft' => 'مسودة',
        'sent' => 'مرسل',
        'accepted' => 'معتمد',
        'rejected' => 'مرفوض',
        'expired' => 'منتهي',
        'superseded' => 'مستبدل',
        'cancelled' => 'ملغي',
        _ => '—',
      };
}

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

  double get lineTotal => (qty * unitPrice * (storeys < 1 ? 1 : storeys));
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
    required this.total,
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
  final double total;

  bool get isEditable => versionId == null || status == 'draft';
}

// --- providers -----------------------------------------------------------

final quoteBuilderProvider =
    FutureProvider.family<QuoteBuilderData, String>((ref, orderId) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);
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
  ref.watch(staffDbTickProvider);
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
            'pricing_confidence, deposit_percent')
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
    total: (v?['total'] as num?)?.toDouble() ?? 0,
  );
});

// --- the screen ----------------------------------------------------------

class EmployeeQuoteBuilderScreen extends ConsumerWidget {
  const EmployeeQuoteBuilderScreen({
    super.key,
    required this.orderId,
    this.quoteId,
  });

  final String orderId;

  /// Null = choose a room first. Set = edit that quote.
  final String? quoteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (quoteId == null) {
      return _RoomPicker(orderId: orderId);
    }
    return _QuoteEditor(orderId: orderId, quoteId: quoteId!);
  }
}

// --- step 1: which room? --------------------------------------------------

class _RoomPicker extends ConsumerWidget {
  const _RoomPicker({required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(quoteBuilderProvider(orderId));
    return StaffAsyncScaffold<QuoteBuilderData>(
      value: async,
      title: 'عرض سعر',
      loadingRows: 5,
      onClose: staffClose(context),
      subtitleOf: (d) => d.customerName.isEmpty
          ? d.orderNumber
          : '${d.orderNumber} · ${d.customerName}',
      onRefresh: () async => ref.invalidate(quoteBuilderProvider(orderId)),
      children: (d) => [
        const StaffNote(
          text: 'كل عرض لوحدة واحدة. الفرش الكامل = عرض لكل أوضة برقمه.',
        ),
        if (d.quotes.isNotEmpty) ...[
          const SizedBox(height: 16),
          StaffSectionHeader(
            title: 'عروض الطلب',
            qualifier: '${formatNumberAr(d.quotes.length)} عرض',
          ),
          const SizedBox(height: 8),
          StaffTable(
            columns: const [
              StaffTableColumn(header: 'العرض', flex: 2),
              StaffTableColumn(header: 'الوحدة', flex: 2),
              StaffTableColumn(header: 'الحالة', flex: 2),
              StaffTableColumn(header: 'الإجمالي', flex: 2),
            ],
            rows: [
              for (final q in d.quotes)
                [
                  StaffLtrText(
                    q.offerNumber.isEmpty ? 'مسودة' : q.offerNumber,
                    style: StaffText.of(context).tableBody,
                    align: TextAlign.right,
                  ),
                  Text(
                    q.roomName.isEmpty ? '—' : q.roomName,
                    style: StaffText.of(context).tableBody,
                  ),
                  Text(q.statusAr, style: StaffText.of(context).tableBody),
                  StaffLtrText(
                    formatEgpAr(q.total),
                    style: StaffText.of(context).tableAmount,
                  ),
                ],
            ],
            onRowTap: (i) => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => EmployeeQuoteBuilderScreen(
                orderId: orderId,
                quoteId: d.quotes[i].quoteId,
              ),
            )),
          ),
        ],
        const SizedBox(height: 16),
        const StaffSectionHeader(title: 'افتح عرض جديد لوحدة'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final r in d.rooms)
              StaffChip(
                label: r.name,
                selected: false,
                onTap: () => _createQuote(context, ref, r),
              ),
            StaffChip(
              label: '+ وحدة تانية',
              selected: false,
              onTap: () => _createQuote(context, ref, null),
            ),
          ],
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Future<void> _createQuote(
    BuildContext context,
    WidgetRef ref,
    QuoteRoomOption? room,
  ) async {
    var name = room?.name ?? '';
    if (room == null) {
      final typed = await _askText(
        context,
        title: 'اسم الوحدة',
        hint: 'مثال: المطبخ',
      );
      if (typed == null || typed.trim().isEmpty) return;
      name = typed.trim();
    }
    try {
      final id = await Supabase.instance.client
          .rpc<dynamic>('staff_create_quote', params: {
            'p_request_id': orderId,
            'p_room_name': name,
            'p_request_room_id': room?.requestRoomId,
          })
          .timeout(const Duration(seconds: 20));
      if (!context.mounted) return;
      ref.invalidate(quoteBuilderProvider(orderId));
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => EmployeeQuoteBuilderScreen(
          orderId: orderId,
          quoteId: id as String,
        ),
      ));
    } catch (e) {
      if (context.mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    }
  }
}

// --- step 2: the quote itself -------------------------------------------

class _ItemDraft {
  _ItemDraft({QuoteDraftItem? from})
      : title = TextEditingController(text: from?.title ?? ''),
        method = TextEditingController(text: from?.pricingMethod ?? ''),
        qty = TextEditingController(
            text: from == null ? '1' : _trim(from.qty)),
        unit = TextEditingController(text: from?.unit ?? ''),
        price = TextEditingController(
            text: from == null ? '' : _trim(from.unitPrice)),
        storeys = TextEditingController(
            text: from == null ? '1' : '${from.storeys}'),
        basis = TextEditingController(text: from?.basisLine ?? ''),
        basisEdited = (from?.basisLine ?? '').isNotEmpty;

  final TextEditingController title;
  final TextEditingController method;
  final TextEditingController qty;
  final TextEditingController unit;
  final TextEditingController price;
  final TextEditingController storeys;
  final TextEditingController basis;

  /// Once the employee writes the basis line himself, we stop overwriting it.
  bool basisEdited;

  static String _trim(double v) =>
      v == v.roundToDouble() ? '${v.toInt()}' : '$v';

  double get qtyValue => double.tryParse(qty.text.trim()) ?? 1;
  double get priceValue => double.tryParse(price.text.trim()) ?? 0;
  int get storeysValue {
    final v = int.tryParse(storeys.text.trim()) ?? 1;
    return v < 1 ? 1 : v;
  }

  double get lineTotal => qtyValue * priceValue * storeysValue;

  /// The human line the customer reads under the item name. Built from the
  /// method the employee chose; he can always rewrite it.
  String composeBasis() {
    final m = method.text.trim();
    final q = formatNumberAr(qtyValue);
    final p = formatEgpAr(priceValue);
    final s = formatNumberAr(storeysValue);
    switch (m) {
      case 'بالمتر الطولي':
        return storeysValue > 1
            ? '$q متر طولي × $p للمتر الطولي × $s دور'
            : '$q متر طولي × $p للمتر الطولي';
      case 'بالمتر المسطح':
        return '$q متر مربع × $p للمتر المربع';
      case 'بالوحدة':
        return '$q وحدات × $p للوحدة';
      case 'بالمقاس':
        return '$q بالمقاس × $p';
      case 'مبلغ مباشر':
        return 'سعر مباشر';
      default:
        if (m.isEmpty) return '';
        return '$q × $p · $m';
    }
  }

  void dispose() {
    title.dispose();
    method.dispose();
    qty.dispose();
    unit.dispose();
    price.dispose();
    storeys.dispose();
    basis.dispose();
  }
}

class _MatDraft {
  _MatDraft({QuoteDraftMaterial? from})
      : name = TextEditingController(text: from?.name ?? ''),
        code = TextEditingController(text: from?.code ?? ''),
        kind = TextEditingController(text: from?.kind ?? '');

  final TextEditingController name;
  final TextEditingController code;
  final TextEditingController kind;

  void dispose() {
    name.dispose();
    code.dispose();
    kind.dispose();
  }
}

const _kMethods = [
  'بالمتر الطولي',
  'بالمتر المسطح',
  'بالوحدة',
  'بالمقاس',
  'مبلغ مباشر',
];

class _QuoteEditor extends ConsumerStatefulWidget {
  const _QuoteEditor({required this.orderId, required this.quoteId});

  final String orderId;
  final String quoteId;

  @override
  ConsumerState<_QuoteEditor> createState() => _QuoteEditorState();
}

class _QuoteEditorState extends ConsumerState<_QuoteEditor> {
  final List<_ItemDraft> _items = [];
  final List<_MatDraft> _mats = [];
  final _execution = TextEditingController();
  final _warranty = TextEditingController();
  final _payments = TextEditingController();
  final _exclusions = TextEditingController();
  final _deposit = TextEditingController();

  String? _confidence;
  String _roomName = '';
  String? _versionId;
  String _status = 'draft';
  String _offerNumber = '';
  bool _loaded = false;
  bool _busy = false;
  String? _error;

  bool get _editable => _versionId == null || _status == 'draft';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    for (final i in _items) {
      i.dispose();
    }
    for (final m in _mats) {
      m.dispose();
    }
    _execution.dispose();
    _warranty.dispose();
    _payments.dispose();
    _exclusions.dispose();
    _deposit.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final d = await ref.read(quoteDraftProvider(widget.quoteId).future);
      if (!mounted) return;
      setState(() {
        _roomName = d.roomName;
        _versionId = d.versionId;
        _status = d.status;
        _offerNumber = d.offerNumber;
        _confidence = d.pricingConfidence;
        _execution.text = d.executionPeriod;
        _warranty.text = d.warrantyTerms;
        _payments.text = d.paymentTerms;
        _exclusions.text = d.exclusions;
        _deposit.text = d.depositPercent == null ? '' : '${d.depositPercent}';
        for (final i in _items) {
          i.dispose();
        }
        _items
          ..clear()
          ..addAll([for (final i in d.items) _ItemDraft(from: i)]);
        if (_items.isEmpty) _items.add(_ItemDraft());
        for (final m in _mats) {
          m.dispose();
        }
        _mats
          ..clear()
          ..addAll([for (final m in d.materials) _MatDraft(from: m)]);
        _loaded = true;
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'حصل خطأ: $e');
    }
  }

  double get _total =>
      _items.fold(0, (s, i) => s + i.lineTotal);

  @override
  Widget build(BuildContext context) {
    return StaffScaffold(
      appBar: StaffAppBar(
        title: 'عرض سعر',
        subtitle: [
          if (_roomName.isNotEmpty) _roomName,
          if (_offerNumber.isNotEmpty) _offerNumber,
        ].join(' · '),
        onClose: () => Navigator.of(context).maybePop(),
      ),
      body: StaffBody(
        onRefresh: () async => ref.invalidate(quoteDraftProvider(widget.quoteId)),
        children: [
          if (!_loaded)
            const StaffLoadingTable(rows: 6)
          else ...[
            if (!_editable) _lockedNote(),
            const StaffSectionHeader(title: 'البنود'),
            const SizedBox(height: 8),
            for (var i = 0; i < _items.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ItemCard(
                  item: _items[i],
                  enabled: _editable,
                  onChanged: () => setState(() {}),
                  onRemove: (_editable && _items.length > 1)
                      ? () => setState(() => _items.removeAt(i).dispose())
                      : null,
                ),
              ),
            if (_editable)
              StaffButtonRow(children: [
                StaffButton(
                  label: '+ بند',
                  kind: StaffButtonKind.tertiary,
                  onPressed: () => setState(() => _items.add(_ItemDraft())),
                ),
              ]),
            const SizedBox(height: 16),
            StaffKeyValueCard(
              rows: [
                StaffKeyValue(
                  label: 'إجمالي الوحدة',
                  value: formatEgpAr(_total),
                  bold: true,
                  isLast: true,
                ),
              ],
            ),
            const SizedBox(height: 16),
            const StaffSectionHeader(title: 'الخامات المستخدمة'),
            const SizedBox(height: 8),
            for (var i = 0; i < _mats.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _MatCard(
                  mat: _mats[i],
                  enabled: _editable,
                  onChanged: () => setState(() {}),
                  onRemove: _editable
                      ? () => setState(() => _mats.removeAt(i).dispose())
                      : null,
                ),
              ),
            if (_editable)
              StaffButton(
                label: '+ خامة',
                kind: StaffButtonKind.tertiary,
                onPressed: () => setState(() => _mats.add(_MatDraft())),
              ),
            const SizedBox(height: 16),
            const StaffSectionHeader(title: 'الشروط'),
            const SizedBox(height: 8),
            _textField(_execution, 'مدة التنفيذ', 'مثال: ٤٥ يوم من تاريخ التعاقد'),
            const SizedBox(height: 8),
            _textField(_warranty, 'الضمان', 'مثال: ٥ سنوات هيكل'),
            const SizedBox(height: 8),
            _textField(_payments, 'الدفعات', 'مثال: ٪٤٠ / ٪٦٠'),
            const SizedBox(height: 8),
            _textField(_exclusions, 'غير مشمول', 'مثال: أعمال الكهرباء والسباكة'),
            const SizedBox(height: 8),
            _textField(_deposit, 'نسبة المقدم ٪', 'اتركها فاضية لنسبة الإعدادات',
                number: true),
            const SizedBox(height: 16),
            const StaffSectionHeader(title: 'نوع التسعير'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                StaffChip(
                  label: 'تسعير مؤكد',
                  selected: _confidence == 'confirmed',
                  onTap: _editable
                      ? () => setState(() => _confidence = 'confirmed')
                      : () => setState(() {}),
                ),
                StaffChip(
                  label: 'تقديري',
                  selected: _confidence == 'estimate',
                  onTap: _editable
                      ? () => setState(() => _confidence = 'estimate')
                      : () => setState(() {}),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              StaffNote(text: _error!),
            ],
            const SizedBox(height: 24),
            if (_editable) ...[
              StaffButton(
                label: _busy ? 'بيتحفظ...' : 'حفظ المسودة',
                kind: StaffButtonKind.secondary,
                onPressed: _busy ? null : () => _save(send: false),
              ),
              const SizedBox(height: 8),
              StaffButton(
                label: 'ابعت العرض للعميل',
                onPressed: _busy ? null : () => _save(send: true),
              ),
              const SizedBox(height: 8),
              const StaffNote(
                text: 'بعد الإرسال العرض بيتقفل: تعديله = عرض جديد برقم جديد، والقديم يفضل في السجل.',
              ),
            ] else
              StaffButton(
                label: 'تعديل = عرض جديد',
                onPressed: _busy ? null : _newVersion,
              ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  Widget _lockedNote() => const Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: StaffNote(
          text: 'العرض ده خرج خلاص ومش بيتعدل. تعديله بيعمل عرض جديد برقم جديد.',
        ),
      );

  Widget _textField(
    TextEditingController c,
    String label,
    String hint, {
    bool number = false,
  }) {
    return TextField(
      controller: c,
      enabled: _editable,
      keyboardType: number ? TextInputType.number : TextInputType.text,
      onChanged: (_) => setState(() {}),
      style: StaffText.of(context).cardBody,
      decoration: InputDecoration(hintText: hint, labelText: label),
    );
  }

  List<Map<String, dynamic>> _itemsPayload() => [
        for (final i in _items)
          if (i.title.text.trim().isNotEmpty)
            <String, dynamic>{
              'kind': 'unit',
              'title': i.title.text.trim(),
              'pricing_method': i.method.text.trim(),
              'basis_line': i.basis.text.trim(),
              'qty': i.qtyValue,
              'unit': i.unit.text.trim(),
              'unit_price': i.priceValue,
              'storeys': i.storeysValue,
            },
      ];

  Future<void> _save({required bool send}) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final client = Supabase.instance.client;
      final versionId = await client.rpc<dynamic>('staff_save_quote', params: {
        'p_request_id': widget.orderId,
        'p_quote_id': widget.quoteId,
        'p_room_name': _roomName.isEmpty ? null : _roomName,
        'p_items': _itemsPayload(),
        'p_materials': [
          for (final m in _mats)
            if (m.name.text.trim().isNotEmpty)
              {
                'name': m.name.text.trim(),
                'code': m.code.text.trim(),
                'kind': m.kind.text.trim(),
              },
        ],
        'p_execution_period': _execution.text.trim(),
        'p_warranty_terms': _warranty.text.trim(),
        'p_payment_terms': _payments.text.trim(),
        'p_exclusions': _exclusions.text.trim(),
        'p_pricing_confidence': _confidence,
        'p_deposit_percent': int.tryParse(_deposit.text.trim()),
      }).timeout(const Duration(seconds: 25));

      if (send) {
        await client
            .rpc<void>('staff_send_quote', params: {'p_version_id': versionId})
            .timeout(const Duration(seconds: 25));
      }

      ref.invalidate(quoteDraftProvider(widget.quoteId));
      ref.invalidate(quoteBuilderProvider(widget.orderId));
      if (!mounted) return;
      staffToast(
        context,
        send ? 'العرض اتبعت للعميل' : 'اتحفظ',
        kind: StaffToastKind.ok,
      );
      if (send) Navigator.of(context).pop();
      await _load();
    } catch (e) {
      if (mounted) {
        setState(() => _error = staffErrorMessage(e));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _newVersion() async {
    setState(() => _busy = true);
    try {
      await Supabase.instance.client
          .rpc<dynamic>('staff_new_quote_version', params: {
            'p_quote_id': widget.quoteId,
          })
          .timeout(const Duration(seconds: 20));
      ref.invalidate(quoteDraftProvider(widget.quoteId));
      ref.invalidate(quoteBuilderProvider(widget.orderId));
      await _load();
    } catch (e) {
      if (mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

// --- one بند -------------------------------------------------------------

class _ItemCard extends StatelessWidget {
  const _ItemCard({
    required this.item,
    required this.enabled,
    required this.onChanged,
    this.onRemove,
  });

  final _ItemDraft item;
  final bool enabled;
  final VoidCallback onChanged;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return StaffCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: item.title,
                  enabled: enabled,
                  onChanged: (_) => onChanged(),
                  style: StaffText.of(context).cardTitle,
                  decoration: const InputDecoration(hintText: 'اسم البند'),
                ),
              ),
              if (onRemove != null)
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: onRemove,
                ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final m in _kMethods)
                StaffChip(
                  label: m,
                  selected: item.method.text == m,
                  onTap: enabled
                      ? () {
                          item.method.text = m;
                          if (!item.basisEdited) {
                            item.basis.text = item.composeBasis();
                          }
                          onChanged();
                        }
                      : () {},
                ),
            ],
          ),
          const SizedBox(height: 6),
          TextField(
            controller: item.method,
            enabled: enabled,
            onChanged: (_) {
              if (!item.basisEdited) item.basis.text = item.composeBasis();
              onChanged();
            },
            style: StaffText.of(context).cardBody,
            decoration: const InputDecoration(
              hintText: 'طريقة التسعير (اكتبها بحريتك)',
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _numField(context,
                  item.qty,
                  'الكمية',
                  enabled,
                  onChanged,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: TextField(
                  controller: item.unit,
                  enabled: enabled,
                  onChanged: (_) => onChanged(),
                  style: StaffText.of(context).cardBody,
                  decoration: const InputDecoration(hintText: 'الوحدة'),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _numField(context,
                  item.price,
                  'سعر الوحدة',
                  enabled,
                  onChanged,
                ),
              ),
            ],
          ),
          if (item.method.text == 'بالمتر الطولي') ...[
            const SizedBox(height: 6),
            _numField(context, item.storeys, 'عدد الأدوار', enabled, onChanged),
          ],
          const SizedBox(height: 6),
          TextField(
            controller: item.basis,
            enabled: enabled,
            onChanged: (_) {
              item.basisEdited = true;
              onChanged();
            },
            style: StaffText.of(context).cardBody,
            decoration: const InputDecoration(
              hintText: 'البيان اللي العميل هيقراه',
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('إجمالي البند', style: StaffText.of(context).cardKey),
              const Spacer(),
              Text(
                formatEgpAr(item.lineTotal),
                style: StaffText.of(context).cardValueBold,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _numField(
    BuildContext context,
    TextEditingController c,
    String hint,
    bool enabled,
    VoidCallback onChanged,
  ) {
    return TextField(
      controller: c,
      enabled: enabled,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (_) {
        if (!item.basisEdited) item.basis.text = item.composeBasis();
        onChanged();
      },
      style: StaffText.of(context).cardBody,
      decoration: InputDecoration(hintText: hint),
    );
  }
}

// --- one material --------------------------------------------------------

class _MatCard extends StatelessWidget {
  const _MatCard({
    required this.mat,
    required this.enabled,
    required this.onChanged,
    this.onRemove,
  });

  final _MatDraft mat;
  final bool enabled;
  final VoidCallback onChanged;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return StaffCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: mat.name,
                  enabled: enabled,
                  onChanged: (_) => onChanged(),
                  style: StaffText.of(context).cardBody,
                  decoration: const InputDecoration(hintText: 'الخامة'),
                ),
              ),
              if (onRemove != null)
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: onRemove,
                ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: mat.code,
                  enabled: enabled,
                  onChanged: (_) => onChanged(),
                  style: StaffText.of(context).cardBody,
                  decoration: const InputDecoration(hintText: 'الكود'),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: TextField(
                  controller: mat.kind,
                  enabled: enabled,
                  onChanged: (_) => onChanged(),
                  style: StaffText.of(context).cardBody,
                  decoration: const InputDecoration(hintText: 'النوع'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// --- one-line prompt -----------------------------------------------------

Future<String?> _askText(
  BuildContext context, {
  required String title,
  required String hint,
}) async {
  final c = TextEditingController();
  final result = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: StaffText.of(context).cardTitle),
      content: TextField(
        controller: c,
        autofocus: true,
        style: StaffText.of(context).cardBody,
        decoration: InputDecoration(hintText: hint),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(null),
          child: const Text('إلغاء'),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(c.text),
          child: const Text('تمام'),
        ),
      ],
    ),
  );
  c.dispose();
  return result;
}
