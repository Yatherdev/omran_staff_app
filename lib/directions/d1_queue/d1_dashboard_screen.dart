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
import '../../presentation/staff/auth/staff_session.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/production/production_repository.dart';
import '../../presentation/staff/manager/manager_followup_repository.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import 'd1_board.dart';
import 'd1_production_orders_screen.dart';
import 'd1_queue_screen.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';
import 'employee_money_screen.dart';
import 'employee_new_orders_screen.dart';
import 'employee_notifications_screen.dart';
import 'manager_bookings_screen.dart';
import 'manager_proofs_screen.dart';

class D1DashboardScreen extends ConsumerWidget {
  const D1DashboardScreen({
    super.key,
    required this.onOpenOrder,
    this.embedded = false,
  });

  final void Function(String orderId) onOpenOrder;

  /// جوه شاشة تانية ليها هيدر (زي مسار الطلبات): من غير هيدر تاني.
  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final board = ref.watch(d1BoardProvider).valueOrNull;
    final bookings = ref.watch(managerBookingsProvider).valueOrNull;
    final proofs = ref.watch(managerProofsProvider).valueOrNull;
    final orders = ref.watch(employeeOrdersProvider).valueOrNull;
    final production = ref.watch(productionOrdersProvider).valueOrNull;
    final missingPhotos = ref.watch(productionStagesWithoutPhotosProvider).valueOrNull;
    final session = ref.watch(staffSessionProvider).valueOrNull;
    final roles = session?.roles ?? const <String>[];

    // المالك والإدارة: أرقام بس، من غير طوابير ومفيش شاشة تفتح.
    final oversight = roles.contains('owner') || roles.contains('management');
    final carpenter = !oversight && roles.contains('carpenter');
    final expert = !oversight && !carpenter && roles.contains('expert');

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

    final rows = board?.rows ?? const <D1BoardRow>[];
    final all = orders ?? const <EmployeeOrder>[];

    final cards = oversight
        ? _oversightCards(context, all, rows)
        : carpenter
            ? _carpenterCards(context, production ?? const <ProductionOrder>[],
                missingPhotos ?? 0, all)
            : expert
                ? _expertCards(context, all, rows, inspections, proofsWaiting)
                : _employeeCards(context, all, rows, inspections, proofsWaiting);

