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
import '../staff_overlays.dart';
import '../staff_scaffold.dart';
import 'manager_repository.dart';
import '../staff_labels.dart';


import '../staff_toast.dart';
/// M-13 طلب · التفاصيل
class ManagerStatusChangeScreen extends ConsumerStatefulWidget {
  const ManagerStatusChangeScreen(
      {super.key, required this.orderId, required this.currentStatus});
  final String orderId;
  final String currentStatus;

  @override
  ConsumerState<ManagerStatusChangeScreen> createState() =>
      _ManagerStatusChangeScreenState();
}

class _ManagerStatusChangeScreenState
    extends ConsumerState<ManagerStatusChangeScreen> {
  String? _to;
  final _reason = TextEditingController();
  bool _busy = false;

  /// Allowed next states per transition_request_status machine.
  static const _allowed = {
    'submitted': ['in_review', 'awaiting_customer', 'cancelled'],
    'in_review': ['awaiting_customer', 'quoted', 'cancelled'],
    'awaiting_customer': ['in_review', 'quoted', 'cancelled'],
    'quoted': ['negotiating', 'awaiting_contract', 'in_review', 'cancelled'],
    'negotiating': ['quoted', 'awaiting_contract', 'cancelled'],
    'verification_requested': ['awaiting_contract', 'quoted', 'cancelled'],
    'awaiting_contract': ['contracted', 'cancelled'],
    'contracted': ['in_production', 'cancelled'],
    'in_production': ['ready_for_delivery', 'cancelled'],
    'ready_for_delivery': ['delivered'],
    'delivered': ['closed'],
  };

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final options = _allowed[widget.currentStatus] ?? const <String>[];
    final d = ref.watch(managerOrderProvider(widget.orderId));
    final m0 = d.valueOrNull ?? const {};
    final o0 = m0['order'] as Map? ?? const {};
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: d,
      title: 'تغيير الحالة',
      subtitle: o0['order_number']?.toString() ?? '',
      loadingRows: 3,
      children: (m) {
        final history = m['history'] as List? ?? const [];
        return [
            if (history.isNotEmpty)
              StaffTable(
                columns: const [
                  StaffTableColumn(header: 'الحالة', flex: 2),
                  StaffTableColumn(header: 'التاريخ', flex: 3),
                ],
                rows: [
                  for (final h in history)
                    [
                      staffCellText(context, statusLabelAr((h as Map)['to_status'])),
                      staffCellText(context, 
                          '${h['created_at'] ?? ''} · ${(h['profiles'] as Map?)?['full_name'] ?? ''}'),
                    ],
                ],
              ),
            const SizedBox(height: 16),
            StaffCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('الحالة الجديدة', style: StaffText.of(context).cardTitle),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in options)
                        StaffChip(
                          label: statusLabelAr(s),
                          selected: _to == s,
                          onTap: () => setState(() => _to = s),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _reason,
                    decoration: const InputDecoration(
                        hintText: 'السبب (اختياري)'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            StaffButton(
              label: 'تأكيد التغيير',
              onPressed: _to == null || _busy
                  ? null
                  : () async {
                      setState(() => _busy = true);
                      try {
                        await Supabase.instance.client.rpc(
                            'transition_request_status',
                            params: {
                              'p_request_id': widget.orderId,
                              'p_to': _to,
                              'p_reason': _reason.text.trim().isEmpty
                                  ? null
                                  : _reason.text.trim(),
                            });
                        ref.invalidate(managerOrderProvider(widget.orderId));
                        ref.invalidate(managerOrdersProvider);
                        if (context.mounted) Navigator.of(context).pop();
                      } catch (e) {
                        if (context.mounted) {
                          staffToast(context, 'فشل: ${staffErrorMessage(e)}', kind: StaffToastKind.error);
                        }
                      } finally {
                        if (mounted) setState(() => _busy = false);
                      }
                    },
            ),
        ];
      },
    );
  }

  static void _noop() {}
}

