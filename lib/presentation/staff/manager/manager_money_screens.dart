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
import '../staff_labels.dart';
import '../staff_scaffold.dart';
import 'manager_repository.dart';
import '../staff_toast.dart';
class ManagerProofScreen extends ConsumerWidget {
  const ManagerProofScreen({super.key, required this.proofId});
  final String proofId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final proofs = ref.watch(managerProofsProvider);
    final list0 = proofs.valueOrNull ?? const <Map<String, dynamic>>[];
    final p0 = list0.firstWhere((x) => x['id'] == proofId,
        orElse: () => const {});
    final pay0 = p0['payment'] as Map? ?? const {};
    final amount0 = (pay0['amount_egp'] as num?)?.toDouble() ?? 0;
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: proofs,
      title: 'إثبات الدفع',
      subtitle: '${p0['order_number'] ?? ''} · ${formatEgpAr(amount0)}',
      loadingRows: 3,
      children: (list) {
        final p = list.firstWhere((x) => x['id'] == proofId,
            orElse: () => const {});
        if (p.isEmpty) {
          return const [StaffEmptyState(title: 'الإثبات مش موجود')];
        }
        final pay = p['payment'] as Map? ?? const {};
        final amount = (pay['amount_egp'] as num?)?.toDouble() ?? 0;
        final decided = p['state'] != 'under_review';
        return [
            StaffKeyValueCard(
              title: 'إثبات التحويل',
              rows: [
                StaffKeyValue(label: 'المبلغ', value: formatEgpAr(amount)),
                StaffKeyValue(
                    label: 'المرجع',
                    value: p['reference']?.toString() ?? '—'),
                StaffKeyValue(
                    label: 'من',
                    value:
                        '${p['customer_name'] ?? ''} · ${paymentMethodAr(pay['method']?.toString())}'),
                StaffKeyValue(
                    label: 'الطلب',
                    value:
                        '${p['order_number'] ?? ''} · ${pay['kind'] ?? ''}'),
              ],
            ),
            const SizedBox(height: 12),
            StaffSectionHeader(
                title: 'الصورة · ${p['state'] == 'approved' ? 'مثبتة' : p['state'] == 'rejected' ? 'ملغاة' : 'تحت المراجعة'}'),
            _ProofImage(path: p['storage_path']?.toString() ?? ''),
            const SizedBox(height: 16),
            if (!decided)
              StaffButtonRow(children: [
                Expanded(
                  child: StaffButton(
                    label: 'ارفض',
                    kind: StaffButtonKind.destructive,
                    onPressed: () => _review(context, ref, false),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StaffButton(
                    label: 'اعتمد',
                    onPressed: () => _review(context, ref, true),
                  ),
                ),
              ])
            else
              StaffNote(
                kind: p['state'] == 'approved'
                    ? StaffNoteKind.green
                    : StaffNoteKind.amber,
                text: p['state'] == 'approved'
                    ? 'الإثبات اتعتمد والدفعة اتحصّلت.'
                    : 'الإثبات اترفض.${p['reject_reason'] != null ? ' السبب: ${p['reject_reason']}' : ''}',
              ),
        ];
      },
    );
  }

  Future<void> _review(BuildContext context, WidgetRef ref, bool approve) async {
    try {
      await Supabase.instance.client.rpc('staff_review_payment_proof',
          params: {
            'p_proof_id': proofId,
            'p_approve': approve,
            'p_reason': null,
          });
      ref.invalidate(managerProofsProvider);
      ref.invalidate(managerPaymentsProvider);
    } catch (e) {
      if (context.mounted) {
        staffToast(context, 'فشل: ${staffErrorMessage(e)}', kind: StaffToastKind.error);
      }
    }
  }

  static void _noop() {}
}

