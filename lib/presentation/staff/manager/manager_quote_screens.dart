import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/formatters.dart';
import '../../../data/auth_repository.dart';
import '../../theme/staff_type.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_scaffold.dart';
import 'manager_order_screens.dart';
import 'manager_repository.dart';
import '../staff_labels.dart';

import '../staff_toast.dart';
/// M-19 عروض السعر
class ManagerQuotesScreen extends ConsumerStatefulWidget {
  const ManagerQuotesScreen({super.key});

  @override
  ConsumerState<ManagerQuotesScreen> createState() =>
      _ManagerQuotesScreenState();
}

class _ManagerQuotesScreenState extends ConsumerState<ManagerQuotesScreen> {
  String _search = '';
  String _status = 'الكل';
  static const _statuses = ['الكل', 'draft', 'sent', 'accepted', 'rejected', 'expired'];

  @override
  Widget build(BuildContext context) {
    final quotes = ref.watch(managerQuotesProvider);
    final all = quotes.valueOrNull ?? const <Map<String, dynamic>>[];
    var list = all;
    if (_search.isNotEmpty) {
      list = list
          .where((q) =>
              (q['order_number']?.toString() ?? '').contains(_search))
          .toList();
    }
    if (_status != 'الكل') {
      list = list
          .where((q) => (q['version'] as Map?)?['status'] == _status)
          .toList();
    }
    final accepted = all.where((q) =>
        (q['version'] as Map?)?['status'] == 'accepted').length;
    final totalAccepted = all
        .where((q) => (q['version'] as Map?)?['status'] == 'accepted')
        .fold<double>(
            0,
            (s, q) =>
                s +
                (((q['version'] as Map?)?['total'] as num?)?.toDouble() ?? 0));
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: quotes,
      title: 'عروض السعر',
      subtitle: 'كل العروض',
      loadingRows: 6,
      onRetry: () => ref.invalidate(managerQuotesProvider),
      children: (_) => [
            StaffFilterBar(
              hint: 'ابحث برقم العرض',
              onChanged: (v) => setState(() => _search = v),
            ),
            const SizedBox(height: 8),
            StaffFilterChips(
              options: _statuses,
              selectedIndex: _statuses.indexOf(_status),
              onSelect: (i) => setState(() => _status = _statuses[i]),
            ),
            StaffCountRow(span: staffCountSpan([
              ('${list.length} عرض', true),
              ('$accepted مقبول', false),
              (accepted > 0 ? formatEgpAr(totalAccepted) : '', false),
            ])),
            StaffTable(
              columns: const [
                StaffTableColumn(header: 'العرض', flex: 2),
                StaffTableColumn(header: 'العميل', flex: 3),
                StaffTableColumn(header: 'الحالة', flex: 2),
                StaffTableColumn(header: 'الإجمالي', flex: 2),
              ],
              rows: [
                for (final q in list)
                  [
                    staffCellCode(q['order_number']?.toString() ?? '—'),
                    staffCellName(q['customer_name']?.toString() ?? '—'),
                    staffCellText(_quoteStatus(
                        (q['version'] as Map?)?['status'])),
                    staffCellAmount(formatEgpAr(
                        ((q['version'] as Map?)?['total'] as num?)
                            ?.toDouble())),
                  ],
              ],
            ),
      ],
    );
  }

  static void _noop() {}
}

String _quoteStatus(String? s) => switch (s) {
      'draft' => 'مسودة',
      'sent' => 'اتبعت',
      'accepted' => 'مقبول',
      'rejected' => 'مرفوض',
      'expired' => 'منتهي',
      'superseded' => 'متبدل',
      _ => '—',
    };

/// M-21 الإتاحة — مواعيد الورشة من get_free_booking_slots
class ManagerAvailabilityScreen extends ConsumerWidget {
  const ManagerAvailabilityScreen({super.key, this.orderId});
  final String? orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final slots = ref.watch(managerSlotsProvider);
    final list0 = slots.valueOrNull ?? const <Map<String, dynamic>>[];
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: slots,
      title: 'الإتاحة',
      subtitle: orderId ?? '',
      loadingRows: 5,
      children: (list) => [
          if (list.isEmpty)
            const StaffEmptyState(title: 'مفيش فتحات متاحة')
          else
            StaffTable(
              columns: const [
                StaffTableColumn(header: 'اليوم', flex: 3),
                StaffTableColumn(header: 'الشركة', flex: 2),
                StaffTableColumn(header: 'الفتحات', flex: 1),
              ],
              rows: [
                for (final s in list)
                  [
                    staffCellText(s['label']?.toString() ?? ''),
                    staffCellText(s['free'] == true ? 'متاح' : 'ممتلئ'),
                    staffCellText('${s['slots'] ?? 0}'),
                  ],
              ],
            ),
      ],
    );
  }

  static void _noop() {}
}

String _weekday(DateTime d) {
  const days = [
    'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس',
    'الجمعة', 'السبت', 'الأحد'
  ];
  return days[d.weekday - 1];
}

