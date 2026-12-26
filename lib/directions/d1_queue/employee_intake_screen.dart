// اتجاه ١ — استلام طلب جديد: البيانات اللي لازم تتأكد منها قبل ما تبدأ.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_split.dart';
import 'employee_chat_screen.dart';
import 'd1_review_screen.dart';
import 'd1_states.dart';
import 'd1_widgets.dart';

class D1IntakeScreen extends ConsumerWidget {
  const D1IntakeScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(employeeOrderDetailProvider(orderId));
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'استلام طلب'),
      body: detail.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(employeeOrderDetailProvider(orderId)),
        ),
        data: (d) {
          final o = d.order;
          return Column(
            children: [
              Expanded(
                child: D1Split(
                  primary: [
                    D1Card(
                      child: Column(
                        children: [
                          D1Row(label: 'العميل', value: o.customerName, strong: true),
                          D1Row(label: 'الموبايل', value: d.phone, ltr: true),
                          D1Row(label: 'المكان', value: o.areaText),
                          D1Row(label: 'النوع', value: o.categoryName),
                          D1Row(label: 'المقاس', value: o.sizeText),
                        ],
                      ),
                    ),
                    const D1SectionTitle(title: 'اللي محتاج تأكده'),
                    D1Card(
                      child: Column(
                        children: [
                          D1Row(label: 'المقاسات', value: d.widthCm == null ? 'ناقصة' : 'موجودة'),
                          D1Row(label: 'الخامات', value: d.materials.isEmpty ? 'مش محددة' : 'محددة'),
                          D1Row(label: 'الصور', value: '${d.photos.length}'),
                        ],
                      ),
                    ),
                  ],
                  secondary: [
                    D1QuickActions(actions: [
                      ('افتح المحادثة', Icons.chat_bubble_outline,
                          () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => D1ChatScreen(orderId: orderId),
                                ),
                              )),
                      ('افتح المراجعة', Icons.fact_check_outlined,
                          () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => D1ReviewScreen(orderId: orderId),
                                ),
                              )),
                    ]),
                  ],
                ),
              ),
              D1NextAction(
                cta: 'ابدأ',
                action: 'ابدأ المراجعة',
                reason: 'عشان تسعّر على بيانات كاملة',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => D1ReviewScreen(orderId: orderId),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
