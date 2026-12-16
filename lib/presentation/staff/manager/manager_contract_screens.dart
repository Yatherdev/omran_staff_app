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
import 'manager_order_screens.dart';
import 'manager_repository.dart';

import '../staff_toast.dart';
/// M-24 مراجعة الطلب — read-only، مفيش اعتماد
class ManagerReviewScreen extends ConsumerWidget {
  const ManagerReviewScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(managerOrderProvider(orderId));
    final m0 = d.valueOrNull ?? const {};
    final o0 = m0['order'] as Map? ?? const {};
    final v0 = m0['version'] as Map? ?? const {};
    final review0 = m0['review'] as Map?;
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: d,
      title: 'مراجعة الطلب',
      subtitle: o0['order_number']?.toString() ?? '',
      loadingRows: 3,
      children: (m) {
        final o = m['order'] as Map;
        final v = m['version'] as Map? ?? const {};
        final total = (v['total'] as num?)?.toDouble() ?? 0;
        final review = m['review'] as Map?;
        return [
            StaffKeyValueCard(
              title: 'مراجعة الطلب',
              rows: [
                StaffKeyValue(
                    label: 'الطلب',
                    value:
                        '${o['order_number']} · ${m['category_name'] ?? ''}'),
                StaffKeyValue(label: 'العرض', value: formatEgpAr(total)),
                StaffKeyValue(
                    label: 'العربون',
                    value:
                        '${formatEgpAr(total * 0.4)} · ٪٤٠ من الإعدادات'),
                StaffKeyValue(
                    label: 'موعد الزيارة',
                    value: (m['booking'] as Map?)?['scheduled_at']
                            ?.toString() ??
                        '—'),
              ],
            ),
            const SizedBox(height: 12),
            if (review != null)
              StaffCard(
                child: Text(
                  'مراجعة الموظف · جولة ${review['round'] ?? 1}',
                  style: StaffText.of(context).cardBody,
                ),
              ),
            const SizedBox(height: 8),
            const StaffNote(
              kind: StaffNoteKind.green,
              text:
                  'المراجعة من شغل الموظف · المدير بيشوفها بس، ومفيش اعتماد هنا.',
            ),
            const SizedBox(height: 16),
            StaffButton(
              label: 'افتح الطلب',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ManagerOrderDetailScreen(orderId: orderId),
                ),
              ),
            ),
        ];
      },
    );
  }

  static void _noop() {}
}

