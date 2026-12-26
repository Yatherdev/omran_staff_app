import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_scaffold.dart';
import '../staff_toast.dart';
import 'employee_repository.dart';
import '../../../core/num_parse.dart';

/// مستند العرض زي ما العميل بيشوفه بالحرف، ومعاه فحص البنود للستاف
/// (الإتاحة والجدوى) اللي بيظهر للعميل على كل بند.
class EmployeeQuoteDocumentScreen extends ConsumerWidget {
  const EmployeeQuoteDocumentScreen({
    super.key,
    required this.orderId,
    required this.versionId,
  });

  final String orderId;

  /// النسخة اللي بتتعرض — نفس اللي المحرر شغال عليها.
  final String versionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final doc = ref.watch(staffQuoteDocForVersionProvider(versionId));
    final checks =
        ref.watch(quoteVersionChecksProvider(versionId)).valueOrNull;
    final numbers = ref.watch(quoteNumbersProvider(versionId)).valueOrNull;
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

        double? numOf(String key) => numOrNull(m[key]);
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
                  Text(
                      numOrNull(i['quantity']) == null
                          ? '—'
                          : formatNumberAr(numOrNull(i['quantity'])),
                      style: StaffText.of(context).tableBody),
                  Text(i['unit']?.toString() ?? '—',
                      style: StaffText.of(context).tableBody),
                  StaffLtrText(
                      formatEgpAr(numOrNull(i['line_total'])),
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
                    : '${formatEgpAr(numOf('deposit_egp'))}${m['deposit_percent'] != null ? ' · ${formatPercentAr(numOrNull(m['deposit_percent']))}' : ''}',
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
              if (numbers?['lead_days'] != null)
                StaffKeyValue(
                    label: 'مدة التسليم',
                    value: '${formatCountAr(numbers!['lead_days']!)} يوم'),
              if (numbers?['warranty_months'] != null)
                StaffKeyValue(
                    label: 'الضمان',
                    value: '${formatCountAr(numbers!['warranty_months']!)} شهر'),
              if (numbers?['replacement_days'] != null)
                StaffKeyValue(
                    label: 'الاستبدال',
                    value: '${formatCountAr(numbers!['replacement_days']!)} يوم'),
              StaffKeyValue(
                  label: 'مدة التنفيذ', value: text('execution_period')),
              StaffKeyValue(label: 'الضمان', value: text('warranty_terms')),
              StaffKeyValue(label: 'الدفع', value: text('terms_ar')),
              StaffKeyValue(label: 'غير مشمول', value: text('exclusions')),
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
          if (checks != null && checks.isNotEmpty) ...[
            const SizedBox(height: 16),
            const StaffSectionHeader(title: 'فحص البنود · للستاف'),
            const SizedBox(height: 8),
            for (final i in checks)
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
      ref.invalidate(quoteVersionChecksProvider(versionId));
    } catch (e) {
      if (context.mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    }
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