/// M-17 رفض الطلب — نفس آلة الحالات، وجهة «ملغي» أو «مرفوض».
class ManagerRejectScreen extends ConsumerStatefulWidget {
  const ManagerRejectScreen(
      {super.key, required this.orderId, required this.currentStatus});
  final String orderId;
  final String currentStatus;

  @override
  ConsumerState<ManagerRejectScreen> createState() =>
      _ManagerRejectScreenState();
}

class _ManagerRejectScreenState
    extends ConsumerState<ManagerRejectScreen> {
  String _reason = 'خارج نطاق التنفيذ';
  final _note = TextEditingController();
  bool _busy = false;

  static const _reasons = [
    'خارج نطاق التنفيذ',
    'المقاسات أكبر من طاقة الشركة',
    'السعر أعلى من الميزانية',
    'العميل أجّل',
  ];

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StaffScaffold(
      appBar: StaffAppBar(
        title: 'رفض الطلب',
        subtitle: 'رفض مع سبب',
        onClose: () => Navigator.of(context).maybePop(),
      ),
      body: StaffBody(children: [
        StaffCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('السبب', style: StaffText.of(context).cardTitle),
              const SizedBox(height: 8),
              for (final r in _reasons)
                RadioListTile<String>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(r, style: StaffText.of(context).cardBody),
                  value: r,
                  groupValue: _reason,
                  onChanged: (v) => setState(() => _reason = v ?? _reason),
                ),
              const SizedBox(height: 8),
              TextField(
                controller: _note,
                decoration: const InputDecoration(hintText: 'ملاحظة'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        StaffButton(
          label: 'تأكيد الرفض',
          kind: StaffButtonKind.destructive,
          onPressed: _busy
              ? null
              : () async {
                  setState(() => _busy = true);
                  try {
                    await Supabase.instance.client.rpc(
                        'transition_request_status',
                        params: {
                          'p_request_id': widget.orderId,
                          'p_to': 'cancelled',
                          'p_reason':
                              '$_reason${_note.text.trim().isEmpty ? '' : ' — ${_note.text.trim()}'}',
                        });
                    ref.invalidate(managerOrdersProvider);
                    if (context.mounted) Navigator.of(context).pop();
                  } catch (e) {
                    if (context.mounted) {
                      staffToast(context, 'فشل: ${staffErrorMessage(e)}', kind: StaffToastKind.error);
                    }
                  } finally {
                    if (mounted) setState(() => _busy = false);
                  }
                },
        ),
      ]),
    );
  }
}

/// M-18 دليل حالات الطلب — قراءة فقط
class ManagerStatusGuideScreen extends StatelessWidget {
  const ManagerStatusGuideScreen({super.key});

  static const _rows = [
    ('submitted', 'العميل بعت الطلب', 'العميل'),
    ('in_review', 'الموظف بيراجع المقاسات', 'موظف'),
    ('quoted', 'العرض اتبعت للعميل', 'موظف'),
    ('awaiting_contract', 'مستني توقيع العقد', 'العميل'),
    ('contracted', 'العقد اتوقّع', 'موظف'),
    ('in_production', 'التنفيذ بدأ', 'الإنتاج'),
    ('ready_for_delivery', 'خلص ومستني التسليم', 'الإنتاج'),
    ('delivered', 'اتسلّم للعميل', 'الإنتاج'),
  ];

  @override
  Widget build(BuildContext context) {
    return StaffScaffold(
      appBar: StaffAppBar(
          title: 'دليل حالات الطلب',
          onClose: () => Navigator.of(context).maybePop()),
      body: StaffBody(children: [
        StaffTable(
          columns: const [
            StaffTableColumn(header: 'الحالة', flex: 2),
            StaffTableColumn(header: 'معناها', flex: 3),
            StaffTableColumn(header: 'مين', flex: 1),
          ],
          rows: [
            for (final r in _rows)
              [
                staffCellText(context, statusLabelAr(r.$1)),
                staffCellText(context, r.$2),
                staffCellText(context, r.$3),
              ],
          ],
        ),
        const SizedBox(height: 12),
        const StaffNote(
          text:
              'الحالة بتتغيّر من الطلب نفسه، وكل تغيير بيتسجل في سجل الإجراءات باسم الموظف والوقت. عدد الحالات الرسمية ١٤.',
        ),
      ]),
    );
  }