class _ProofImage extends StatelessWidget {
  const _ProofImage({required this.path});
  final String path;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: Supabase.instance.client.storage
          .from('payment-proofs')
          .createSignedUrl(path, 3600),
      builder: (_, snap) {
        if (!snap.hasData) {
          return const SizedBox(
              height: 200, child: Center(child: CircularProgressIndicator()));
        }
        return ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.network(snap.data!, fit: BoxFit.contain),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// M-30 سجل الإثباتات
// ---------------------------------------------------------------------------

class ManagerProofsLogScreen extends ConsumerWidget {
  const ManagerProofsLogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final proofs = ref.watch(managerProofsProvider);
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: proofs,
      title: 'سجل الإثباتات',
      subtitle: 'كل الإثباتات',
      loadingRows: 5,
      children: (list) {
        final approved = list.where((p) => p['state'] == 'approved').length;
        final rejected = list.where((p) => p['state'] == 'rejected').length;
        return [
            StaffCountRow(span: staffCountSpan(context, [
              ('$approved مثبتة', true),
              ('$rejected ملغاة', rejected > 0),
            ])),
            StaffTable(
              columns: const [
                StaffTableColumn(header: 'الطلب', flex: 2),
                StaffTableColumn(header: 'العميل', flex: 3),
                StaffTableColumn(header: 'سجّلها', flex: 2),
                StaffTableColumn(header: 'الحالة', flex: 2),
              ],
              rows: [
                for (final p in list)
                  [
                    staffCellCode(context, p['order_number']?.toString() ?? '—'),
                    staffCellName(context, p['customer_name']?.toString() ?? '—'),
                    staffCellText(context, p['created_at']?.toString() ?? '—'),
                    StaffStatusChip(
                        label: p['state'] == 'approved'
                            ? 'مثبتة'
                            : p['state'] == 'rejected'
                                ? 'ملغاة'
                                : 'مراجعة',
                        tone: p['state'] == 'approved'
                            ? StaffChipTone.green
                            : p['state'] == 'rejected'
                                ? StaffChipTone.red
                                : StaffChipTone.amber),
                  ],
              ],
            ),
        ];
      },
    );
  }

  static void _noop() {}
}

// ---------------------------------------------------------------------------
// M-31 الاستردادات
// ---------------------------------------------------------------------------

class ManagerRefundsScreen extends ConsumerWidget {
  const ManagerRefundsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final refunds = ref.watch(managerRefundsProvider);
    final list0 = refunds.valueOrNull ?? const <Map<String, dynamic>>[];
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: refunds,
      title: 'الاستردادات',
      subtitle: '${list0.length} استرداد',
      loadingRows: 4,
      children: (list) {
        final total = list.fold<double>(
            0, (s, r) => s + ((r['amount_egp'] as num?)?.toDouble() ?? 0));
        return [
            StaffButton(
              label: 'سجّل استرداد',
              icon: Icons.undo,
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => const _RefundSheet(),
              ),
            ),
            const SizedBox(height: 12),
            StaffKpiStrip(items: [
              StaffKpi(label: 'إجمالي الاستردادات', value: formatEgpAr(total)),
            ]),
            const SizedBox(height: 16),
            StaffTable(
              columns: const [
                StaffTableColumn(header: 'الطلب', flex: 2),
                StaffTableColumn(header: 'السبب', flex: 3),
                StaffTableColumn(header: 'المبلغ', flex: 2),
                StaffTableColumn(header: 'الحالة', flex: 1),
              ],
              rows: [
                for (final r in list)
                  [
                    staffCellCode(context, r['order_number']?.toString() ?? '—'),
                    staffCellText(context, r['reason']?.toString() ?? ''),
                    staffCellAmount(context, formatEgpAr(
                        (r['amount_egp'] as num?)?.toDouble())),
                    staffCellText(context, 'اتردّ'),
                  ],
              ],
            ),
            const SizedBox(height: 12),
            const StaffNote(
              text:
                  'الاسترداد للمدير بس · بيتسجل باسمه في سجل الإجراءات.',
            ),
        ];
      },
    );
  }

  static void _noop() {}
}

// ---------------------------------------------------------------------------
// M-32 الهوامش · الطلبات
// ---------------------------------------------------------------------------

