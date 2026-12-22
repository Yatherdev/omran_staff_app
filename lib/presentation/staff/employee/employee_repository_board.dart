part of 'employee_repository.dart';

// ---------------------------------------------------------------------------
// Orders board — moved out of employee_orders_screen.
// ---------------------------------------------------------------------------

String _text(dynamic value) => value == null ? '' : '$value';
/// صف واحد في قائمة الطلبات — كل حاجة الكارت بيرسمها، من نفس الـquery.
/// المصادر من نفس مصادر البيانات: requests · profiles · categories · quotes ·
/// quote_versions · order_payments · order_contracts · request_status_history ·
/// tasks · bookings · order_stages.
class EmployeeOrderRow {
  const EmployeeOrderRow({
    required this.id,
    required this.orderNumber,
    required this.customerName,
    required this.categoryName,
    required this.areaText,
    required this.status,
    required this.budgetBand,
    required this.total,
    required this.paid,
    required this.isLate,
    required this.daysLate,
    required this.untouched,
    required this.submittedAt,
    required this.lastMoveStatus,
    required this.lastMoveAt,
    required this.openTaskTitle,
    required this.bookingKind,
    required this.bookingAt,
    required this.deliveryDate,
    required this.handoverOn,
  });

  final String id;
  final String orderNumber;
  final String customerName;
  final String categoryName;
  final String areaText;
  final String status;
  final String? budgetBand;

  /// quote_versions.total — null معناها لسه من غير سعر (مش صفر).
  final num? total;

  /// مجموع order_payments اللي state = paid.
  final num paid;

  final bool isLate;
  final int daysLate;
  final bool untouched;
  final DateTime? submittedAt;

  /// request_status_history: آخر حركة (to_status + created_at).
  final String? lastMoveStatus;
  final DateTime? lastMoveAt;

  /// tasks.title لو فيه تاسك مفتوح على الطلب.
  final String? openTaskTitle;

  /// bookings: أقرب حجز مستني تأكيد.
  final String? bookingKind;
  final DateTime? bookingAt;

  /// order_contracts.delivery_date.
  final DateTime? deliveryDate;

  /// order_stages: تاريخ التسليم الفعلي (stage_key = handover).
  final DateTime? handoverOn;

  /// الباقي بيتحسب في Dart من الرقمين اللي على الشاشة (قاعدة الفلوس ٢).
  num? get remaining => total == null ? null : total! - paid;

  bool get isDone =>
      status == 'delivered' ||
      status == 'closed' ||
      status == 'cancelled' ||
      status == 'rejected';

  /// المرحلة المالية (قسم ٤): budget / quote / agreed.
  String get moneyPhase {
    switch (status) {
      case 'submitted':
      case 'in_review':
      case 'awaiting_customer':
        return 'budget';
      case 'quoted':
      case 'negotiating':
      case 'verification_requested':
        return 'quote';
      case 'cancelled':
      case 'rejected':
        return paid > 0 ? 'agreed' : 'budget';
      default:
        return 'agreed';
    }
  }

  /// «المطلوب منك» (قسم ٩.٥): التاسك المفتوح الأول، وبعده خريطة الحالة.
  String? get actionText {
    final task = openTaskTitle?.trim() ?? '';
    if (task.isNotEmpty) return task;
    switch (status) {
      case 'submitted':
        if (orderNumber.trim().isEmpty || areaText.trim().isEmpty) {
          return 'كمّل بيانات الطلب';
        }
        return 'ارفع الطلب وابعت عرض السعر';
      case 'in_review':
        return 'راجع الطلب وحدّد الخطوة الجاية';
      case 'awaiting_customer':
        return 'مستني رد العميل — تابع لو عدّى يومين';
      case 'quoted':
        return 'كمّل عرض السعر وابعته للعميل';
      case 'negotiating':
        return 'راجع تفاوض العميل';
      case 'verification_requested':
        return 'ردّ على طلب التوثيق';
      case 'ready_for_delivery':
        return 'حدّد موعد التسليم';
      default:
        return null;
    }
  }