    return D1Scaffold(
      appBar: embedded
          ? null
          : StaffAppBar(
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
              D1SectionTitle(
                title: oversight ? 'نظرة على الورشة' : 'شغلك',
                hint: oversight
                    ? 'أرقام بس — من غير طوابير شغل'
                    : 'اضغط على النوع تفتحه',
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final c in cards)
                    SizedBox(
                      width: tileWidth,
                      // على الموبايل الكارت بياخد طول محتواه بدل ٣٠٠ الثابتة،
                      // فمفيش فراغ ميّت تحت الكروت القصيرة. على التابلت
                      // الكروت جنب بعض، فبيفضل الطول واحد عشان الصف يستوي.
                      height: columns > 1 ? 300 : null,
                      child: _WorkCardTile(card: c, wide: columns > 1),
                    ),
                ],
              ),
              if (!oversight && rows.isNotEmpty) ...[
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

  /// المالك والإدارة: صورة الورشة كلها. مفيش طوابير، مفيش سهم، مفيش زر.
  List<_WorkCard> _oversightCards(
      BuildContext context, List<EmployeeOrder> orders, List<D1BoardRow> rows) {
    double paid = 0;
    double due = 0;
    double underReview = 0;
    for (final o in orders) {
      paid += o.paid;
      underReview += o.underReviewEgp;
      if (o.remaining > 0) due += o.remaining;
    }
    int countOf(Set<String> states) =>
        orders.where((o) => states.contains(o.status)).length;
    final submitted = countOf(const {'new', 'submitted'});
    final contracted = countOf(const {'contracted', 'in_production'});
    final quoted =
        countOf(const {'quoted', 'negotiating', 'verification_requested'});
    final awaitingContract = countOf(const {'awaiting_contract'});
    final inReview = countOf(const {'in_review'});
    final waitingCustomer = countOf(const {
      'quoted',
      'negotiating',
      'verification_requested',
      'awaiting_contract',
      'awaiting_customer',
    });
    final late = [
      for (final o in orders)
        if (o.isLate && o.status != 'delivered' && o.status != 'cancelled') o
    ]..sort((a, b) => b.daysLate.compareTo(a.daysLate));
    EmployeeOrder? last;
    for (final o in orders) {
      if (o.lastMessageAt == null) continue;
      if (last == null || o.lastMessageAt!.isAfter(last.lastMessageAt!)) {
        last = o;
      }
    }
    return <_WorkCard>[
      _WorkCard(
        opens: false,
        title: 'الفلوس',
        hint: 'محصّل من العملاء',
        big: formatEgpAr(paid),
        icon: Icons.payments_outlined,
        lines: [
          if (due > 0) 'لسه ${formatEgpAr(due)} عند العملاء',
          if (underReview > 0) '${formatEgpAr(underReview)} مستنية تأكيد',
          if (due <= 0 && underReview <= 0) 'مفيش فلوس مستنية',
        ],
      ),
      _WorkCard(
        opens: false,
        title: 'الطلبات',
        hint: 'في الورشة دلوقتي',
        count: orders.length,
        unit: _ordersWord(orders.length),
        icon: Icons.view_list_outlined,
        lines: [
          '${formatBigCountAr(submitted)} مستنية مراجعة · ${formatBigCountAr(contracted)} متعاقدة',
          '${formatBigCountAr(quoted)} عرض · ${formatBigCountAr(awaitingContract)} مستنية توقيع · ${formatBigCountAr(inReview)} قيد المراجعة',
        ],
      ),
      _WorkCard(
        opens: false,
        title: 'متأخر',
        hint: 'عدّى ميعاد التسليم',
        count: late.length,
        unit: _ordersWord(late.length),
        icon: Icons.warning_amber_outlined,
        lines: [
          if (late.isNotEmpty)
            '${late.first.orderNumber} · كان متأخر ${formatNumberAr(late.first.daysLate)} يوم',
          if (late.isEmpty) 'مفيش طلب عدّى ميعاده',
        ],
      ),
      _WorkCard(
        opens: false,
        title: 'مستني العميل',
        hint: 'عروض ومستندات عند العميل',
        count: waitingCustomer,
        unit: _ordersWord(waitingCustomer),
        icon: Icons.hourglass_bottom,
        lines: [
          '${formatBigCountAr(quoted)} عرض · ${formatBigCountAr(awaitingContract)} عقد مستني توقيع',
          '${formatBigCountAr(countOf(const {'awaiting_customer'}))} مستني رد العميل',
        ],
      ),
      _WorkCard(
        opens: false,
        title: 'آخر حركة',
        hint: 'آخر اللي حصل النهاردة',
        big: last?.customerName ?? 'مفيش',
        icon: Icons.notifications_none,
        lines: [
          if (last != null) '${last.orderNumber} · ${last.lastMessage}',
          if (last == null) 'مفيش رسالة جديدة من العملاء',
        ],
      ),
    ];
  }

  /// الخبير: طابوره هو، والطلبات الجديدة المشتركة لوحدهما كارت.
  List<_WorkCard> _expertCards(BuildContext context, List<EmployeeOrder> orders,
      List<D1BoardRow> rows, int inspections, int proofsWaiting) {
    final mine = [for (final o in orders) if (!o.isPool) o];
    final pool = [for (final o in orders) if (o.isPool) o];
    final deposit = [
      for (final o in mine)
        if (o.paid <= 0 &&
            o.remaining > 0 &&
            const {'contracted', 'in_production'}.contains(o.status))
          o
    ];
    final waiting = [
      for (final o in mine)
        if (const {
          'quoted',
          'negotiating',
          'verification_requested',
          'awaiting_contract',
          'awaiting_customer'
        }.contains(o.status))
          o
    ];
    EmployeeOrder? last;
    for (final o in mine) {
      if (o.lastMessageAt == null) continue;
      if (last == null || o.lastMessageAt!.isAfter(last.lastMessageAt!)) {
        last = o;
      }
    }
    return <_WorkCard>[
      _WorkCard(
        title: 'طابوري',
        hint: 'الطلبات اللي بقيت ليّا',
        count: mine.length,
        unit: _ordersWord(mine.length),
        icon: Icons.person_outline,
        lines: [
          for (final o in mine.take(2)) '${o.orderNumber} · ${o.customerName}',
          if (mine.isEmpty) 'مفيش طلب مسند ليك دلوقتي',
        ],
        onTap: () => _push(
            context,
            D1QueueScreen(
              scope: D1QueueScope.mine,
              onOpenOrder: onOpenOrder,
            )),
      ),
      _WorkCard(
        title: 'طلبات جديدة مشتركة',
        hint: 'مفيش خبير عليها — أول عرض بياخدها',
        count: pool.length,
        unit: _ordersWord(pool.length),
        icon: Icons.inbox_outlined,
        lines: [
          if (pool.isNotEmpty) 'بتظهر لكل الخبراء لحد ما حد يشتغل عليها',
          if (pool.isEmpty) 'كل الطلبات الجديدة بقى لها خبير',
        ],
        onTap: () => _push(
            context,
            D1QueueScreen(
              scope: D1QueueScope.pool,
              onOpenOrder: onOpenOrder,
            )),
      ),
      _WorkCard(
        title: 'مستنية دفعة مقدمة',
        hint: 'من طلباتي — العقد متعاقد والمقدمة لسه',
        count: deposit.length,
        unit: _ordersWord(deposit.length),
        icon: Icons.account_balance_wallet_outlined,
        lines: [
          for (final o in deposit.take(2))
            '${o.orderNumber} · لسه ${formatEgpAr(o.remaining)}',
          if (deposit.isEmpty) 'مفيش طلب مستني مقدمة',
        ],
        onTap: () => _push(
            context,
            D1QueueScreen(
              scope: D1QueueScope.depositDue,
              onOpenOrder: onOpenOrder,
            )),
      ),
      _WorkCard(
        title: 'مستنية رد العميل',
        hint: 'من طلباتي',
        count: waiting.length,
        unit: _ordersWord(waiting.length),
        icon: Icons.hourglass_bottom,
        lines: [
          for (final o in waiting.take(2)) '${o.orderNumber} · ${o.customerName}',
          if (waiting.isEmpty) 'مفيش عرض مستني رد',
        ],
        onTap: () => _push(
            context,
            D1QueueScreen(
              scope: D1QueueScope.waitingCustomer,
              onOpenOrder: onOpenOrder,
            )),
      ),
      _WorkCard(
        title: 'إثباتات دفع',
        hint: 'من طلباتي — مستنية تأكيدك',
        count: proofsWaiting,
        unit: _proofWord(proofsWaiting),
        icon: Icons.receipt_long_outlined,
        lines: [
          if (proofsWaiting > 0) 'العميل رفع الإثبات ومستني رد',
          if (proofsWaiting == 0) 'مفيش إثبات مستني تأكيدك',
        ],
        onTap: () => _push(context, const D1ManagerProofsScreen()),
      ),
      _WorkCard(
        title: 'معاينات',
        hint: 'من طلباتي',
        count: inspections,
        unit: _visitWord(inspections),
        icon: Icons.event_available_outlined,
        lines: [
          if (inspections > 0) 'محجوزة في القاعدة ومستنية تتأكد',
          if (inspections == 0) 'مفيش معاينة محجوزة',
        ],
        onTap: () => _push(context, const D1ManagerBookingsScreen()),
      ),
      _WorkCard(
        title: 'آخر حركة',
        hint: 'آخر اللي حصل على طلباتي',
        big: last?.customerName ?? 'مفيش',
        icon: Icons.notifications_none,
        lines: [
          if (last != null) '${last.orderNumber} · ${last.lastMessage}',
          if (last == null) 'مفيش رسالة جديدة من العملاء',
        ],
        onTap: () => _push(context, const D1NotificationsScreen()),
      ),
    ];
  }

  /// النجّار: أوامر التصنيع بتاعته هو بس.
  List<_WorkCard> _carpenterCards(BuildContext context,
      List<ProductionOrder> production, int missingPhotos, List<EmployeeOrder> orders) {
    final running = [
      for (final o in production)
        if (o.status == 'in_production') o
    ];
    final done = [
      for (final o in production)
        if (o.status == 'ready_for_delivery' || o.status == 'delivered') o
    ];
    final late = [
      for (final o in production)
        if (o.isLate && o.status != 'delivered') o
    ];
    return <_WorkCard>[
      _WorkCard(
        title: 'شغلي',
        hint: 'طلبات التصنيع بتاعتك',
        count: production.length,
        unit: _ordersWord(production.length),
        icon: Icons.view_list_outlined,
        lines: [
          for (final o in production.take(2)) '${o.orderNumber} · ${o.stageName}',
          if (production.isEmpty) 'مفيش أمر تصنيع باسمك',
        ],
        onTap: () => _push(
            context, D1ProductionOrdersScreen(onOpen: onOpenOrder)),
      ),
      _WorkCard(
        title: 'في التصنيع',
        hint: 'مرحلة شغالة دلوقتي',
        count: running.length,
        unit: _ordersWord(running.length),
        icon: Icons.handyman_outlined,
        lines: [
          for (final o in running.take(2)) '${o.orderNumber} · ${o.stageName}',
          if (running.isEmpty) 'مفيش مرحلة مفتوحة',
          if (late.isNotEmpty) '${formatBigCountAr(late.length)} متأخر',
        ],
        onTap: () => _push(context,
            D1ProductionOrdersScreen(onOpen: onOpenOrder, only: D1ProductionOnly.running)),
      ),
      _WorkCard(
        title: 'مستنية صور',
        hint: 'مرحلة محتاجة صور',
        count: missingPhotos,
        unit: missingPhotos == 1 ? 'مرحلة' : 'مراحل',
        icon: Icons.photo_camera_outlined,
        lines: [
          if (missingPhotos > 0) 'مراحل اتسجلت من غير صور',
          if (missingPhotos == 0) 'مفيش مرحلة مستنية صور',
        ],
        onTap: () => _push(context,
            D1ProductionOrdersScreen(onOpen: onOpenOrder, only: D1ProductionOnly.needsPhotos)),
      ),
      _WorkCard(
        title: 'خلصت',
        hint: 'جاهز للتسليم أو اتسلّم',
        count: done.length,
        unit: _ordersWord(done.length),
        icon: Icons.check_circle_outline,
        lines: [
          for (final o in done.take(2)) '${o.orderNumber} · ${o.stageName}',
          if (done.isEmpty) 'مفيش أمر خلص',
        ],
        onTap: () => _push(context,
            D1ProductionOrdersScreen(onOpen: onOpenOrder, only: D1ProductionOnly.done)),
      ),
    ];
  }

  /// باقي أدوار الموظفين: الكروت الستة اللي كانت موجودة زي ما هي.
  List<_WorkCard> _employeeCards(BuildContext context, List<EmployeeOrder> all,
      List<D1BoardRow> rows, int inspections, int proofsWaiting) {
    final fresh = [
      for (final o in all)
        if (o.status == 'submitted') o
    ];
    double paid = 0;
    double due = 0;
    for (final o in all) {
      paid += o.paid;
      if (o.remaining > 0) due += o.remaining;
    }
    EmployeeOrder? lastTouched;
    for (final o in all) {
      if (o.lastMessageAt == null) continue;
      if (lastTouched == null ||
          o.lastMessageAt!.isAfter(lastTouched.lastMessageAt!)) {
        lastTouched = o;
      }
    }
    return <_WorkCard>[
      _WorkCard(
        title: 'الطابور',
        hint: 'طلبات محتاجة إجراء منك',
        count: rows.length,
        unit: _ordersWord(rows.length),
        icon: Icons.view_list_outlined,
        lines: [
          for (final r in rows.take(2))
            '${r.order.customerName} · ${r.order.orderNumber}',
        ],
        onTap: () => _push(
            context,
            D1QueueScreen(
              scope: D1QueueScope.all,
              onOpenOrder: onOpenOrder,
            )),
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
        big: lastTouched?.customerName ?? 'مفيش',
        icon: Icons.notifications_none,
        lines: [
          if (lastTouched != null) lastTouched.lastMessage,
          if (lastTouched == null) 'مفيش رسالة جديدة من العملاء',
        ],
        onTap: () => _push(context, const D1NotificationsScreen()),
      ),
    ];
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
    this.onTap,
    this.opens = true,
    this.count,
    this.unit = '',
    this.big = '',
    this.lines = const [],
  });

  final String title;
  final String hint;
  final IconData icon;
  final VoidCallback? onTap;

  /// كروت الأرقام بس مالهاش وجهة، فمفيش سهم بيوعد بحاجة مش موجودة.
  final bool opens;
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
                  if (card.opens)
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
              else if ((n ?? 0) <= 1)
                // «٠» نقطة و«١» شرطة على المقاس الكبير، فالاتنين كلام.
                Text(
                  formatBigCountAr(n),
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
                    Text(
                      formatBigCountAr(n),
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
