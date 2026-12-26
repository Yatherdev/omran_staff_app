// اتجاه ١ — العميل: عمودين (مين هو + تاريخه) و(ملخص الشغل + إجراءات).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_labels.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_split.dart';
import 'employee_chat_screen.dart';
import 'd1_order_screen.dart';
import 'd1_states.dart';
import 'd1_widgets.dart';

class D1CustomerScreen extends ConsumerWidget {
  const D1CustomerScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(employeeOrderDetailProvider(orderId));
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'العميل'),
      body: detail.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(employeeOrderDetailProvider(orderId)),
        ),
        data: (d) {
          final o = d.order;
          final prior = d.customerId.isEmpty
              ? null
              : ref.watch(customerPriorOrdersProvider(
                  (customerId: d.customerId, orderId: orderId)));
          return D1Split(
            primary: [
              D1Card(
                child: Column(
                  children: [
                    D1Row(label: 'الاسم', value: o.customerName, strong: true),
                    D1Row(label: 'الموبايل', value: d.phone, ltr: true),
                    D1Row(label: 'المكان', value: o.areaText),
                    D1Row(
                      label: 'طلبات سابقة',
                      value: prior == null
                          ? '—'
                          : prior.when(
                              data: (n) => switch (n) {
                                0 => 'مفيش',
                                1 => 'طلب واحد',
                                2 => 'طلبين',
                                _ => '${formatNumberAr(n)} طلبات',
                              },
                              loading: () => '…',
                              error: (_, __) => '—',
                            ),
                    ),
                  ],
                ),
              ),
              const D1SectionTitle(title: 'آخر تواصل', hint: 'عشان تعرف تكلمه إزاي'),
              D1Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      o.lastMessage.isEmpty ? 'مفيش رسالة مسجلة' : o.lastMessage,
                      style: StaffText.of(context).cardBody,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      o.lastMessageAt == null
                          ? 'مفيش تاريخ'
                          : 'آخر رسالة: ${formatDateAr(o.lastMessageAt!.toIso8601String())}',
                      style: StaffText.of(context).s(11.5, FontWeight.w400, AppColors.staffQuietText),
                    ),
                  ],
                ),
              ),
              const D1SectionTitle(title: 'الطلب الحالي'),
              D1Card(
                child: Column(
                  children: [
                    D1Row(label: 'رقم الطلب', value: o.orderNumber, ltr: true),
                    D1Row(label: 'النوع', value: o.categoryName),
                    D1Row(label: 'المقاس', value: o.sizeText),
                    D1Row(label: 'المرحلة', value: o.stageLabel),
                  ],
                ),
              ),
            ],
            secondary: [
              D1OrderContext(
                total: o.total,
                paid: o.paid,
                status: statusLabelAr(o.status),
                customerName: o.customerName,
                actions: [
                  // اتصال حقيقي بالرقم اللي على الطلب.
                  if (d.phone.trim().isNotEmpty)
                    ('اتصل بالعميل', Icons.call_outlined,
                        () => launchUrl(Uri(scheme: 'tel', path: d.phone.trim()))),
                  ('افتح المحادثة', Icons.chat_bubble_outline,
                      () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => D1ChatScreen(orderId: orderId),
                            ),
                          )),
                  ('شوف الطلب', Icons.receipt_long_outlined,
                      () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => D1OrderScreen(orderId: orderId),
                            ),
                          )),
                ],
                note: 'العميل القديم بيشوف كل طلباته في تطبيق العميل — إنت شايف اللي بيخص الشغل.',
              ),
            ],
          );
        },
      ),
    );
  }
}