  /// السطر الهادي لما مفيش تصرّف مطلوب من الموظف (قسم ٩.٦).
  String? get quietLine {
    if (actionText != null) return null;
    switch (status) {
      case 'awaiting_contract':
      case 'contracted':
        if (bookingKind != null && bookingAt != null) {
          return 'مستني ${bookingKindAr(bookingKind)} · '
              '${formatDateAr(bookingAt!.toIso8601String())}';
        }
        return 'مستني خطوة العميل';
      case 'in_production':
        if (deliveryDate != null) {
          return 'الورشة شغّالة · التسليم المتوقع '
              '${formatDateAr(deliveryDate!.toIso8601String())}';
        }
        return 'الورشة شغّالة · مفيش ميعاد تسليم مسجّل';
      case 'delivered':
        if (handoverOn != null) {
          return 'اتسلم · الضمان يبدأ '
              '${formatDateAr(handoverOn!.toIso8601String())}';
        }
        if (deliveryDate != null) {
          return 'اتسلم · الضمان يبدأ '
              '${formatDateAr(deliveryDate!.toIso8601String())}';
        }
        return 'اتسلم';
      case 'closed':
        final left = remaining ?? 0;
        if (left > 0) return 'الطلب مقفول · فيه باقي ${formatEgpAr(left)}';
        return 'الطلب مقفول · مفيش مستحقات';
      case 'cancelled':
      case 'rejected':
        return 'الطلب مقفول · مفيش مستحقات';
      default:
        return null;
    }
  }
}

/// كل الطلبات (غير المسودة) في رحلة واحدة، وكل الأرقام اللي الكارت محتاجها.
/// بيسمع authStateProvider و tick الطلبات زي باقي بروفايدرات الموظف،
/// فالتحديث من التطبيق التاني أو من زميل بيوصل من غير refresh يدوي.
/// عدد الطلبات في الصفحة. القايمة بتحمّل صفحة زيادة كل ما توصل لآخرها،
/// فمفيش زرار «حمّل أكتر» ومفيش طلبات قديمة بتختفي.
const int staffOrdersPageSize = 100;

/// رقم الصفحة المطلوبة في قايمة طلبات الموظف.
final employeeOrdersPageProvider = StateProvider<int>((ref) => 1);

/// في طلبات أقدم لسه ما اتحمّلتش؟ بنعرفها من إن آخر صفحة طلعت مليانة.
final employeeOrdersHasMoreProvider = Provider<bool>((ref) {
  final page = ref.watch(employeeOrdersPageProvider);
  final count = ref.watch(employeeOrdersBoardProvider).valueOrNull?.length ?? 0;
  return count >= page * staffOrdersPageSize;
});