/// M-25 العقد + M-26 الموقّع
class ManagerContractScreen extends ConsumerWidget {
  const ManagerContractScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(managerOrderProvider(orderId));
    final m0 = d.valueOrNull ?? const {};
    final c0 = m0['contract'] as Map?;
    final o0 = m0['order'] as Map? ?? const {};
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: d,
      title: 'العقد',
      subtitle: c0?['contract_number']?.toString() ??
          o0['order_number']?.toString() ??
          '',
      loadingRows: 4,
      children: (m) {
        final c = m['contract'] as Map?;
        final o = m['order'] as Map;
        final v = m['version'] as Map? ?? const {};
        final total = (v['total'] as num?)?.toDouble() ??
            ((c?['total_egp'] as num?)?.toDouble() ?? 0);
        final deposit = total * 0.4;
        final warranty =
            (o['warranty_months'] as num?)?.toInt() ??
                (c?['warranty_months'] as num?)?.toInt();
        final signed = c?['signed_at'] != null;
        return [
            StaffKeyValueCard(
              title: signed ? 'العقد · موقّع' : 'بيانات العقد',
              rows: [
                StaffKeyValue(
                    label: 'العقد',
                    value:
                        '${c?['contract_number'] ?? '—'} · ${m['customer_name'] ?? ''}'),
                StaffKeyValue(
                    label: 'التوقيع',
                    value: signed ? 'موقّع' : 'بانتظار العميل'),
                StaffKeyValue(
                    label: 'مدة التنفيذ',
                    value: c?['lead_days'] != null
                        ? '${c!['lead_days']} يوم'
                        : '—'),
                StaffKeyValue(
                    label: 'موعد التسليم',
                    value: c?['delivery_date']?.toString() ?? '—'),
              ],
            ),
            const SizedBox(height: 12),
            StaffKeyValueCard(
              title: 'الشروط المالية',
              rows: [
                StaffKeyValue(
                    label: 'قيمة العقد', value: formatEgpAr(total)),
                StaffKeyValue(
                    label: 'العربون',
                    value:
                        '${formatEgpAr(deposit)} · ٪٤٠ من الإعدادات'),
                StaffKeyValue(
                    label: 'المتبقي',
                    value:
                        '${formatEgpAr(total - deposit)} · عند التسليم'),
                StaffKeyValue(
                    label: 'غرامة التأخير',
                    value: '٪١ أسبوعيًا · حتى ٪١٠'),
                StaffKeyValue(
                    label: 'الضمان',
                    value: warranty == null ? '—' : '$warranty شهر'),
                StaffKeyValue(
                    label: 'الدفعات',
                    value: 'عربون · عند التسليم'),
              ],
            ),
            const SizedBox(height: 12),
            const StaffNote(
              kind: StaffNoteKind.green,
              text:
                  'الضمان يغطي عيوب الصناعة والخامات لمدة الضمان المذكورة أعلاه، ولا يغطي سوء الاستخدام أو التلف الناتج عن الاستعمال الخاطئ أو أي تعديلات بتتعمل على المنتج من خارج شركتنا.',
            ),
            const SizedBox(height: 16),
            if (!signed)
              StaffButton(
                label: 'اصدر العقد',
                onPressed: () async {
                  try {
                    await Supabase.instance.client.rpc(
                        'issue_order_contract',
                        params: {'p_request_id': orderId});
                    ref.invalidate(managerOrderProvider(orderId));
                  } catch (e) {
                    if (context.mounted) {
                      staffToast(context, 'فشل: ${staffErrorMessage(e)}', kind: StaffToastKind.error);
                    }
                  }
                },
              )
            else
              StaffButtonRow(children: [
                Expanded(
                  child: StaffButton(
                    label: 'افتح العقد',
                    kind: StaffButtonKind.secondary,
                    onPressed: () => staffShowSheet<void>(
                      context,
                      title: 'العقد ${c?['contract_number'] ?? ''}',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          StaffSheetKVGrid(items: [
                            StaffSheetKV(
                                key: 'العميل',
                                value: m['customer_name']?.toString() ?? '—'),
                            StaffSheetKV(
                                key: 'المنتج',
                                value: c?['product_line_ar']?.toString() ?? '—'),
                            StaffSheetKV(
                                key: 'الإجمالي',
                                value: formatEgpAr(total)),
                            StaffSheetKV(
                                key: 'العربون',
                                value: formatEgpAr(
                                    (c?['deposit_egp'] as num?)?.toDouble() ??
                                        deposit)),
                            StaffSheetKV(
                                key: 'المتبقي',
                                value: formatEgpAr(
                                    (c?['balance_egp'] as num?)?.toDouble() ??
                                        total - deposit)),
                            StaffSheetKV(
                                key: 'التنفيذ',
                                value: c?['lead_days'] != null
                                    ? '${c!['lead_days']} يوم'
                                    : '—'),
                            StaffSheetKV(
                                key: 'التسليم',
                                value: c?['delivery_date']?.toString() ?? '—'),
                            StaffSheetKV(
                                key: 'الضمان',
                                value: warranty == null
                                    ? '—'
                                    : '$warranty شهر'),
                            StaffSheetKV(
                                key: 'التوقيع',
                                value: c?['signed_at'] != null
                                    ? '${c?['signature_name_ar'] ?? ''} · ${c?['signature_device'] ?? ''}'
                                    : 'بانتظار العميل'),
                          ]),
                          if ((c?['terms_ar']?.toString() ?? '')
                              .isNotEmpty) ...[
                            const SizedBox(height: 14),
                            Text('الشروط', style: StaffText.of(context).cardTitle),
                            const SizedBox(height: 6),
                            Text(
                              c?['terms_ar'].toString() ?? '',
                              style: StaffText.of(context).cardBody,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StaffButton(
                    label: 'سجّل العربون',
                    onPressed: () async {
                      final pays = (m['payments'] as List?) ?? const [];
                      final dep = pays.cast<Map>().firstWhere(
                        (p) =>
                            p['kind'] == 'deposit' &&
                            p['state'] != 'paid' &&
                            p['state'] != 'cancelled',
                        orElse: () => const {},
                      );
                      if (dep.isEmpty) {
                        staffToast(context, 'العربون مسجل مدفوع بالفعل',
                            kind: StaffToastKind.info);
                        return;
                      }
                      try {
                        await Supabase.instance.client.rpc(
                          'staff_mark_payment_paid',
                          params: {
                            'p_payment_id': dep['id'],
                            'p_method': 'cash_at_workshop',
                          },
                        );
                        ref.invalidate(managerOrderProvider(orderId));
                        if (context.mounted) {
                          staffToastOk(context, 'اتسجل العربون كمدفوع');
                        }
                      } catch (e) {
                        if (context.mounted) {
                          staffToastError(context, e);
                        }
                      }
                    },
                  ),
                ),
              ]),
        ];
      },
    );
  }

  static void _noop() {}
}
