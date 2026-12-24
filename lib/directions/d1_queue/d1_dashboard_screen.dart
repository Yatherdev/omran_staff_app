// الرئيسية: شغل الموظف مقسّم بنوعه، مش طابور واحد بفلاتر صغيرة فوقه.
//
// كل نوع شغل ليه كارت كبير برقمه وبأمثلة حقيقية من الشغل نفسه، والضغط عليه
// بيفتح الشاشة اللي بتخلصه. تحت الكروت «محتاج تصرّف منك» — أهم الطلبات
// بأسمائها، مش عدّاد وبس.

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
      if (kind == 'inspection' &&
          (status == 'requested' || status == 'confirmed')) {
        inspections++;
      }
    }
    int proofsWaiting = 0;
    for (final p in proofs ?? const <Map<String, dynamic>>[]) {
      if ('${p['state'] ?? ''}' == 'under_review') proofsWaiting++;
    }
    final fresh = <EmployeeOrder>[
      for (final o in orders ?? const <EmployeeOrder>[])
        if (o.status == 'submitted') o,
    ];

    // الفلوس: من الطلبات نفسها — المحصّل ولسه عند العميل.
    double paid = 0;
    double due = 0;
    for (final o in orders ?? const <EmployeeOrder>[]) {
      paid += o.paid;
      if (o.remaining > 0) due += o.remaining;
    }
    EmployeeOrder? lastTouched;
    for (final o in orders ?? const <EmployeeOrder>[]) {
      if (o.lastMessageAt == null) continue;
      if (lastTouched == null ||
          o.lastMessageAt!.isAfter(lastTouched.lastMessageAt!)) {
        lastTouched = o;
      }
    }

    final rows = board?.rows ?? const <D1BoardRow>[];

    final cards = <_WorkCard>[
      _WorkCard(
        title: 'الطابور',
        hint: 'طلبات محتاجة إجراء منك',
        count: board?.rows.length,
        unit: _ordersWord(board?.rows.length),
        icon: Icons.view_list_outlined,
        lines: [
          for (final r in rows.take(2))
            '${r.order.customerName} · ${r.order.orderNumber}',
        ],
        onTap: () => _push(context, D1QueueScreen(onOpenOrder: onOpenOrder)),
      ),
      _WorkCard(
        title: 'طلبات جديدة',
        hint: 'وصلت ومستنية مراجعة',
        count: fresh.length,
        unit: _ordersWord(fresh.length),
        icon: Icons.inbox_outlined,
        lines: [
          for (final o in fresh.take(2)) '${o.customerName} · ${o.orderNumber}',
        ],
        onTap: () => _push(context, const D1NewOrdersScreen()),
      ),
      _WorkCard(
        title: 'معاينات',
        hint: 'مواعيد معاينة مستنية',
        count: inspections,
        unit: _visitWord(inspections),
        icon: Icons.event_available_outlined,
        lines: [
          if (inspections > 0) 'محجوزة في القاعدة ومستنية تتأكد',
          if (inspections == 0) 'مفيش معاينة مستنية دلوقتي',
        ],
        onTap: () => _push(context, const D1ManagerBookingsScreen()),
      ),
      _WorkCard(
        title: 'إثباتات دفع',
        hint: 'مستنية تأكيدك',
        count: proofsWaiting,
        unit: _proofWord(proofsWaiting),
        icon: Icons.receipt_long_outlined,
        lines: [
          if (proofsWaiting > 0) 'العميل رفع الإثبات ومستني رد',
          if (proofsWaiting == 0) 'كل الإثباتات اتأكدت',
        ],
        onTap: () => _push(context, const D1ManagerProofsScreen()),
      ),
      _WorkCard(
        title: 'الفلوس',
        hint: 'التحصيل والمدفوعات',
        big: formatEgpAr(paid),
        icon: Icons.payments_outlined,
        lines: [
          'محصّل من العملاء',
          if (due > 0) 'لسه ${formatEgpAr(due)} عند العملاء',
        ],
        onTap: () => _push(context, const D1EmployeeMoneyScreen()),
      ),
      _WorkCard(
        title: 'اليوم',
        hint: 'آخر اللي حصل على طلباتك',
        count: lastTouched == null ? 0 : 1,
        unit: lastTouched == null ? 'مفيش' : 'آخر حركة',
        icon: Icons.notifications_none,
        lines: [
          if (lastTouched != null)
            '${lastTouched.customerName} · ${lastTouched.lastMessage}',
          if (lastTouched == null) 'مفيش رسالة جديدة من العملاء',
        ],
        onTap: () => _push(context, const D1NotificationsScreen()),
      ),
    ];

    return D1Scaffold(
      appBar: StaffAppBar(
        title: 'الرئيسية',
        subtitle:
            'شغلك النهاردة في مكان واحد · ${formatDateAr(appNow().toIso8601String())}',
      ),
      maxContent: 1180,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final columns = w >= 1000 ? 3 : (w >= 700 ? 2 : 1);
          const gap = 14.0;
          final inner = w - D1.gutter * 2;
          final tileWidth = (inner - gap * (columns - 1)) / columns;
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 14, D1.gutter, 24),
            children: [
              const D1SectionTitle(title: 'شغلك', hint: 'اضغط على النوع تفتحه'),
              const SizedBox(height: 10),
              Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final c in cards)
                    SizedBox(
                      width: tileWidth,
                      // ارتفاع ثابت لكل كروت الشبكة عشان الصف يطلع مستوي،
                      // والسطور بتفضل ملزوقة في القاع.
                      height: 300,
                      child: _WorkCardTile(card: c, wide: columns > 1),
                    ),
                ],
              ),
              if (rows.isNotEmpty) ...[
                const SizedBox(height: 22),
                const D1SectionTitle(
                    title: 'محتاج تصرّف منك',
                    hint: 'الأهم الأول — اضغط تفتح الطلب'),
                const SizedBox(height: 10),
                for (final r in rows.take(5))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _FocusRow(
                      row: r,
                      onTap: () => onOpenOrder(r.order.id),
                    ),
                  ),
              ],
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