final employeeOrdersBoardProvider =
    FutureProvider<List<EmployeeOrderRow>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final page = ref.watch(employeeOrdersPageProvider);

  final client = Supabase.instance.client;
  final uid = client.auth.currentUser?.id;
  if (uid == null) return const [];

  final requestRows = await client
      .from('requests')
      .select('id, order_number, status, category_id, customer_id, budget_band, '
          'area_text, submitted_at, created_at, staff_first_action_at')
      .eq('draft', false)
      .order('created_at', ascending: false)
      .range(0, page * staffOrdersPageSize - 1)
      .timeout(const Duration(seconds: 10)) as List;

  if (requestRows.isEmpty) return const [];
  final ids = [for (final r in requestRows) (r as Map)['id'] as String];

  final customerIds = <String>[];
  for (final r in requestRows) {
    final customerId = (r as Map)['customer_id'];
    if (customerId is String && customerId.isNotEmpty) customerIds.add(customerId);
  }

  // نسخ العروض بتتقرا لعروض الطلبات المعروضة بس.
  final quoteRows = await client
      .from('quotes')
      .select('id, request_id, current_version_id')
      .inFilter('request_id', ids)
      .timeout(const Duration(seconds: 10));
  final quoteIds = [
    for (final q in quoteRows as List) (q as Map)['id'] as String,
  ];

  final results = await Future.wait([
    customerIds.isEmpty
        ? Future.value(const <Map<String, dynamic>>[])
        : client
            .from('profiles')
            .select('id, full_name')
            .inFilter('id', customerIds),
    client.from('categories').select('id, name_ar'),
    Future.value(quoteRows),
    quoteIds.isEmpty
        ? Future.value(const <dynamic>[])
        : client
            .from('quote_versions')
            .select('id, quote_id, total')
            .inFilter('quote_id', quoteIds),
    client
        .from('order_payments')
        .select('request_id, amount_egp, state')
        .inFilter('request_id', ids),
    client
        .from('order_contracts')
        .select('request_id, delivery_date')
        .inFilter('request_id', ids),
    client
        .from('request_status_history')
        .select('request_id, to_status, created_at')
        .inFilter('request_id', ids)
        .order('created_at', ascending: false),
    client
        .from('tasks')
        .select('request_id, title, status, due_at, created_at')
        .inFilter('request_id', ids)
        .inFilter('status', ['open', 'in_progress'])
        .order('created_at', ascending: false),
    client
        .from('bookings')
        .select('request_id, kind, status, scheduled_at')
        .inFilter('request_id', ids)
        .inFilter('status', ['requested', 'confirmed'])
        .order('scheduled_at', ascending: true),
    client
        .from('order_stages')
        .select('request_id, stage_key, happened_on, created_at')
        .inFilter('request_id', ids)
        .order('created_at', ascending: false),
  ]);

  final profiles = {for (final p in results[0]) (p as Map)['id']: p};
  final categories = {for (final c in results[1]) (c as Map)['id']: c};
  final versions = {for (final v in results[3]) (v as Map)['id']: v};

  // الإجمالي = quote_versions.total بتاع quotes.current_version_id.
  final totalByRequest = <String, num>{};
  for (final q in results[2]) {
    final row = q as Map;
    final version = versions[row['current_version_id']];
    final total = version is Map ? version['total'] as num? : null;
    if (total != null && total > 0) {
      totalByRequest[_text(row['request_id'])] = total;
    }
  }

  // المدفوع = مجموع order_payments.amount_egp اللي state = paid.
  final paidByRequest = <String, num>{};
  for (final p in results[4]) {
    final row = p as Map;
    if (row['state'] != 'paid') continue;
    final id = _text(row['request_id']);
    final amount = (row['amount_egp'] as num?) ?? 0;
    paidByRequest[id] = (paidByRequest[id] ?? 0) + amount;
  }

  final deliveryByRequest = <String, DateTime>{};
  for (final c in results[5]) {
    final row = c as Map;
    final date = DateTime.tryParse(_text(row['delivery_date']));
    if (date != null) deliveryByRequest[_text(row['request_id'])] = date;
  }

  final lastMoveByRequest = <String, Map>{};
  for (final h in results[6]) {
    final row = h as Map;
    lastMoveByRequest.putIfAbsent(_text(row['request_id']), () => row);
  }

  final taskByRequest = <String, String>{};
  for (final t in results[7]) {
    final row = t as Map;
    final title = row['title'];
    if (title is String && title.trim().isNotEmpty) {
      taskByRequest.putIfAbsent(_text(row['request_id']), () => title);
    }
  }

  final bookingByRequest = <String, Map>{};
  for (final b in results[8]) {
    final row = b as Map;
    bookingByRequest.putIfAbsent(_text(row['request_id']), () => row);
  }

  final handoverByRequest = <String, DateTime>{};
  for (final s in results[9]) {
    final row = s as Map;
    if (row['stage_key'] != 'handover') continue;
    final on = DateTime.tryParse(_text(row['happened_on']));
    if (on != null) handoverByRequest.putIfAbsent(_text(row['request_id']), () => on);
  }

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final out = <EmployeeOrderRow>[];

  for (final r in requestRows) {
    final m = r as Map;
    final id = _text(m['id']);
    final status = _text(m['status']);
    final customerId = m['customer_id'];
    final profile = customerId is String ? profiles[customerId] : null;
    final categoryId = m['category_id'];
    final category = categoryId == null ? null : categories[categoryId];
    final delivery = deliveryByRequest[id];
    final terminal = status == 'delivered' ||
        status == 'closed' ||
        status == 'cancelled' ||
        status == 'rejected';
    // متأخر = ميعاد تسليم فات والطلب لسه شغّال.
    var daysLate = 0;
    if (delivery != null && delivery.isBefore(today) && !terminal) {
      daysLate = today.difference(delivery).inDays;
    }
    final late = daysLate > 0;
    final lastMove = lastMoveByRequest[id];
    final booking = bookingByRequest[id];

    out.add(EmployeeOrderRow(
      id: id,
      orderNumber: _text(m['order_number']),
      customerName: profile is Map ? _text(profile['full_name']) : '',
      categoryName: category is Map ? _text(category['name_ar']) : '',
      areaText: _text(m['area_text']),
      status: status,
      budgetBand: m['budget_band'] as String?,
      total: totalByRequest[id],
      paid: paidByRequest[id] ?? 0,
      isLate: late,
      daysLate: daysLate,
      untouched: m['staff_first_action_at'] == null,
      submittedAt: DateTime.tryParse(_text(m['submitted_at'] ?? m['created_at'])),
      lastMoveStatus: lastMove == null ? null : _text(lastMove['to_status']),
      lastMoveAt: lastMove == null
          ? null
          : DateTime.tryParse(_text(lastMove['created_at'])),
      openTaskTitle: taskByRequest[id],
      bookingKind: booking == null ? null : _text(booking['kind']),
      bookingAt: booking == null
          ? null
          : DateTime.tryParse(_text(booking['scheduled_at'])),
      deliveryDate: delivery,
      handoverOn: handoverByRequest[id],
    ));
  }

  return out;
});
