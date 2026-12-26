// اتجاه ١ — «المتابعة»: طلبات لسه محدش رد على العميل فيها. (اسم التاب في الشل
// «المتابعة»، وعنوان الشاشة بقى زي التاب — كان «طلبات جديدة» فبيبان تناقض.)
//
// القرار: «أبدأ بأنهي طلب، وده اللي العميل مستني مني فيه؟»
// الطلبات اللي لسه محدش لمسها بتيجي الأول، وبعدها اللي في التصنيع.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_order_screen.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';
import '../../../core/app_clock.dart';

class D1NewOrdersScreen extends ConsumerWidget {
  const D1NewOrdersScreen({super.key, this.now});

  /// تاريخ ثابت بدل «النهارده» لعداد «أقدم طلب من»: الصور المرجعية بتتنده
  /// بيه عشان الرقم ما يتغيّرش كل يوم. null = تاريخ الجهاز زي العادي.
  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(employeeOrdersProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'المتابعة', subtitle: 'اللي محدش رد عليه'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(employeeOrdersProvider),
        ),
        data: (orders) {
          final rows = orders.where((o) => o.untouched).toList()
            ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
          if (rows.isEmpty) {
            return const D1Empty(
              title: 'مفيش طلبات مستنية',
              message: 'كل الطلبات اللي وصلت حد رد عليها.',
            );
          }
          return Column(
            children: [
              Expanded(
                // الصفوف بتتبني وقت ما تظهر، مش كلها مع كل إعادة رسم.
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  itemCount: 2 + rows.length,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return D1Card(
                        child: Row(
                          children: [
                            D1Stat(label: 'مستني رد', value: formatNumberAr(rows.length)),
                            const SizedBox(width: 18),
                            D1Stat(
                              label: 'أقدم طلب من',
                              value: '${formatNumberAr((now ?? appNow()).difference(rows.first.createdAt).inDays)} يوم',
                            ),
                          ],
                        ),
                      );
                    }
                    if (index == 1) return const SizedBox(height: D1.gap);
                    final o = rows[index - 2];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: D1RowCard(
                        title: o.orderNumber.isEmpty ? 'طلب' : o.orderNumber,
                        subtitle: [
                          if (o.customerName.isNotEmpty) o.customerName,
                          if (o.categoryName.isNotEmpty) o.categoryName,
                          if (o.sizeText.isNotEmpty) o.sizeText,
                        ].join(' · '),
                        status: d1StatusAr(o.status),
                        amount: o.total > 0 ? formatEgpAr(o.total) : '—',
                        flag: o.isLate ? 'متأخر' : '',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => D1OrderScreen(orderId: o.id),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              D1NextAction(
                cta: 'ردّ',
                action: 'ردّ على أقدم طلب',
                reason: rows.first.customerName.isEmpty
                    ? 'العميل مستني رد من أول يوم'
                    : '${rows.first.customerName} مستني رد',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => D1OrderScreen(orderId: rows.first.id),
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
