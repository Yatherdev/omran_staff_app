// الرئيسية: شغل الموظف مقسّم بنوعه، مش طابور واحد بفلاتر صغيرة فوقه.
//
// كل نوع شغل ليه كارت كبير برقمه، والضغط عليه بيفتح الشاشة اللي بتخلصه.
// الترتيب ثابت: اللي مستني فعل من الموظف الأول.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_clock.dart';
import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/manager/manager_followup_repository.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import 'd1_board.dart';
import 'd1_queue_screen.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';
import 'employee_money_screen.dart';
import 'employee_new_orders_screen.dart';
import 'employee_notifications_screen.dart';
import 'manager_bookings_screen.dart';
import 'manager_proofs_screen.dart';

class D1DashboardScreen extends ConsumerWidget {
  const D1DashboardScreen({super.key, required this.onOpenOrder});

  final void Function(String orderId) onOpenOrder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final board = ref.watch(d1BoardProvider).valueOrNull;
    final bookings = ref.watch(managerBookingsProvider).valueOrNull;
    final proofs = ref.watch(managerProofsProvider).valueOrNull;
    final orders = ref.watch(employeeOrdersProvider).valueOrNull;

    int inspections = 0;
    for (final b in bookings ?? const <Map<String, dynamic>>[]) {
      final kind = '${b['kind'] ?? ''}';
      final status = '${b['status'] ?? ''}';
      if (kind == 'inspection' && (status == 'requested' || status == 'confirmed')) {
        inspections++;
      }
    }
    int proofsWaiting = 0;
    for (final p in proofs ?? const <Map<String, dynamic>>[]) {
      if ('${p['state'] ?? ''}' == 'under_review') proofsWaiting++;
    }
    int fresh = 0;
    for (final o in orders ?? const []) {
      if (o.status == 'submitted') fresh++;
    }

    final cards = <_WorkCard>[
      _WorkCard(
        title: 'الطابور',
        hint: 'طلبات محتاجة إجراء منك',
        count: board?.rows.length,
        icon: Icons.view_list_outlined,
        onTap: () => _push(context, D1QueueScreen(onOpenOrder: onOpenOrder)),
      ),
      _WorkCard(
        title: 'طلبات جديدة',
        hint: 'وصلت ومستنية مراجعة',
        count: fresh,
        icon: Icons.inbox_outlined,
        onTap: () => _push(context, const D1NewOrdersScreen()),
      ),
      _WorkCard(
        title: 'معاينات',
        hint: 'مواعيد معاينة مستنية',
        count: inspections,
        icon: Icons.event_available_outlined,
        onTap: () => _push(context, const D1ManagerBookingsScreen()),
      ),
      _WorkCard(
        title: 'إثباتات دفع',
        hint: 'مستنية تأكيدك',
        count: proofsWaiting,
        icon: Icons.receipt_long_outlined,
        onTap: () => _push(context, const D1ManagerProofsScreen()),
      ),
      _WorkCard(
        title: 'الفلوس',
        hint: 'التحصيل والمدفوعات',
        icon: Icons.payments_outlined,
        onTap: () => _push(context, const D1EmployeeMoneyScreen()),
      ),
      _WorkCard(
        title: 'اليوم',
        hint: 'آخر اللي حصل على طلباتك',
        icon: Icons.notifications_none,
        onTap: () => _push(context, const D1NotificationsScreen()),
      ),
    ];

    return D1Scaffold(
      appBar: StaffAppBar(
        title: 'الرئيسية',
        subtitle: 'شغلك النهاردة في مكان واحد · ${formatDateAr(appNow().toIso8601String())}',
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final twoUp = constraints.maxWidth >= 700;
          final width = twoUp
              ? (constraints.maxWidth - D1.gutter * 2 - 12) / 2
              : constraints.maxWidth - D1.gutter * 2;
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 24),
            children: [
              const D1SectionTitle(
                  title: 'شغلك', hint: 'اضغط على النوع تفتحه'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final c in cards)
                    SizedBox(width: width, child: _WorkCardTile(card: c)),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }
}

/// وصف كارت شغل واحد: عنوانه، سطره، رقمه، وأين يودّي.
class _WorkCard {
  const _WorkCard({
    required this.title,
    required this.hint,
    required this.icon,
    required this.onTap,
    this.count,
  });

  final String title;
  final String hint;
  final IconData icon;
  final VoidCallback onTap;
  final int? count;
}

class _WorkCardTile extends StatelessWidget {
  const _WorkCardTile({required this.card});

  final _WorkCard card;

  @override
  Widget build(BuildContext context) {
    final n = card.count;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: card.onTap,
        borderRadius: BorderRadius.circular(D1.radius),
        child: D1Card(
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.staffQuiet,
                  borderRadius: BorderRadius.circular(D1.radius),
                ),
                child: Icon(card.icon, size: 22, color: AppColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(card.title,
                        style: StaffText.of(context)
                            .s(15, FontWeight.w700, AppColors.heading)),
                    const SizedBox(height: 2),
                    Text(card.hint,
                        style: StaffText.of(context)
                            .s(12, FontWeight.w400, AppColors.staffQuietText)),
                  ],
                ),
              ),
              if (n != null) ...[
                const SizedBox(width: 10),
                Text(
                  formatNumberAr(n),
                  style: StaffText.of(context).s(
                      n > 0 ? 22 : 18,
                      FontWeight.w700,
                      n > 0 ? AppColors.primary : AppColors.staffQuietText),
                ),
              ],
              const SizedBox(width: 6),
              const Icon(Icons.chevron_left, size: 20, color: AppColors.staffQuietText),
            ],
          ),
        ),
      ),
    );
  }
}