/// M-22 التكلفة — بند × بيع/تكلفة/هامش
class ManagerQuoteCostScreen extends ConsumerWidget {
  const ManagerQuoteCostScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(managerOrderProvider(orderId));
    final m0 = d.valueOrNull ?? const {};
    final o0 = m0['order'] as Map? ?? const {};
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: d,
      title: 'التكلفة',
      subtitle: o0['order_number']?.toString() ?? '',
      loadingRows: 4,
      children: (m) {
        final v = m['version'] as Map?;
        if (v == null || v.isEmpty) {
          return const [StaffEmptyState(title: 'مفيش عرض سعر')];
        }
        return [
            _CostTable(versionId: v['id'].toString()),
        ];
      },
    );
  }

  static void _noop() {}
}

class _CostTable extends ConsumerWidget {
  const _CostTable({required this.versionId});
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
                    staffCellName(i['title']?.toString() ?? ''),
                    staffCellAmount(formatEgpAr(
                        (i['line_total'] as num?)?.toDouble())),
                    staffCellAmount(i['cost_total'] != null
                        ? formatEgpAr((i['cost_total'] as num).toDouble())
                        : '—'),
                    staffCellAmount(i['margin_pct'] != null
                        ? formatPercentAr(
                            (i['margin_pct'] as num).toDouble(),
                            decimals: 1)
                        : '—'),
                  ],
              ],
            ),
            const SizedBox(height: 12),
            StaffKeyValueCard(
              title: 'الهامش',
              rows: [
                StaffKeyValue(
                    label: 'إجمالي البيع', value: formatEgpAr(sell)),
                if (list.any((i) => i['cost_total'] != null)) ...[
                  StaffKeyValue(
                      label: 'إجمالي التكلفة',
                      value: formatEgpAr(list.fold<double>(
                          0,
                          (s, i) =>
                              s +
                              ((i['cost_total'] as num?)?.toDouble() ??
                                  0)))),
                  StaffKeyValue(
                      label: 'الهامش الكلي',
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
                ] else
                  const StaffKeyValue(
                      label: 'التكلفة',
                      value: '— (محتاجة صلاحية التكلفة)'),
              ],
            ),
          ],
        )];
      },
    );
  }
}

/// M-23 المستند — عرض السعر كالمستند اللي العميل بيستلمه
class ManagerQuoteDocScreen extends ConsumerWidget {
  const ManagerQuoteDocScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(managerOrderProvider(orderId));
    final m0 = d.valueOrNull ?? const {};
    final o0 = m0['order'] as Map? ?? const {};
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: d,
      title: 'المستند',
      subtitle: o0['order_number']?.toString() ?? '',
      loadingRows: 3,
      children: (m) {
        final v = m['version'] as Map?;
        final o = m['order'] as Map;
        if (v == null || v.isEmpty) {
          return const [StaffEmptyState(title: 'مفيش عرض سعر')];
        }
        final total = (v['total'] as num?)?.toDouble() ?? 0;
        final deposit = total * 0.4;
        final warranty =
            (o['warranty_months'] as num?)?.toInt();
        return [
            StaffKeyValueCard(
              title: 'عرض سعر',
              rows: [
                StaffKeyValue(
                    label: 'العميل',
                    value: m['customer_name']?.toString() ?? '—'),
                StaffKeyValue(
                    label: 'المشروع',
                    value: m['category_name']?.toString() ?? '—'),
                StaffKeyValue(label: 'الإجمالي', value: formatEgpAr(total)),
                StaffKeyValue(
                    label: 'صالح حتى',
                    value: v['valid_until']?.toString() ?? '—'),
                StaffKeyValue(
                    label: 'الضمان',
                    value: warranty == null ? '—' : '$warranty شهر'),
                StaffKeyValue(
                    label: 'العربون',
                    value: '${formatEgpAr(deposit)} عند التوقيع'),
              ],
            ),
            const SizedBox(height: 12),
            const StaffNote(
              kind: StaffNoteKind.green,
              text:
                  'الأسعار سارية ١٤ يوم · الدفع عربون ٪٤٠ عند التوقيع · التنفيذ حسب جدول الورشة. الضمان يغطي عيوب الصناعة والخامات لمدة الضمان المذكورة، ولا يغطي سوء الاستخدام أو التلف الناتج عن الاستعمال الخاطئ أو أي تعديلات من خارج شركتنا.',
            ),
            const SizedBox(height: 16),
            StaffButtonRow(children: [
              Expanded(
                child: StaffButton(
                  label: 'ابعت للعميل',
                  onPressed: () async {
                    final vid = v['id']?.toString();
                    if (vid == null) return;
                    try {
                      await Supabase.instance.client.rpc('staff_send_quote',
                          params: {'p_version_id': vid});
                      ref.invalidate(managerOrderProvider(orderId));
                    } catch (e) {
                      if (context.mounted) {
                        staffToast(context, 'فشل: ${staffErrorMessage(e)}', kind: StaffToastKind.error);
                      }
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StaffButton(
                  label: 'نزّل PDF',
                  kind: StaffButtonKind.secondary,
                  onPressed: () => staffToast(
                    context,
                    'تحميل PDF لسه مش متاح — المعاينة موجودة في الشاشة',
                    kind: StaffToastKind.info,
                  ),
                ),
              ),
            ]),
        ];
      },
    );
  }

  static void _noop() {}
}
