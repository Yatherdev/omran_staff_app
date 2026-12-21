// اتجاه ١ — تفاصيل الطلب عند المدير: بيانات الطلب والفلوس وأقسامه.
//
// الأقسام (عرض السعر/العقد/الصور/الخامات) شاشات مستقلة في الاتجاه، فالشاشة
// دي بتفتحها بدل ما تكرّر محتواها.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/phone_call.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_labels.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_contract_screen.dart';
import 'd1_split.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';
import 'manager_order_materials_screen.dart';
import 'manager_order_photos_screen.dart';
import 'manager_quote_detail_screen.dart';

class D1ManagerOrderDetailScreen extends ConsumerWidget {
  const D1ManagerOrderDetailScreen({super.key, this.orderId = 'r-1'});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerOrderProvider(orderId));
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'تفاصيل الطلب', subtitle: 'كل حاجة عن الطلب'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(managerOrderProvider(orderId)),
        ),
        data: (m) {
          final o = (m['order'] as Map?) ?? const {};
          final total = (m['quote_total'] as num?)?.toDouble() ?? 0;
          final paid = (m['paid'] as num?)?.toDouble() ?? 0;
          final booking = m['booking'] as Map?;
          final photos = (m['photos'] as List?) ?? const [];
          final payments = (m['payments'] as List?) ?? const [];

          String sizeText() {
            final w = o['width_cm'];
            final d = o['depth_cm'];
            if (w is num && d is num) {
              return '${formatNumberAr(w.round())}×${formatNumberAr(d.round())} سم';
            }
            return (o['size_mode'] ?? '—').toString();
          }

          return D1Split(
            primary: [
              D1Card(
                child: Column(
                  children: [
                    D1Row(
                        label: 'رقم الطلب',
                        value: (o['order_number'] ?? '—').toString(),
                        ltr: true,
                        strong: true),
                    D1Row(
                        label: 'العميل',
                        value: (m['customer_name'] ?? '—').toString()),
                    D1Row(
                        label: 'الموبايل',
                        value: (m['phone'] ?? '—').toString(),
                        ltr: true,
                        trailing:
                            CallButton(phone: (m['phone'] ?? '').toString())),
                    D1Row(label: 'المكان', value: (m['area'] ?? o['area_text'] ?? '—').toString()),
                    D1Row(label: 'التصنيف', value: (m['category_name'] ?? '—').toString()),
                    D1Row(label: 'المقاس', value: sizeText()),
                    D1Row(
                        label: 'الحالة',
                        value: statusLabelAr((o['status'] ?? '').toString()),
                        strong: true),
                  ],
                ),
              ),
              const SizedBox(height: D1.gap),
              const D1SectionTitle(title: 'الفلوس', hint: 'من العرض والدفعات'),
              D1Card(
                child: Column(
                  children: [
                    D1Row(label: 'الإجمالي', value: formatEgpAr(total), strong: true),
                    D1Row(label: 'المدفوع', value: formatEgpAr(paid)),
                    D1Row(
                      label: 'المتبقي',
                      value: formatEgpAr(total - paid < 0 ? 0 : total - paid),
                      strong: true,
                    ),
                    D1Row(label: 'عدد الدفعات', value: formatNumberAr(payments.length)),
                  ],
                ),
              ),
            ],
            secondary: [
              D1Card(
                child: Column(
                  children: [
                    D1Row(
                      label: 'موعد الزيارة',
                      value: booking == null
                          ? 'مفيش زيارة متسجلة'
                          : formatDateAr('${booking['scheduled_at'] ?? ''}'),
                    ),
                    D1Row(
                      label: 'حالة الزيارة',
                      value: booking == null
                          ? '—'
                          : d1StatusAr('${booking['status'] ?? ''}'),
                    ),
                    D1Row(label: 'الصور', value: formatNumberAr(photos.length)),
                  ],
                ),
              ),
              const SizedBox(height: D1.gap),
              const D1SectionTitle(title: 'أقسام الطلب'),
              D1QuickActions(actions: [
                ('عرض السعر', Icons.request_quote_outlined,
                    () => _open(context, D1ManagerQuoteDetailScreen(orderId: orderId))),
                ('العقد', Icons.description_outlined,
                    () => _open(context, D1ContractScreen(orderId: orderId))),
                ('الصور', Icons.photo_library_outlined,
                    () => _open(context, D1ManagerOrderPhotosScreen(orderId: orderId))),
                ('الخامات', Icons.inventory_outlined,
                    () => _open(context, D1ManagerOrderMaterialsScreen(orderId: orderId))),
              ]),
            ],
          );
        },
      ),
    );
  }

  static void _open(BuildContext context, Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
}
