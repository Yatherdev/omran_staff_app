
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_labels.dart';
import '../staff_money_rules.dart';
import '../staff_scaffold.dart';
import 'employee_repository.dart';
import '../staff_toast.dart';

class _QuoteLine {
  _QuoteLine({this.kind = 'other', this.title = '', this.qty = 1, this.unitPrice});
  String kind;
  String title;
  double qty;
  double? unitPrice;
}

class EmployeeQuoteEditorScreen extends ConsumerStatefulWidget {
  const EmployeeQuoteEditorScreen({super.key, required this.orderId});
  final String orderId;

  @override
  ConsumerState<EmployeeQuoteEditorScreen> createState() =>
      _EmployeeQuoteEditorScreenState();
}

class _EmployeeQuoteEditorScreenState
    extends ConsumerState<EmployeeQuoteEditorScreen> {
  static const _kinds = [
    'material', 'accessory', 'finish', 'transport', 'installation', 'other',
  ];
  static const _kindLabels = {
    'material': 'خامة',
    'accessory': 'إكسسوار',
    'finish': 'تشطيب',
    'transport': 'نقل',
    'installation': 'تركيب',
    'other': 'أخرى',
  };
  static const _warrantyOptions = [6, 12, 24, 36, 48, 60];
  static const _warrantyLabels = {
    6: '٦ شهور',
    12: 'سنة',
    24: 'سنتين',
    36: '٣ سنوات',
    48: '٤ سنوات',
    60: '٥ سنوات',
  };

  final List<_QuoteLine> _lines = [];
  int? _warrantyMonths;
  bool _loaded = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final q = await ref.read(employeeQuoteProvider(widget.orderId).future);
      if (!mounted) return;
      setState(() {
        _warrantyMonths = q.warrantyMonths;
        for (final it in q.items) {
          _lines.add(_QuoteLine(
            kind: it['kind'] as String? ?? 'other',
            title: it['title'] as String? ?? '',
            qty: (it['qty'] as num?)?.toDouble() ?? 1,
            unitPrice: (it['unit_price'] as num?)?.toDouble(),
          ));
        }
        if (_lines.isEmpty) _lines.add(_QuoteLine());
        _loaded = true;
      });
    } catch (e) {
      // القراءة ممكن تفشل (شبكة، صلاحية، عمود) — الشاشة تقول السبب وتعيد
      // المحاولة بدل ما تفضل على التحميل أو ترمي استثناء من غير معالجة.
      if (!mounted) return;
      setState(() {
        _error = staffErrorMessage(e);
        _loaded = true;
      });
    }
  }

  double get _total => _lines.fold(
      0,
      (s, l) =>
          s + quoteLineTotal(qty: l.qty, unitPrice: l.unitPrice ?? 0));
  bool get _missingPrice =>
      _lines.any((l) => l.kind == 'material' && (l.unitPrice ?? 0) <= 0);

  /// أسماء البنود اللي من غير سعر، عشان الرسالة تقول أنهي بند بالظبط.
  List<String> get _linesWithoutPrice => [
        for (var i = 0; i < _lines.length; i++)
          if (_lines[i].kind == 'material' && (_lines[i].unitPrice ?? 0) <= 0)
            _lines[i].title.trim().isEmpty
                ? 'بند ${formatNumberAr(i + 1)}'
                : _lines[i].title.trim(),
      ];

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final items = [
        for (final l in _lines)
          if (l.title.trim().isNotEmpty)
            {
              'kind': l.kind,
              'title': l.title.trim(),
              'qty': l.qty,
              'unit_price': l.unitPrice ?? 0,
            },
      ];
      await staffSaveQuoteItems(
        requestId: widget.orderId,
        items: items,
      );
      if (_warrantyMonths != null) {
        await staffSetWarrantyMonths(widget.orderId, _warrantyMonths!);
      }
      ref.invalidate(employeeQuoteProvider(widget.orderId));
      if (mounted) {
        Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => EmployeeQuotePreviewScreen(orderId: widget.orderId),
        ));
      }
    } catch (e) {
      if (mounted) setState(() => _error = staffErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickMaterial() async {
    final List<Map<String, dynamic>> mats;
    try {
      mats = await ref.read(employeeMaterialsProvider.future);
    } catch (e) {
      if (mounted) {
        setState(() => _error = staffErrorMessage(e));
      }
      return;
    }
    if (!mounted || mats.isEmpty) return;
    final picked = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final m in mats)
              ListTile(
                title: Text('${m['code']} · ${m['name_ar']}',
                    style: StaffText.of(context).cardBody),
                subtitle: Text(
                  'لوح ${formatEgpAr((m['board_price'] as num?)?.toDouble() ?? 0)} · ${m['price_unit'] ?? ''}',
                  style: StaffText.of(context).sheetKey,
                ),
                onTap: () => Navigator.of(ctx).pop(m),
              ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _lines.add(_QuoteLine(
        kind: 'material',
        title: '${picked['code']} · ${picked['name_ar']}',
        qty: 1,
        unitPrice: (picked['board_price'] as num?)?.toDouble(),
      ));
    });
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(employeeOrderDetailProvider(widget.orderId)).valueOrNull;
    final o = d?.order;
    return StaffScaffold(
      appBar: StaffAppBar(
        title: 'كتابة السعر',
        subtitle: o == null ? '' : '${o.orderNumber} · ${o.customerName}',
        onClose: () => Navigator.of(context).maybePop(),
      ),
      body: StaffBody(children: [
        if (!_loaded)
          const StaffLoadingTable(rows: 5)
        else if (_error != null) ...[
          StaffErrorState(
            message: _error!,
            onRetry: () {
              setState(() => _loaded = false);
              _load();
            },
          ),
        ] else ...[
          if (_missingPrice)
            StaffNote(
              text:
                  'مش هينفع تبعت العرض وفيه بند خامة من غير سعر'
                  '${_linesWithoutPrice.isEmpty ? '' : ' (${_linesWithoutPrice.join(' · ')})'}.'
                  ' سجّل سعرها عند مسؤول الموارد، والسعر بيظهر هنا لوحده.',
            ),
          for (var i = 0; i < _lines.length; i++)
            _LineEditor(
              key: ObjectKey(_lines[i]),
              line: _lines[i],
              kinds: _kinds,
              kindLabels: _kindLabels,
              onChanged: () => setState(() {}),
              onRemove: _lines.length > 1
                  ? () => setState(() => _lines.removeAt(i))
                  : null,
            ),
          StaffButton(
            label: 'خامة من الكتالوج',
            kind: StaffButtonKind.secondary,
            onPressed: _pickMaterial,
          ),
          const SizedBox(height: 8),
          StaffButtonRow(children: [
            StaffButton(
              label: '+ بند',
              kind: StaffButtonKind.tertiary,
              expand: false,
              onPressed: () =>
                  setState(() => _lines.add(_QuoteLine())),
            ),
          ]),
          const SizedBox(height: 16),
          StaffKeyValueCard(
            title: 'سعر اللوح من الموارد · البيع بخط إيدك · الهامش مش ظاهر هنا.',
            rows: [
              StaffKeyValue(
                label: 'المجموع',
                value: '${formatEgpAr(_total)}',
                bold: true,
              ),
            ],
          ),
          const SizedBox(height: 16),
          const StaffSectionHeader(title: 'الضمان'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in _warrantyOptions)
                StaffChip(
                  label: _warrantyLabels[m]!,
                  selected: _warrantyMonths == m,
                  onTap: () => setState(() => _warrantyMonths = m),
                ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            StaffNote(text: _error!),
          ],
          const SizedBox(height: 24),
          StaffButton(
            label: _missingPrice ? 'سعر ناقص' : 'كمّل عرض السعر',
            onPressed: (_busy || _missingPrice) ? null : _save,
          ),
          const SizedBox(height: 8),
        ],
      ]),
    );
  }
}