class ManagerMarginsScreen extends ConsumerWidget {
  const ManagerMarginsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quotes = ref.watch(managerQuotesProvider);
    final margins = ref.watch(managerQuoteMarginsProvider).valueOrNull ??
        const <String, double?>{};
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: quotes,
      title: 'الهوامش · الطلبات',
      subtitle: 'كل العروض',
      loadingRows: 6,
      children: (list) {
        return [
            StaffTable(
              columns: const [
                StaffTableColumn(header: 'الطلب', flex: 2),
                StaffTableColumn(header: 'المشروع', flex: 3),
                StaffTableColumn(header: 'البيع', flex: 2),
                StaffTableColumn(header: 'الهامش', flex: 1),
              ],
              rows: [
                for (final q in list)
                  [
                    staffCellCode(context, q['order_number']?.toString() ?? '—'),
                    staffCellName(context, q['customer_name']?.toString() ?? '—'),
                    staffCellAmount(context, formatEgpAr(
                        ((q['version'] as Map?)?['total'] as num?)
                            ?.toDouble())),
                    staffCellText(context, margins[q['id']?.toString()] != null
                        ? formatPercentAr(margins[q['id'].toString()]!,
                            decimals: 1)
                        : '—'),
                  ],
              ],
            ),
            const SizedBox(height: 12),
            const StaffNote(
              text:
                  'الحد الأدنى للهامش ٪٢٠ · أي طلب تحته بيظهر هنا تلقائي. التكلفة بتتحسب من quote_item_costs.',
            ),
        ];
      },
    );
  }

  static void _noop() {}
}

// ---------------------------------------------------------------------------
// M-33 الهوامش · بنود طلب
// ---------------------------------------------------------------------------

class ManagerMarginDetailScreen extends ConsumerWidget {
  const ManagerMarginDetailScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(managerOrderProvider(orderId));
    final m0 = d.valueOrNull ?? const {};
    final cat0 = m0['category_name']?.toString() ?? '';
    final o0 = m0['order'] as Map? ?? const {};
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: d,
      title: 'الهوامش · البنود',
      subtitle: '$cat0 · ${o0['order_number']}',
      loadingRows: 4,
      children: (m) {
        final v = m['version'] as Map?;
        if (v == null || v.isEmpty) {
          return const [StaffEmptyState(title: 'مفيش عرض سعر')];
        }
        return [
            _MarginTable(versionId: v['id'].toString()),
        ];
      },
    );
  }

  static void _noop() {}
}

class _MarginTable extends ConsumerWidget {
  const _MarginTable({required this.versionId});
  final String versionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(quoteItemsProvider(versionId));
    return StaffAsyncBody<List<Map<String, dynamic>>>(
      value: items,
      loadingRows: 4,
      children: (list) {
        final sell = list.fold<double>(
            0, (s, i) => s + ((i['line_total'] as num?)?.toDouble() ?? 0));
        return [Column(
          children: [
            StaffTable(
              columns: const [
                StaffTableColumn(header: 'البند', flex: 3),
                StaffTableColumn(header: 'البيع', flex: 2),
                StaffTableColumn(header: 'التكلفة', flex: 2),
                StaffTableColumn(header: 'الهامش', flex: 2),
              ],
              rows: [
                for (final i in list)
                  [
                    staffCellName(context, i['title']?.toString() ?? ''),
                    staffCellAmount(context, formatEgpAr(
                        (i['line_total'] as num?)?.toDouble())),
                    staffCellAmount(context, i['cost_total'] != null
                        ? formatEgpAr((i['cost_total'] as num).toDouble())
                        : '—'),
                    staffCellAmount(context, i['margin_pct'] != null
                        ? formatPercentAr(
                            (i['margin_pct'] as num).toDouble(),
                            decimals: 1)
                        : '—'),
                  ],
              ],
            ),
            const SizedBox(height: 12),
            StaffKeyValueCard(
              title: 'ملخص الطلب',
              rows: [
                StaffKeyValue(
                    label: 'إجمالي البيع', value: formatEgpAr(sell)),
                if (list.any((i) => i['cost_total'] != null))
                  StaffKeyValue(
                      label: 'الهامش',
                      value: formatPercentAr(
                          sell > 0
                              ? ((sell -
                                          list.fold<double>(
                                              0,
                                              (s, i) =>
                                                  s +
                                                  ((i['cost_total']
                                                              as num?)
                                                          ?.toDouble() ??
                                                      0))) /
                                      sell) *
                                  100
                              : null,
                          decimals: 1)),
              ],
            ),
          ],
        )];
      },
    );
  }
}

