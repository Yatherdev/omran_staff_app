import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/formatters.dart';
import '../../../data/auth_repository.dart';
import '../../../core/theme/theme.dart';
import '../../../core/theme/theme.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_overlays.dart';
import '../staff_labels.dart';
import '../staff_scaffold.dart';
import '../staff_toast.dart';
import 'employee_repository.dart';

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
  }

  double get _total => _lines.fold(
      0, (s, l) => s + l.qty * (l.unitPrice ?? 0));
  bool get _missingPrice =>
      _lines.any((l) => l.kind == 'material' && (l.unitPrice ?? 0) <= 0);

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final client = Supabase.instance.client;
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
      await client.rpc('staff_save_quote', params: {
        'p_request_id': widget.orderId,
        'p_items': items,
      });
      if (_warrantyMonths != null) {
        await client
            .from('requests')
            .update({'warranty_months': _warrantyMonths})
            .eq('id', widget.orderId);
      }
      ref.invalidate(employeeQuoteProvider(widget.orderId));
      if (mounted) {
        Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => EmployeeQuotePreviewScreen(orderId: widget.orderId),
        ));
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'حصل خطأ: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickMaterial() async {
    final mats = await ref.read(employeeMaterialsProvider.future);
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
                  'لوح ${formatEgpAr((m['board_price_egp'] as num?)?.toDouble() ?? 0)} ج.م · ${m['unit'] ?? ''}',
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
        unitPrice: (picked['board_price_egp'] as num?)?.toDouble(),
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
        else ...[
          if (_missingPrice)
            const StaffNote(
              text:
                  'مش هينفع تبعت العرض فيه خامة من غير سعر في الموارد. سجّل سعرها عند مسؤول الموارد، والسعر بيظهر هنا لوحده.',
            ),
          for (var i = 0; i < _lines.length; i++)
            _LineEditor(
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
                value: '${formatEgpAr(_total)} ج.م',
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

class _LineEditor extends StatelessWidget {
  const _LineEditor({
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
  Widget build(BuildContext context) {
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
                    for (final k in kinds)
                      DropdownMenuItem(value: k, child: Text(kindLabels[k]!)),
                  ],
                  onChanged: (v) {
                    line.kind = v ?? 'other';
                    onChanged();
                  },
                ),
              ),
              if (onRemove != null)
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: onRemove,
                ),
            ],
          ),
          TextField(
            controller: TextEditingController(text: line.title)
              ..selection = TextSelection.collapsed(offset: line.title.length),
            onChanged: (v) {
              line.title = v;
              onChanged();
            },
            style: StaffText.of(context).cardBody,
            decoration: const InputDecoration(hintText: 'اسم البند'),
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: TextEditingController(
                          text: line.qty == line.qty.roundToDouble()
                              ? line.qty.toInt().toString()
                              : '${line.qty}')
                        ..selection = TextSelection.collapsed(
                            offset: line.qty.toString().length),
                  keyboardType: TextInputType.number,
                  onChanged: (v) {
                    line.qty = double.tryParse(v) ?? 1;
                    onChanged();
                  },
                  decoration: const InputDecoration(hintText: 'الكمية'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: TextEditingController(
                          text: line.unitPrice == null
                              ? ''
                              : line.unitPrice!.toStringAsFixed(0))
                        ..selection = TextSelection.collapsed(
                            offset: (line.unitPrice ?? 0)
                                .toStringAsFixed(0)
                                .length),
                  keyboardType: TextInputType.number,
                  onChanged: (v) {
                    line.unitPrice = double.tryParse(v);
                    onChanged();
                  },
                  decoration:
                      const InputDecoration(hintText: 'سعر البيع'),
                ),
              ),
            ],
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
    final q = ref.watch(employeeQuoteProvider(orderId));
    final d = ref.watch(employeeOrderDetailProvider(orderId)).valueOrNull;
    final o = d?.order;
    return StaffAsyncScaffold<QuoteDraft>(
      value: q,
      title: 'عرض السعر قبل الإرسال',
      loadingRows: 5,
      onClose: staffClose(context),
      subtitleOf: (draft) => o?.orderNumber ?? '',
      children: (draft) {
        final total = draft.items.fold<double>(
            0,
            (s, i) =>
                s +
                ((i['qty'] as num?)?.toDouble() ?? 1) *
                    ((i['unit_price'] as num?)?.toDouble() ?? 0));
        final deposit = total * draft.depositPercent / 100;
        final remaining = total - deposit;
        final warrantyLabel = draft.warrantyMonths == null
            ? '—'
            : warrantyMonthsAr(draft.warrantyMonths!);
        return [
          StaffKeyValueCard(
              title: '',
              rows: [
                StaffKeyValue(
                    label: 'الإجمالي',
                    value: '${formatEgpAr(total)} ج.م',
                    bold: true),
                StaffKeyValue(
                  label: 'المقدمة',
                  value:
                      '${formatEgpAr(deposit)} · ٪${draft.depositPercent} من الإعدادات',
                ),
                StaffKeyValue(
                    label: 'الباقي',
                    value: '${formatEgpAr(remaining)} · عند التسليم'),
                StaffKeyValue(label: 'الضمان', value: warrantyLabel),
              ],
            ),
            const SizedBox(height: 16),
            StaffTable(
              columns: const [
                StaffTableColumn(header: 'البند', flex: 3),
                StaffTableColumn(header: 'الكمية', flex: 1),
                StaffTableColumn(header: 'السعر', flex: 1),
                StaffTableColumn(header: 'الإجمالي', flex: 1),
              ],
              rows: [
                for (final i in draft.items)
                  [
                    Text(i['title'] as String? ?? '',
                        style: StaffText.of(context).tableBody),
                    Text('${i['qty'] ?? 1}', style: StaffText.of(context).tableBody),
                    StaffLtrText(
                        formatEgpAr(
                            (i['unit_price'] as num?)?.toDouble() ?? 0),
                        style: StaffText.of(context).tableAmount),
                    StaffLtrText(
                        formatEgpAr(
                            ((i['qty'] as num?)?.toDouble() ?? 1) *
                                ((i['unit_price'] as num?)?.toDouble() ?? 0)),
                        style: StaffText.of(context).tableAmount),
                  ],
              ],
            ),
            const SizedBox(height: 8),
            const StaffNote(text: 'عرض سعر مسودة'),
            if (draft.items.any((i) => (i['id'] as String?) != null)) ...[
              const SizedBox(height: 16),
              const StaffSectionHeader(title: 'فحص البنود'),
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
                                onPressed: () => _setCheck(
                                  context,
                                  ref,
                                  i['id'] as String,
                                  'availability',
                                  'available_in_stock',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: StaffButton(
                                label: 'مش متاح',
                                kind: StaffButtonKind.tertiary,
                                onPressed: () => _setCheck(
                                  context,
                                  ref,
                                  i['id'] as String,
                                  'availability',
                                  'unavailable',
                                ),
                              ),
                            ),
                          ]),
                          const SizedBox(height: 8),
                          StaffButtonRow(children: [
                            Expanded(
                              child: StaffButton(
                                label: 'ممكن تنفيذه',
                                kind: StaffButtonKind.secondary,
                                onPressed: () => _setCheck(
                                  context,
                                  ref,
                                  i['id'] as String,
                                  'feasibility',
                                  'feasible',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: StaffButton(
                                label: 'مش ممكن',
                                kind: StaffButtonKind.tertiary,
                                onPressed: () => _setCheck(
                                  context,
                                  ref,
                                  i['id'] as String,
                                  'feasibility',
                                  'not_feasible_current_capabilities',
                                ),
                              ),
                            ),
                          ]),
                        ],
                      ),
                    ),
                  ),
            ],
            const SizedBox(height: 24),
            StaffButton(
              label: 'ابعت للعميل',
              onPressed: draft.versionId == null
                  ? null
                  : () async {
                      try {
                        await Supabase.instance.client
                            .rpc('staff_send_quote',
                                params: {'p_version_id': draft.versionId})
                            .timeout(const Duration(seconds: 20));
                        ref.invalidate(employeeQuoteProvider(orderId));
                        ref.invalidate(employeeOrderDetailProvider(orderId));
                        ref.invalidate(employeeOrdersProvider);
                        if (context.mounted) {
                          Navigator.of(context).pushReplacement(
                              MaterialPageRoute(
                                  builder: (_) => EmployeeQuoteSentScreen(
                                      orderId: orderId)));
                        }
                      } catch (e) {
                        if (context.mounted) {
                          staffToast(context, staffErrorMessage(e),
                              kind: StaffToastKind.error);
                        }
                      }
                    },
            ),
            const SizedBox(height: 8),
            Center(
              child: StaffButton(
                label: 'تعديل البنود',
                kind: StaffButtonKind.tertiary,
                expand: false,
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) =>
                      EmployeeQuoteEditorScreen(orderId: orderId),
                )),
              ),
            ),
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
      await Supabase.instance.client.rpc('staff_set_item_check', params: {
        'p_quote_item_id': itemId,
        'p_kind': kind,
        'p_status': status,
      }).timeout(const Duration(seconds: 20));
      ref.invalidate(employeeQuoteProvider(orderId));
    } catch (e) {
      if (context.mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    }
  }

  static void _noop() {}
}

// ---------------------------------------------------------------------------
// E-12 عرض السعر اتبعت
// ---------------------------------------------------------------------------

class EmployeeQuoteSentScreen extends ConsumerWidget {
  const EmployeeQuoteSentScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final q = ref.watch(employeeQuoteProvider(orderId)).valueOrNull;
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