class _LineEditor extends StatefulWidget {
  const _LineEditor({
    super.key,
    required this.line,
    required this.kinds,
    required this.kindLabels,
    required this.onChanged,
    this.onRemove,
  });
  final _QuoteLine line;
  final List<String> kinds;
  final Map<String, String> kindLabels;
  final VoidCallback onChanged;
  final VoidCallback? onRemove;

  @override
  State<_LineEditor> createState() => _LineEditorState();
}

/// الكنترولرز بتتعمل مرة واحدة لكل بند — لو اتعملت في build الكيرسور بيروح
/// لآخر السطر مع كل حرف.
class _LineEditorState extends State<_LineEditor> {
  late final TextEditingController _title;
  late final TextEditingController _qty;
  late final TextEditingController _price;

  @override
  void initState() {
    super.initState();
    final l = widget.line;
    _title = TextEditingController(text: l.title);
    _qty = TextEditingController(text: _qtyText(l.qty));
    _price = TextEditingController(
        text: l.unitPrice == null ? '' : l.unitPrice!.toStringAsFixed(0));
  }

  @override
  void dispose() {
    _title.dispose();
    _qty.dispose();
    _price.dispose();
    super.dispose();
  }

  static String _qtyText(double qty) =>
      qty == qty.roundToDouble() ? qty.toInt().toString() : '$qty';