/// تسجيل استرداد: رقم الطلب → دفعة مدفوعة → مبلغ وسبب.
class _RefundSheet extends ConsumerStatefulWidget {
  const _RefundSheet();

  @override
  ConsumerState<_RefundSheet> createState() => _RefundSheetState();
}

class _RefundSheetState extends ConsumerState<_RefundSheet> {
  final _orderNo = TextEditingController();
  final _amount = TextEditingController();
  final _reason = TextEditingController();
  List<Map<String, dynamic>> _payments = const [];
  String? _paymentId;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _orderNo.dispose();
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final q = _orderNo.text.trim();
    if (q.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
      _payments = const [];
      _paymentId = null;
    });
    try {
      final client = Supabase.instance.client;
      final req = await client
          .from('requests')
          .select('id, order_number')
          .eq('order_number', q)
          .maybeSingle()
          .timeout(const Duration(seconds: 20));
      if (req == null) {
        setState(() => _error = 'مفيش طلب بالرقم ده');
        return;
      }
      final rows = await client
          .from('order_payments')
          .select('id, kind, amount_egp, state')
          .eq('request_id', req['id'])
          .eq('state', 'paid')
          .timeout(const Duration(seconds: 20));
      setState(() {
        _payments = [
          for (final r in rows as List) Map<String, dynamic>.from(r as Map),
        ];
        if (_payments.isEmpty) _error = 'مفيش دفعة مدفوعة على الطلب ده';
      });
    } catch (e) {
      setState(() => _error = staffErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final amount = double.tryParse(_amount.text.trim());
    final reason = _reason.text.trim();
    if (_paymentId == null) {
      setState(() => _error = 'اختار الدفعة');
      return;
    }
    if (amount == null || amount <= 0) {
      setState(() => _error = 'اكتب مبلغ صحيح');
      return;
    }
    if (reason.isEmpty) {
      setState(() => _error = 'اكتب سبب الاسترداد');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final client = Supabase.instance.client;
      await client.from('order_refunds').insert({
        'payment_id': _paymentId,
        'amount_egp': amount,
        'reason': reason,
        'created_by': client.auth.currentUser!.id,
      }).timeout(const Duration(seconds: 20));
      ref.invalidate(managerRefundsProvider);
      if (mounted) {
        staffToast(context, 'اتسجل الاسترداد', kind: StaffToastKind.ok);
        Navigator.of(context).maybePop();
      }
    } catch (e) {
      setState(() => _error = staffErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('تسجيل استرداد', style: StaffText.of(context).sectionTitle),
          const SizedBox(height: 12),
          TextField(
            controller: _orderNo,
            decoration: const InputDecoration(hintText: 'رقم الطلب'),
          ),
          const SizedBox(height: 8),
          StaffButton(
            label: 'دوّر على الدفعات',
            kind: StaffButtonKind.secondary,
            onPressed: _busy ? null : _search,
          ),
          if (_payments.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final p in _payments)
              RadioListTile<String>(
                value: p['id'] as String,
                groupValue: _paymentId,
                onChanged: (v) => setState(() => _paymentId = v),
                title: Text(
                    '${p['kind'] == 'deposit' ? 'مقدمة' : 'باقي'} · ${p['amount_egp']} ج.م'),
              ),
          ],
          const SizedBox(height: 8),
          TextField(
            controller: _amount,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(hintText: 'المبلغ'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _reason,
            maxLines: 2,
            decoration: const InputDecoration(hintText: 'سبب الاسترداد'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: StaffText.of(context).cardKey),
          ],
          const SizedBox(height: 12),
          StaffButton(
            label: 'سجّل',
            onPressed: _busy ? null : _save,
          ),
        ],
      ),
    );
  }
}