  static void _noop() {}
}

/// M-20 عرض سعر · التفاصيل (للعرض الحالي للطلب)
class ManagerQuoteDetailScreen extends ConsumerWidget {
  const ManagerQuoteDetailScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(managerOrderProvider(orderId));
    final m0 = d.valueOrNull ?? const {};
    final o0 = m0['order'] as Map? ?? const {};
    final v0 = m0['version'] as Map?;
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: d,
      title: 'عرض سعر',
      subtitle: '${m0['customer_name'] ?? ''} · ${o0['order_number']}',
      loadingRows: 4,
      children: (m) {
        final v = m['version'] as Map?;
        final o = m['order'] as Map;
        if (v == null || v.isEmpty) {
          return const [StaffEmptyState(title: 'مفيش عرض سعر للطلب ده')];
        }
        final total = (v['total'] as num?)?.toDouble() ?? 0;
        final deposit = total * 0.4;
        return [
            StaffKeyValueCard(
              title: 'الإجماليات',
              rows: [
                StaffKeyValue(label: 'الإجمالي', value: formatEgpAr(total)),
                StaffKeyValue(
                    label: 'العربون',
                    value:
                        '${formatEgpAr(deposit)} · ٪٤٠ من الإعدادات'),
                StaffKeyValue(
                    label: 'المتبقي', value: formatEgpAr(total - deposit)),
                StaffKeyValue(
                    label: 'صالح حتى',
                    value: v['valid_until']?.toString() ?? '—'),
                StaffKeyValue(
                    label: 'الحالة', value: v['status']?.toString() ?? '—'),
              ],
            ),
            const SizedBox(height: 12),
            ManagerItemsTable(versionId: v['id'].toString()),
        ];
      },
    );
  }

  static void _noop() {}
}

/// Quote line items table + materials summary (shared by M-15/M-20/M-23).
class ManagerItemsTable extends ConsumerWidget {
  const ManagerItemsTable({super.key, required this.versionId});
  final String versionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(quoteItemsProvider(versionId));
    return StaffAsyncBody<List<Map<String, dynamic>>>(
      value: items,
      onRetry: () => ref.invalidate(quoteItemsProvider(versionId)),
      children: (list) {
        if (list.isEmpty) {
          return const [StaffEmptyState(title: 'مفيش بنود')];
        }
        final total = list.fold<double>(
            0, (s, i) => s + ((i['line_total'] as num?)?.toDouble() ?? 0));
        return [
          StaffTable(
            columns: const [
              StaffTableColumn(header: 'البند', flex: 3),
              StaffTableColumn(header: 'الكمية', flex: 1),
              StaffTableColumn(header: 'السعر', flex: 2),
              StaffTableColumn(header: 'الحالة', flex: 2),
            ],
            rows: [
              for (final i in list)
                [
                  staffCellName(context, i['title']?.toString() ?? ''),
                  staffCellText(context, '${i['qty'] ?? ''}'),
                  staffCellAmount(context, formatEgpAr(
                      (i['unit_price'] as num?)?.toDouble())),
                  staffCellText(context, _itemAvailLabel(
                      i['availability_status']?.toString())),
                ],
            ],
          ),
          const SizedBox(height: 12),
          StaffKeyValueCard(
            title: 'الملخص',
            rows: [
              StaffKeyValue(label: 'تكلفة المواد', value: formatEgpAr(total)),
            ],
          ),
        ];
      },
    );
  }
}
String _itemAvailLabel(String? s) => switch (s) {
      'available_in_catalog' || 'available_in_stock' => 'متوفر',
      'available_from_supplier' => 'من المورد',
      'pending_verification' => 'تحت التحقق',
      'unavailable' => 'ناقص',
      'discontinued' => 'متوقف',
      'alternative_suggested' => 'بديل مقترح',
      _ => '—',
    };