  @override
  Widget build(BuildContext context) {
    final line = widget.line;
    return StaffCard(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: line.kind,
                  decoration: const InputDecoration(isDense: true),
                  items: [
                    for (final k in widget.kinds)
                      DropdownMenuItem(value: k, child: Text(widget.kindLabels[k]!)),
                  ],
                  onChanged: (v) {
                    line.kind = v ?? 'other';
                    widget.onChanged();
                  },
                ),
              ),
              if (widget.onRemove != null)
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: widget.onRemove,
                ),
            ],
          ),
          TextField(
            controller: _title,
            onChanged: (v) {
              line.title = v;
              widget.onChanged();
            },
            style: StaffText.of(context).cardBody,
            decoration: const InputDecoration(hintText: 'اسم البند'),
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _qty,
                  keyboardType: TextInputType.number,
                  onChanged: (v) {
                    line.qty = double.tryParse(v) ?? 1;
                    widget.onChanged();
                  },
                  decoration: const InputDecoration(hintText: 'الكمية'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _price,
                  keyboardType: TextInputType.number,
                  onChanged: (v) {
                    line.unitPrice = double.tryParse(v);
                    widget.onChanged();
                  },
                  decoration:
                      const InputDecoration(hintText: 'سعر البيع'),
                ),
              ),
            ],
          ),
          if (line.kind == 'material' && (line.unitPrice ?? 0) <= 0)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'البند ده من غير سعر — العرض مش هينفع يتبعت وإجماليه صفر.',
                style: StaffText.of(context).cardKey,
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// E-11 عرض السعر قبل الإرسال → staff_send_quote
// ---------------------------------------------------------------------------

