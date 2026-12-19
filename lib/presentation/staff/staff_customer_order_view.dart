import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import 'manager/manager_repository.dart';
import 'staff_async.dart';
import 'staff_data_display.dart';
import 'staff_feedback.dart';
import 'staff_journey_v2.dart';
import 'staff_labels.dart';

/// الطلب زي ما العميل شايفه.
///
/// نفس الترتيب ونفس الكلام اللي شاشة الطلب في تطبيق العميل بتعرضه: رقم
/// الطلب وحالته، إجابات الرحلة، الأوض ومقاساتها، الصور، العرض، الدفعات،
/// العقد، والتسليم والضمان. أي فرق هنا معناه الموظف بيرد على العميل بمعلومة
/// غير اللي قدامه.
String customerStatusAr(String? status) => switch (status) {
      'draft' => 'مسودة',
      'submitted' => 'تم الإرسال',
      'in_review' => 'جاري المراجعة الفنية',
      'awaiting_customer' => 'نحتاج توضيح بسيط',
      'quoted' => 'عرض السعر جاهز',
      'negotiating' => 'تحت التفاوض',
      'contracted' => 'اتعاقدنا',
      'in_production' => 'في التصنيع',
      'ready_for_delivery' => 'جاهز للتسليم',
      'delivered' => 'اتسلّم',
      'closed' => 'مقفول',
      'cancelled' => 'ملغي',
      _ => 'قيد المتابعة',
    };

/// حالة نسخة العرض بالكلام اللي العميل بيشوفه.
String _versionStateAr(String? status) => switch (status) {
      'draft' => 'مسودة — مش ظاهرة للعميل',
      'sent' => 'مرسل للعميل',
      'accepted' => 'العميل وافق',
      'rejected' => 'العميل رفض',
      'expired' => 'انتهت صلاحيته',
      _ => status ?? '—',
    };