/// كلمة العدد: «٣ طلبات» صح، و«١١ طلب» صح، و«٢ طلبين» صح.
String _ordersWord(int? n) {
  final v = n ?? 0;
  if (v == 0) return 'مفيش';
  if (v == 1) return 'طلب واحد';
  if (v == 2) return 'طلبين';
  if (v <= 10) return 'طلبات';
  return 'طلب';
}

String _visitWord(int n) {
  if (n == 0) return 'مفيش';
  if (n == 1) return 'معاينة واحدة';
  if (n == 2) return 'معاينتين';
  if (n <= 10) return 'معاينات';
  return 'معاينة';
}

String _proofWord(int n) {
  if (n == 0) return 'مفيش';
  if (n == 1) return 'إثبات واحد';
  if (n == 2) return 'إثباتين';
  if (n <= 10) return 'إثباتات';
  return 'إثبات';
}

/// وصف كارت شغل واحد: عنوانه، سطره، رقمه، وأين يودّي.
class _WorkCard {
  const _WorkCard({
    required this.title,
    required this.hint,
    required this.icon,
    required this.onTap,
    this.count,
    this.unit = '',
    this.big = '',
    this.lines = const [],
  });

  final String title;
  final String hint;
  final IconData icon;
  final VoidCallback onTap;
  final int? count;

  /// كلمة العدد جنب الرقم — عشان «٠» لوحدها تبان نقطة.
  final String unit;

  /// رقم كبير جاهز (فلوس) بدل العدّاد.
  final String big;

  /// سطور حقيقية من الشغل نفسه.
  final List<String> lines;
}

class _WorkCardTile extends StatelessWidget {
  const _WorkCardTile({required this.card, required this.wide});

  final _WorkCard card;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    final n = card.count;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: card.onTap,
        borderRadius: BorderRadius.circular(wide ? 18 : D1.radius),
        child: D1Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: wide ? MainAxisSize.max : MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: wide ? 46 : 44,
                    height: wide ? 46 : 44,
                    decoration: BoxDecoration(
                      color: AppColors.staffQuiet,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(card.icon, size: 22, color: AppColors.primary),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      card.title,
                      style: t.s(wide ? 17 : 15, FontWeight.w700, AppColors.heading),
                    ),
                  ),
                  const Icon(Icons.chevron_left,
                      size: 20, color: AppColors.staffQuietText),
                ],
              ),
              SizedBox(height: wide ? 14 : 10),
              // الرقم: كبير وواضح، وجنبه كلمة العدد — «٠» لوحدها بتتقري نقطة.
              if (card.big.isNotEmpty)
                Text(
                  card.big,
                  style: t.s(wide ? 26 : 22, FontWeight.w700, AppColors.primary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                )
              else if ((n ?? 0) == 0)
                // صفر من غير رقم: «٠» على الخط الكبير بتتقري نقطة،
                // فبنكتب الكلمة نفسها.
                Text(
                  card.unit,
                  style: t.s(
                      wide ? 26 : 20, FontWeight.w700, AppColors.staffQuietText),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                )
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    // العدّاد بأرقام 0-9: على مقاس العرض الكبير «١» بتطلع
                    // شرطة و«٠» نقطة، وده اللي بيخلّي الكارت يبان مكسور.
                    Text(
                      '$n',
                      style: t.s(wide ? 32 : 24, FontWeight.w700, AppColors.primary),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      card.unit,
                      style: t.s(wide ? 13 : 12, FontWeight.w600,
                          AppColors.staffQuietText),
                    ),
                  ],
                ),
              const SizedBox(height: 4),
              Text(
                card.hint,
                style: t.s(wide ? 13 : 12, FontWeight.w400, AppColors.staffQuietText),
                maxLines: wide ? 1 : 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (card.lines.isNotEmpty) ...[
                if (wide) const Spacer(),
                SizedBox(height: wide ? 10 : 8),
                Container(height: 1, color: AppColors.staffBorder),
                SizedBox(height: wide ? 10 : 8),
                for (final line in card.lines)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      line,
                      style: t.s(wide ? 12.5 : 12, FontWeight.w400,
                          AppColors.staffBodyStrong),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// سطر في «محتاج تصرّف منك»: مين، ليه، وإيه الخطوة الجاية.
class _FocusRow extends StatelessWidget {
  const _FocusRow({required this.row, required this.onTap});

  final D1BoardRow row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    final bad = row.priority.score == 0;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Sizes.of(context).isWide ? 18 : D1.radius),
        child: D1Card(
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: bad ? AppColors.errorTint : AppColors.staffQuiet,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  row.priority.label,
                  style: t.s(
                    11,
                    FontWeight.w700,
                    bad ? AppColors.staffBadText : AppColors.staffLabel,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            row.order.customerName,
                            style: t.s(14, FontWeight.w700, AppColors.heading),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          row.order.orderNumber,
                          style:
                              t.s(12, FontWeight.w700, AppColors.staffQuietText),
                          textDirection: TextDirection.ltr,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      row.priority.action,
                      style: t.s(12.5, FontWeight.w600, AppColors.primary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_left,
                  size: 20, color: AppColors.staffQuietText),
            ],
          ),
        ),
      ),
    );
  }
}