class EmployeeQuotePreviewScreen extends ConsumerWidget {
  const EmployeeQuotePreviewScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final doc = ref.watch(staffQuoteDocProvider(orderId));
    final draft = ref.watch(employeeQuoteProvider(orderId)).valueOrNull;
    final d = ref.watch(employeeOrderDetailProvider(orderId)).valueOrNull;
    final o = d?.order;
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: doc,
      title: 'عرض السعر قبل الإرسال',
      loadingRows: 5,
      onClose: staffClose(context),
      subtitleOf: (m) => (m['offer_number']?.toString().isNotEmpty ?? false)
          ? m['offer_number'].toString()
          : (o?.orderNumber ?? ''),
      children: (m) {
        final items = (m['items'] as List? ?? const []);
        final materials = (m['materials'] as List? ?? const []);
        final company = (m['company'] as Map?) ?? const {};
        final confidence = switch (m['pricing_confidence']?.toString()) {
          'confirmed' => 'تسعير مؤكد',
          'estimate' => 'تسعير تقديري',
          _ => '—',
        };
        String text(String key) {
          final v = m[key]?.toString().trim() ?? '';
          return v.isEmpty ? '—' : v;
        }

        double? numOf(String key) => (m[key] as num?)?.toDouble();
        String dateOf(String key) =>
            formatDateArOr(text(key) == '—' ? null : text(key));

        return [
          StaffKeyValueCard(
            title: 'العرض',
            rows: [
              StaffKeyValue(label: 'رقم العرض', value: text('offer_number')),
              StaffKeyValue(label: 'الأوضة', value: text('room_name')),
              StaffKeyValue(label: 'العميل', value: text('client_name')),
              StaffKeyValue(label: 'التليفون', value: text('client_phone')),
              StaffKeyValue(label: 'العنوان', value: text('address')),
              StaffKeyValue(label: 'اتعمل في', value: dateOf('issued_at')),
              StaffKeyValue(label: 'صالح لحد', value: dateOf('valid_until')),
              StaffKeyValue(label: 'الحالة', value: text('version_status')),
            ],
          ),
          const SizedBox(height: 8),
          StaffTable(
            columns: const [
              StaffTableColumn(header: 'البند', flex: 3),
              StaffTableColumn(header: 'الكمية', flex: 1),
              StaffTableColumn(header: 'الوحدة', flex: 1),
              StaffTableColumn(header: 'الإجمالي', flex: 1),
            ],
            rows: [
              for (final i in items)
                [
                  Text(
                    [
                      (i as Map)['title']?.toString() ?? '',
                      if ((i['basis_line']?.toString() ?? '').isNotEmpty)
                        i['basis_line'].toString(),
                    ].join(' · '),
                    style: StaffText.of(context).tableBody,
                  ),
                  Text('${i['quantity'] ?? ''}',
                      style: StaffText.of(context).tableBody),
                  Text(i['unit']?.toString() ?? '—',
                      style: StaffText.of(context).tableBody),
                  StaffLtrText(
                      formatEgpAr((i['line_total'] as num?)?.toDouble()),
                      style: StaffText.of(context).tableAmount),
                ],
            ],
          ),
          if (materials.isNotEmpty) ...[
            const SizedBox(height: 8),
            StaffKeyValueCard(
              title: 'الخامات',
              rows: [
                for (final mat in materials)
                  StaffKeyValue(
                    label: (mat as Map)['code']?.toString() ?? '',
                    value: '${mat['name'] ?? ''} · ${mat['kind'] ?? ''}',
                  ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          StaffKeyValueCard(
            title: 'الإجماليات',
            rows: [
              StaffKeyValue(
                  label: 'البنود', value: formatEgpAr(numOf('subtotal'))),
              StaffKeyValue(
                  label: 'النقل', value: formatEgpAr(numOf('transport'))),
              StaffKeyValue(
                  label: 'التركيب', value: formatEgpAr(numOf('installation'))),
              StaffKeyValue(
                  label: 'الإجمالي',
                  value: formatEgpAr(numOf('total')),
                  bold: true),
              StaffKeyValue(
                label: 'المقدم',
                value: numOf('deposit_egp') == null
                    ? '—'
                    : '${formatEgpAr(numOf('deposit_egp'))}${m['deposit_percent'] != null ? ' · ٪${m['deposit_percent']}' : ''}',
              ),
              StaffKeyValue(
                  label: 'الباقي', value: formatEgpAr(numOf('balance_egp'))),
              if (numOf('pay_first_egp') != null)
                StaffKeyValue(
                  label: 'الدفعات',
                  value:
                      '${formatEgpAr(numOf('pay_first_egp'))} / ${formatEgpAr(numOf('pay_making_egp'))} / ${formatEgpAr(numOf('pay_delivery_egp'))}',
                ),
            ],
          ),
          const SizedBox(height: 8),
          StaffKeyValueCard(
            title: 'الشروط',
            rows: [
              StaffKeyValue(
                  label: 'مدة التنفيذ', value: text('execution_period')),
              StaffKeyValue(label: 'الضمان', value: text('warranty_terms')),
              StaffKeyValue(label: 'الدفع', value: text('terms_ar')),
              StaffKeyValue(label: 'غير مشمول', value: text('exclusions')),
              StaffKeyValue(label: 'الضريبة', value: text('vat_note')),
              StaffKeyValue(label: 'درجة التسعير', value: confidence),
            ],
          ),
          if (company.isNotEmpty) ...[
            const SizedBox(height: 8),
            StaffKeyValueCard(
              title: 'الشركة',
              rows: [
                StaffKeyValue(
                    label: 'الاسم', value: company['name']?.toString() ?? '—'),
                StaffKeyValue(
                    label: 'العنوان',
                    value: company['address']?.toString() ?? '—'),
                StaffKeyValue(
                    label: 'التليفونات',
                    value:
                        '${company['phone1'] ?? ''} · ${company['phone2'] ?? ''}'),
              ],
            ),
          ],
          const SizedBox(height: 8),
          const StaffNote(
            text:
                'ده نفس مستند العرض اللي العميل بيقراه بالحرف — نفس الدالة ونفس الحقول.',
          ),
          if (draft != null &&
              draft.items.any((i) => (i['id'] as String?) != null)) ...[
            const SizedBox(height: 16),
            const StaffSectionHeader(title: 'فحص البنود · للستاف'),
            const SizedBox(height: 8),
            for (final i in draft.items)
              if ((i['id'] as String?) != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: StaffCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(i['title'] as String? ?? '',
                            style: StaffText.of(context).cardTitle),
                        const SizedBox(height: 4),
                        Text(
                          'الإتاحة: ${_availabilityAr(i['availability_status'] as String?)}'
                          ' · الجدوى: ${_feasibilityAr(i['feasibility_status'] as String?)}',
                          style: StaffText.of(context).cardKey,
                        ),
                        const SizedBox(height: 8),
                        StaffButtonRow(children: [
                          Expanded(
                            child: StaffButton(
                              label: 'متاح',
                              kind: StaffButtonKind.secondary,
                              onPressed: () => _setCheck(context, ref,
                                  i['id'] as String, 'availability',
                                  'available_in_stock'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: StaffButton(
                              label: 'مش متاح',
                              kind: StaffButtonKind.tertiary,
                              onPressed: () => _setCheck(context, ref,
                                  i['id'] as String, 'availability', 'unavailable'),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 8),
                        StaffButtonRow(children: [
                          Expanded(
                            child: StaffButton(
                              label: 'ممكن تنفيذه',
                              kind: StaffButtonKind.secondary,
                              onPressed: () => _setCheck(context, ref,
                                  i['id'] as String, 'feasibility', 'feasible'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: StaffButton(
                              label: 'مش ممكن',
                              kind: StaffButtonKind.tertiary,
                              onPressed: () => _setCheck(context, ref,
                                  i['id'] as String, 'feasibility', 'not_feasible'),
                            ),
                          ),
                        ]),
                      ],
                    ),
                  ),
                ),
          ],
        ];
      },
    );
  }

  Future<void> _setCheck(
    BuildContext context,
    WidgetRef ref,
    String itemId,
    String kind,
    String status,
  ) async {
    try {
      await staffSetItemCheck(
        itemId: itemId,
        kind: kind,
        status: status,
      );
      ref.invalidate(employeeQuoteProvider(orderId));
    } catch (e) {
      if (context.mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    }
  }
}

class EmployeeQuoteSentScreen extends ConsumerWidget {
  const EmployeeQuoteSentScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(employeeOrderDetailProvider(orderId)).valueOrNull;
    final o = d?.order;
    return StaffScaffold(
      appBar: StaffAppBar(
        title: 'عرض السعر اتبعت',
        subtitle: o == null ? '' : o.orderNumber,
        onClose: () => Navigator.of(context).maybePop(),
      ),
      body: StaffBody(children: [
        const StaffNote(
          text: 'عرض السعر اتبعت للعميل',
          kind: StaffNoteKind.green,
        ),
        const SizedBox(height: 16),
        StaffKeyValueCard(
          title: 'السجل',
          rows: [
            StaffKeyValue(label: 'كتب السعر', value: 'النهاردة'),
            StaffKeyValue(label: 'راجع البنود', value: 'النهاردة'),
            StaffKeyValue(label: 'اتبعت للعميل', value: 'النهاردة'),
            StaffKeyValue(label: 'العميل شاف العرض', value: '—'),
          ],
        ),
        const SizedBox(height: 24),
        StaffButton(
          label: 'تم',
          onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
        ),
      ]),
    );
  }
}

String _availabilityAr(String? v) => switch (v) {
      'available_in_catalog' => 'موجود في الكتالوج',
      'available_in_stock' => 'متاح في المخزن',
      'available_from_supplier' => 'متاح من المورد',
      'pending_verification' => 'محتاج تأكيد',
      'unavailable' => 'مش متاح',
      'discontinued' => 'اتوقف',
      'alternative_suggested' => 'فيه بديل',
      _ => 'لسه مااتفحصش',
    };

String _feasibilityAr(String? v) => switch (v) {
      'feasible' => 'ممكن تنفيذه',
      'feasible_with_conditions' => 'ممكن بشرط',
      'requires_technical_review' => 'محتاج مراجعة فنية',
      'requires_design_modification' => 'محتاج تعديل تصميم',
      'not_feasible_current_capabilities' => 'مش ممكن حاليًا',
      'pending_approval' => 'محتاج موافقة',
      _ => 'لسه مااتفحصش',
    };