class CustomerOrderViewScreen extends ConsumerWidget {
  const CustomerOrderViewScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(managerOrderProvider(orderId));
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: d,
      title: 'اللي العميل شايفه',
      subtitle: 'الطلب',
      loadingRows: 5,
      onClose: staffClose(context),
      onRetry: () => ref.invalidate(managerOrderProvider(orderId)),
      subtitleOf: (m) {
        final o = m['order'] as Map? ?? const {};
        return 'طلب رقم ${o['order_number'] ?? ''} · ${customerStatusAr(o['status']?.toString())}';
      },
      children: (m) {
        final o = m['order'] as Map? ?? const {};
        final j = (m['journey'] as Map?) ?? const {};
        final groups = (m['field_groups'] as List?)
                ?.whereType<RequestFieldGroup>()
                .toList() ??
            const <RequestFieldGroup>[];
        final photos = m['photos'] as List? ?? const [];
        final version = m['version'] as Map? ?? const {};
        final contract = m['contract'] as Map?;
        final delivery = m['delivery'] as Map?;
        final payments = m['payments'] as List? ?? const [];
        final total = (m['quote_total'] as num?)?.toDouble() ?? 0;
        final paid = (m['paid'] as num?)?.toDouble() ?? 0;
        final remaining = total - paid;
        final dueNow = [
          for (final p in payments)
            if ((p as Map)['state'] != 'paid' && p['state'] != 'cancelled') p,
        ];
        final dueTotal = dueNow.fold<double>(
            0, (s, p) => s + ((p['amount_egp'] as num?)?.toDouble() ?? 0));

        return [
          // السطر العلوي: رقم الطلب وحالته.
          StaffCard(
            child: Row(
              children: [
                Expanded(
                  child: Text('طلب رقم ${o['order_number'] ?? ''}',
                      style: StaffText.of(context).cardTitle),
                ),
                StaffStatusChip(
                  label: customerStatusAr(o['status']?.toString()),
                  tone: StaffChipTone.accent,
                ),
              ],
            ),
          ),
          if (o['status'] == 'rejected') ...[
            const SizedBox(height: 8),
            StaffNote(
              text: (o['rejection_reason']?.toString().trim().isNotEmpty ??
                      false)
                  ? 'الورشة رجّعت الطلب للتعديل: ${o['rejection_reason']}'
                  : 'الورشة رجّعت الطلب للتعديل.',
              kind: StaffNoteKind.amber,
            ),
          ],
          const SizedBox(height: 12),
          // إجابات الرحلة زي ما العميل كتبها.
          StaffJourneyV2Card(
            level: j['level']?.toString(),
            placeReady: j['place_ready']?.toString(),
            budgetBand: j['budget_band']?.toString(),
            needs: [for (final n in (j['needs'] as List? ?? const [])) n.toString()],
            priorities: [
              for (final p in (j['priorities'] as List? ?? const []))
                p.toString(),
            ],
          ),
          if (groups.isNotEmpty) ...[
            const SizedBox(height: 8),
            StaffFieldGroupsCard(groups: groups),
          ],
          const SizedBox(height: 8),
          StaffKeyValueCard(
            title: 'الصور',
            rows: [
              StaffKeyValue(
                  label: 'صور الطلب',
                  value: formatNumberAr(photos.length)),
            ],
          ),
          const SizedBox(height: 8),
          // العرض: العميل بيشوف النسخة المرسلة بإجماليها.
          if (version.isEmpty)
            const StaffNote(
              text: 'لسه مفيش عرض سعر — العميل بيشوف الميزانية اللي كتبها بس.',
            )
          else
            StaffKeyValueCard(
              title: 'العرض',
              rows: [
                StaffKeyValue(
                    label: 'الإجمالي', value: formatEgpAr(total)),
                StaffKeyValue(
                    label: 'حالة العرض',
                    value: _versionStateAr(version['status']?.toString())),
                if (version['valid_until'] != null)
                  StaffKeyValue(
                      label: 'صالح لحد',
                      value: formatDateArOr(
                          version['valid_until']?.toString())),
              ],
            ),
          const SizedBox(height: 8),
          StaffKeyValueCard(
            title: 'الدفعات',
            rows: [
              StaffKeyValue(label: 'مدفوع', value: formatEgpAr(paid)),
              StaffKeyValue(
                  label: 'مطلوب دفعه',
                  value: dueTotal > 0 ? formatEgpAr(dueTotal) : 'مفيش'),
              StaffKeyValue(
                  label: 'الباقي',
                  value: remaining > 0 ? formatEgpAr(remaining) : 'مفيش'),
            ],
          ),
          const SizedBox(height: 8),
          StaffKeyValueCard(
            title: 'العقد',
            rows: [
              StaffKeyValue(
                  label: 'الحالة',
                  value: contract == null
                      ? 'لسه مفيش عقد'
                      : (contract['signed_at'] != null
                          ? 'موقّع'
                          : 'بانتظار توقيع العميل')),
              if (contract != null)
                StaffKeyValue(
                    label: 'رقم العقد',
                    value: contract['contract_number']?.toString() ?? '—'),
              if (contract != null)
                StaffKeyValue(
                    label: 'موعد التسليم',
                    value: formatDateArOr(
                        contract['delivery_date']?.toString())),
              if (contract != null)
                StaffKeyValue(
                    label: 'الضمان',
                    value: contract['warranty_months'] != null
                        ? warrantyMonthsAr(
                            (contract['warranty_months'] as num).toInt())
                        : '—'),
            ],
          ),
          const SizedBox(height: 8),
          StaffKeyValueCard(
            title: 'التسليم',
            rows: [
              StaffKeyValue(
                  label: 'الحالة',
                  value: delivery == null
                      ? 'لسه متسلّمش'
                      : 'اتسلّم ${formatDateArOr(delivery['delivered_at']?.toString())}'),
              if (delivery != null)
                StaffKeyValue(
                    label: 'الضمان يبدأ',
                    value: formatDateArOr(
                        delivery['warranty_start']?.toString())),
              if (delivery?['rating'] != null)
                StaffKeyValue(
                    label: 'تقييم العميل',
                    value: '★ ${delivery!['rating']}'),
              if (delivery?['review'] != null)
                StaffKeyValue(
                    label: 'كلام العميل',
                    value: delivery!['review'].toString()),
            ],
          ),
          const SizedBox(height: 8),
          const StaffNote(
            text:
                'دي نفس المعلومات اللي شاشة الطلب في تطبيق العميل بتعرضها، بنفس الترتيب. لو حاجة هنا مختلفة، العميل شايفها بشكل مختلف.',
          ),
        ];
      },
    );
  }
}
