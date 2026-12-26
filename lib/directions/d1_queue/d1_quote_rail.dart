part of 'd1_quote_editor.dart';

// ---------------------------------------------------------------------------
// العمود الجانبي في شاشة تسعير العرض (الشكل «ب»).
//
// فكرته: الموظف بيسعّر بند بند، وكل اللي العميل قاله — مقاساته وملاحظته
// وصوره وطلبه — قاعد جنبه في عمود ثابت، مش فوقه ومش في شاشة تانية.
//
// كل حاجة هنا مقروءة من بيانات حقيقية، ومفيش حقل مخترع:
//   * المقاسات: request_field_values (label_ar · value_cm · source)
//   * ملاحظة العميل: request_rooms.notes_ar
//   * الصور: request_photos مع الكابشن اللي كتبه العميل (note)
//   * مستوى الخامات / نطاق الميزانية / جاهزية المكان / الأولويات: requests
//   * طلبات العميل: صفوف requests بنفس customer_id
//
// على التابلت العمود ثابت على جنب الشغل. على الموبايل نفس العمود بيتسحب
// من الجناب (endDrawer) — مفيش نسخة مصغّرة تانية من الشكل.
// ---------------------------------------------------------------------------

/// مقاسات العمود — مطابقة للرندر المعتمد، مش تقديرية.
abstract final class _Rail {
  /// عرض العمود على التابلت.
  static const double width = 318;

  /// عرض العمود لما الشاشة تضيق (تابلت رأسي): نفس الترتيب بعرض أقل.
  static const double widthNarrow = 268;

  /// المسافة بين عمود الشغل والعمود الجانبي.
  static const double gap = 16;

  /// نصف قطر كروت العمود.
  static const double radius = 14;

  /// حشو الكارت الداخلي — نفس الحشو في كارت البند وكارت العمود.
  static const double pad = _Grid.pad;

  /// حشو الشاشة على التابلت.
  static const double pageWide = 24;

  /// حشو الشاشة على الموبايل.
  static const double pageNarrow = 16;

  /// أقل عرض يعرض العمود ثابت (التابلت). أقل من كده — الموبايل — بيتحول
  /// لدراور بيتسحب، عشان مساحة الشغل تفضل كلها.
  static const double breakpoint = 700;
}

/// شبكة ٨: مسافة واحدة بين الكروت، وحشو واحد للكارت، وارتفاع واحد للحقل.
/// الشاشة كلها بتقرا من هنا — مفيش رقم بيتكتب بالإيد في أي كارت.
abstract final class _Grid {
  /// بين الكروت وبين الأقسام.
  static const double gap = 16;

  /// حشو الكارت من الجهات الأربع.
  static const double pad = 16;

  /// ارتفاع أي حقل في الشاشة (كتابة أو اختيار).
  static const double fieldH = 48;

  /// حشو الحقل الأفقي — التسمية بتقف على نفس حافة اللي جوه الحقل.
  static const double fieldPad = 12;

  /// مساحة فاضية تحت آخر كارت عشان يبان كامل فوق الشريط السفلي.
  static const double bottom = 80;
}

/// سلم الخطوط: دور واحد لكل نوع نص، ومفيش مقاس بيتغيّر من كارت لكارت.
abstract final class _Type {
  /// عنوان كارت (كارت العمود) أو عنوان بند.
  static TextStyle title(StaffText t) => t.cardTitle; // ١٥/٧٠٠

  /// تسمية حقل أو صف.
  static TextStyle label(StaffText t) =>
      t.s(12, FontWeight.w600, AppColors.muted);

  /// قيمة جوه حقل أو صف.
  static TextStyle value(StaffText t) => t.cardValue; // ١٣/٦٠٠

  /// إجمالي أو رقم مهم.
  static TextStyle total(StaffText t) => t.cardValueBold; // ١٣/٧٠٠

  /// سطر مساعد صغير (عدد، مصدر، كابشن).
  static TextStyle meta(StaffText t) =>
      t.s(11, FontWeight.w400, AppColors.muted);

  /// نص شارة (pill) — نفس المقاس في الشاشة، واللون بييجي من الشارة.
  static TextStyle pill(StaffText t, Color fg) =>
      t.s(10, FontWeight.w600, fg);

  /// الرقم الكبير في الشريط السفلي.
  static TextStyle money(StaffText t) =>
      t.s(19, FontWeight.w700, AppColors.heading);
}

// --- data ----------------------------------------------------------------

/// طلب من طلبات نفس العميل — الوحدة اللي المبدّل بينقل بينها.
class QuoteOrderRef {
  const QuoteOrderRef({
    required this.id,
    required this.number,
    required this.category,
    required this.status,
  });

  final String id;
  final String number;
  final String category;
  final String status;

  String get statusAr => d1StatusAr(status);
}

/// صورة من صور المكان مع الكابشن اللي كتبه العميل.
class QuoteRailPhoto {
  const QuoteRailPhoto({required this.path, required this.caption});

  final String path;
  final String caption;
}

/// كل اللي العمود بيعرضه لطلب واحد.
class QuoteRailData {
  const QuoteRailData({
    required this.orderNumber,
    required this.status,
    required this.customerName,
    required this.phone,
    required this.areaText,
    required this.roomName,
    required this.measurements,
    required this.roomNote,
    required this.photos,
    required this.level,
    required this.budgetBand,
    required this.placeReady,
    required this.priorities,
    required this.orders,
  });

  final String orderNumber;
  final String status;
  final String customerName;
  final String phone;
  final String areaText;
  final String roomName;

  /// حقول الوحدة اللي العميل جاوبها، بمصدر كل واحد.
  final List<RequestFieldRow> measurements;
  final String roomNote;
  final List<QuoteRailPhoto> photos;

  /// على مستوى الطلب كله، مش الوحدة.
  final String level;
  final String budgetBand;
  final String placeReady;
  final List<String> priorities;

  final List<QuoteOrderRef> orders;

  String get statusAr => d1StatusAr(status);
}

/// مفتاح القراءة: الطلب + اسم الوحدة اللي العرض عليها.
typedef QuoteRailKey = ({String orderId, String roomName});

final quoteRailProvider =
    FutureProvider.autoDispose.family<QuoteRailData, QuoteRailKey>(
        (ref, key) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final client = Supabase.instance.client;
  const wait = Duration(seconds: 15);

  // ١) الطلب والعميل.
  final req = await client
      .from('requests')
      .select('id, order_number, status, customer_id, category_id, area_text, '
          'level, place_ready, budget_band, priorities, '
          'profiles!requests_customer_id_fkey(full_name, phone, area)')
      .eq('id', key.orderId)
      .maybeSingle()
      .timeout(wait);

  final customerId = req?['customer_id'] as String? ?? '';
  final profile = (req?['profiles'] as Map?)?.cast<String, dynamic>();

  // ٢) وحدات الطلب — منها الوحدة اللي العرض عليها.
  var rooms = const <dynamic>[];
  try {
    rooms = await client
        .rpc('staff_unit_rooms', params: {'p_request_id': key.orderId})
        .timeout(wait) as List;
  } catch (_) {
    // طلب قديم من غير وحدات: بنكمل بحقول الطلب نفسه.
  }

  Map<String, dynamic>? room;
  for (final row in rooms) {
    final m = Map<String, dynamic>.from(row as Map);
    room ??= m;
    final name = ((m['categories'] as Map?)?['name_ar'] as String? ?? '').trim();
    if (name.isNotEmpty && name == key.roomName.trim()) {
      room = m;
      break;
    }
  }
  final roomId = room?['id'] as String? ?? '';
  final roomCategoryId = room?['category_id'] as String? ?? '';
  final firstRoomId = rooms.isEmpty
      ? ''
      : ((rooms.first as Map)['id'] as String? ?? '');

  // ٣) المقاسات بمصدرها.
  final fieldRows = await client
      .from('request_field_values')
      .select('field_key, label_ar, value_cm, source, sort')
      .eq('request_id', key.orderId)
      .order('sort')
      .timeout(wait);

  final measurements = <RequestFieldRow>[];
  if (rooms.isEmpty) {
    for (final g in buildRequestFieldGroups(fieldRows, const [])) {
      measurements.addAll(g.rows);
    }
  } else {
    final prefix = roomCategoryId.isEmpty ? '' : '$roomCategoryId:';
    final mine = [
      for (final row in fieldRows)
        if (prefix.isEmpty || '${(row as Map)['field_key'] ?? ''}'.startsWith(prefix))
          row,
    ];
    for (final g in buildRequestFieldGroups(mine, [room])) {
      measurements.addAll(g.rows);
    }
  }

  // ٤) الصور مع كابشن العميل.
  final photoRows = await client
      .from('request_photos')
      .select('storage_path, note, kind, room_id, sort, created_at')
      .eq('request_id', key.orderId)
      .order('sort')
      .order('created_at')
      .timeout(wait);
  final photos = <QuoteRailPhoto>[];
  for (final row in photoRows as List) {
    final m = row as Map;
    final path = m['storage_path'] as String? ?? '';
    if (path.isEmpty) continue;
    final photoRoom = m['room_id'] as String?;
    final mine = rooms.isEmpty
        ? true
        : (photoRoom == roomId ||
            (roomId == firstRoomId && photoRoom == null));
    if (!mine) continue;
    final note = (m['note'] as String? ?? '').trim();
    final kind = m['kind'] as String? ?? '';
    photos.add(QuoteRailPhoto(
      path: path,
      caption: note.isNotEmpty
          ? note
          : (kind == 'place' ? 'صورة المكان' : 'صورة مرجعية'),
    ));
  }

  // ٥) طلبات نفس العميل — المبدّل.
  final orders = <QuoteOrderRef>[];
  if (customerId.isNotEmpty) {
    final rows = await client
        .from('requests')
        .select('id, order_number, status, category_id, created_at')
        .eq('customer_id', customerId)
        .order('created_at', ascending: false)
        .limit(12)
        .timeout(wait);
    final categoryIds = <String>{
      for (final r in rows as List)
        if ((r as Map)['category_id'] != null) r['category_id'] as String,
    };
    final names = <String, String>{};
    if (categoryIds.isNotEmpty) {
      final cats = await client
          .from('categories')
          .select('id, name_ar')
          .inFilter('id', categoryIds.toList())
          .timeout(wait);
      for (final c in cats as List) {
        names[(c as Map)['id'] as String] = c['name_ar'] as String? ?? '';
      }
    }
    for (final r in rows) {
      final m = r as Map;
      final id = m['id'] as String? ?? '';
      if (id.isEmpty) continue;
      orders.add(QuoteOrderRef(
        id: id,
        number: m['order_number'] as String? ?? '',
        category: names[m['category_id']] ?? '',
        status: m['status'] as String? ?? '',
      ));
    }
  }
  // الطلب اللي إحنا واقفين عليه الأول، والباقي بعده.
  orders.sort((a, b) {
    if (a.id == key.orderId) return -1;
    if (b.id == key.orderId) return 1;
    return 0;
  });

  final priorities = [
    for (final p in (req?['priorities'] as List? ?? const []))
      if (p.toString().trim().isNotEmpty) p.toString().trim(),
  ];

  return QuoteRailData(
    orderNumber: req?['order_number'] as String? ?? '',
    status: req?['status'] as String? ?? '',
    customerName: (profile?['full_name'] as String? ?? '').trim(),
    phone: (profile?['phone'] as String? ?? '').trim(),
    areaText: (req?['area_text'] as String? ?? '').trim().isEmpty
        ? (profile?['area'] as String? ?? '').trim()
        : (req!['area_text'] as String? ?? '').trim(),
    roomName: key.roomName.trim(),
    measurements: measurements,
    roomNote: (room?['notes_ar'] as String? ?? '').trim(),
    photos: photos,
    level: req?['level'] as String? ?? '',
    budgetBand: req?['budget_band'] as String? ?? '',
    placeReady: req?['place_ready'] as String? ?? '',
    priorities: priorities,
    orders: orders,
  );
});

// --- the rail ------------------------------------------------------------

/// العمود الجانبي كامل: طلبات العميل ← المقاسات ← الملاحظة ← الطلب ← الصور.
///
/// نفس الترتيب في التابلت والموبايل؛ الفرق إن الموبايل بيعرضه في دراور.
class QuoteRailPanel extends ConsumerWidget {
  const QuoteRailPanel({
    super.key,
    required this.orderId,
    required this.quoteId,
    required this.data,
    required this.onOpenOrder,
    this.onClose,
    this.padding,
  });

  final String orderId;
  final String quoteId;
  final AsyncValue<QuoteRailData> data;
  final void Function(QuoteOrderRef order) onOpenOrder;
  final VoidCallback? onClose;

  /// حشو العمود. null = حشو الكارت العادي (في الدراور)، وصفر على التابلت
  /// عشان العمود يقف على حافة الصفحة زي عمود الشغل.
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = data.valueOrNull;
    final pad = padding ??
        EdgeInsets.fromLTRB(
          _Rail.pad,
          _Rail.pad,
          _Rail.pad,
          _Rail.pad + (onClose == null ? 0 : 8),
        );
    return SingleChildScrollView(
      padding: pad,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
        if (d == null)
          const _RailCard(child: _RailLoading())
        else ...[
          if (onClose != null) ...[
            _RailDrawerHeader(onClose: onClose!, customer: d.customerName),
            const SizedBox(height: _Grid.gap),
          ],
          if (d.orders.length > 1) ...[
            _OrdersCard(
              orders: d.orders,
              currentId: orderId,
              onOpen: onOpenOrder,
            ),
            const SizedBox(height: _Grid.gap),
          ],
          // ملاحظة العميل فوق المقاسات: على التابلت الأفقي لازم تبان من غير
          // سكرول، والمقاسات بتبدأ بعدها.
          if (d.roomNote.isNotEmpty) ...[
            _NoteCard(text: d.roomNote),
            const SizedBox(height: _Grid.gap),
          ],
          _MeasuresCard(rows: d.measurements),
          const SizedBox(height: _Grid.gap),
          _OrderFactsCard(data: d),
          const SizedBox(height: _Grid.gap),
          _PhotosCard(photos: d.photos),
        ],
        ],
      ),
    );
  }
}

class _RailLoading extends StatelessWidget {
  const _RailLoading();

  @override
  Widget build(BuildContext context) {
    // بدون مؤشّر دوّار: العمود بيتحمّل مع الشاشة، والدوّار بيمنع أي انتظار
    // ثابت (وفي الصور المرجعية بيطلع نص لودر).
    return Text(
      'بيتحمّل…',
      style: _Type.meta(StaffText.of(context)),
    );
  }
}

/// رأس الدراور على الموبايل: اسم العميل وزر إغلاق.
class _RailDrawerHeader extends StatelessWidget {
  const _RailDrawerHeader({required this.onClose, required this.customer});

  final VoidCallback onClose;
  final String customer;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            customer.isEmpty ? 'بيانات الطلب' : customer,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _Type.total(t),
          ),
        ),
        InkWell(
          onTap: onClose,
          borderRadius: BorderRadius.circular(8),
          child: const Padding(
            padding: EdgeInsets.all(4),
            child: Icon(Icons.close, size: 18, color: AppColors.muted),
          ),
        ),
      ],
    );
  }
}

// --- cards ---------------------------------------------------------------

/// كارت العمود: سطح أبيض، حدود رفيعة، ونصف قطر ١٤.
class _RailCard extends StatelessWidget {
  const _RailCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(_Rail.pad),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(_Rail.radius),
        border: Border.all(color: AppColors.hairline),
      ),
      child: child,
    );
  }
}

/// عنوان قسم داخل الكارت: العنوان يمين، والعدّاد/التلميح على الشمال.
class _RailHead extends StatelessWidget {
  const _RailHead({required this.title, this.hint});

  final String title;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: _Type.title(t),
            ),
          ),
          if (hint != null && hint!.isNotEmpty)
            Text(
              hint!,
              style: _Type.meta(t),
            ),
        ],
      ),
    );
  }
}

/// طلبات العميل — المبدّل. الطلب الحالي غامق، والباقي بيفتح عرضه.
class _OrdersCard extends StatelessWidget {
  const _OrdersCard({
    required this.orders,
    required this.currentId,
    required this.onOpen,
  });

  final List<QuoteOrderRef> orders;
  final String currentId;
  final void Function(QuoteOrderRef order) onOpen;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    return _RailCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _RailHead(
            title: 'طلبات العميل',
            hint: '${formatNumberAr(orders.length)} طلبات',
          ),
          for (var i = 0; i < orders.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            _row(context, t, orders[i], orders[i].id == currentId),
          ],
        ],
      ),
    );
  }

  Widget _row(BuildContext context, StaffText t, QuoteOrderRef o, bool current) {
    final fg = current ? AppColors.onPrimary : AppColors.heading;
    final sub = current ? AppColors.onPrimary.withValues(alpha: 0.75) : AppColors.muted;
    return InkWell(
      onTap: current ? null : () => onOpen(o),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: _Grid.fieldPad, vertical: 8),
        decoration: BoxDecoration(
          color: current ? AppColors.primary : AppColors.inputFill,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: current ? AppColors.primary : AppColors.hairline,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    o.number.isEmpty ? '—' : o.number,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _Type.total(t).copyWith(color: fg),
                  ),
                ),
                if (current)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.onPrimary.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      o.statusAr,
                      style: _Type.pill(t, AppColors.onPrimary),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              [
                if (o.category.isNotEmpty) o.category,
                if (!current) o.statusAr,
              ].join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _Type.meta(t).copyWith(color: sub),
            ),
          ],
        ),
      ),
    );
  }
}

/// مقاسات القسم: الليبل يمين، الرقم في النص، ومصدره على الشمال.
class _MeasuresCard extends StatelessWidget {
  const _MeasuresCard({required this.rows});

  final List<RequestFieldRow> rows;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    return _RailCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _RailHead(title: 'مقاسات القسم', hint: 'سم · من العميل'),
          if (rows.isEmpty)
            Text(
              'العميل مجاوبش على مقاسات القسم.',
              style: _Type.meta(t),
            )
          else
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const Divider(height: 1, thickness: 1, color: AppColors.hairline),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        rows[i].label.isEmpty ? '—' : rows[i].label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _Type.label(t).copyWith(color: AppColors.body, fontWeight: FontWeight.w400),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      rows[i].valueCm == null
                          ? '—'
                          : '${formatNumberAr(rows[i].valueCm!)} سم',
                      style: _Type.title(t),
                    ),
                    const SizedBox(width: 6),
                    SourcePill(source: rows[i].source),
                  ],
                ),
              ),
            ],
        ],
      ),
    );
  }
}

/// حبّة المصدر: مقاس / تقديري / مش معروف. اللون من رموز التطبيق.
class SourcePill extends StatelessWidget {
  const SourcePill({super.key, required this.source});

  /// measured | estimated | unknown (زي ما هي في القاعدة).
  final String source;

  @override
  Widget build(BuildContext context) {
    final (label, fg, bg) = switch (source) {
      'measured' => ('مقاس', AppColors.success, AppColors.successTint),
      'estimated' => ('تقديري', AppColors.warning, AppColors.warningTint),
      _ => ('مش معروف', AppColors.muted, AppColors.hairline),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(label, style: _Type.pill(StaffText.of(context), fg)),
        ],
      ),
    );
  }
}

/// ملاحظة العميل على القسم — نصه هو، بعلامة اقتباس على اليمين.
class _NoteCard extends StatelessWidget {
  const _NoteCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    return _RailCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _RailHead(title: 'ملاحظة العميل', hint: 'كتبها بنفسه'),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  text,
                  style: _Type.value(t).copyWith(height: 1.6),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 3,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.hairline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// الطلب كله: مستوى الخامات، الميزانية، جاهزية المكان، والأولويات.
class _OrderFactsCard extends StatelessWidget {
  const _OrderFactsCard({required this.data});

  final QuoteRailData data;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    final facts = <String, String>{
      'مستوى الخامات': journeyLevelAr(data.level) ?? '—',
      'الميزانية': journeyBudgetAr(data.budgetBand) ?? '—',
      'جاهزية المكان': journeyPlaceAr(data.placeReady) ?? '—',
    };
    return _RailCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _RailHead(title: 'الطلب', hint: 'على مستوى الطلب'),
          for (final e in facts.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      e.key,
                      style: _Type.label(t),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    e.value,
                    style: _Type.total(t),
                  ),
                ],
              ),
            ),
          if (data.priorities.isNotEmpty) ...[
            const SizedBox(height: 4),
            Wrap(
              spacing: 5,
              runSpacing: 5,
              children: [
                for (final p in data.priorities)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.inputFill,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.hairline),
                    ),
                    child: Text(
                      p,
                      style: _Type.pill(t, AppColors.labelSection),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// صور المكان: مربعين في الصف، وتحت كل صورة الكابشن اللي كتبه العميل.
class _PhotosCard extends ConsumerWidget {
  const _PhotosCard({required this.photos});

  final List<QuoteRailPhoto> photos;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = StaffText.of(context);
    return _RailCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _RailHead(
            title: 'الصور',
            hint: '${formatNumberAr(photos.length)} صور',
          ),
          if (photos.isEmpty)
            Text(
              'العميل مرفعش صور.',
              style: _Type.meta(t),
            )
          else
            LayoutBuilder(
              builder: (context, box) {
                final w = (box.maxWidth - 6) / 2;
                return Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final p in photos)
                      SizedBox(
                        width: w,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: SizedBox(
                                height: 44,
                                child: _RailPhotoTile(path: p.path),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              p.caption,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _Type.meta(t),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _RailPhotoTile extends ConsumerWidget {
  const _RailPhotoTile({required this.path});

  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(
      staffSignedUrlProvider(staffPhotoKey('request-media', path)),
    );
    return url.when(
      loading: () => Container(color: AppColors.inputFill),
      error: (_, __) => Container(
        color: AppColors.inputFill,
        child: const Icon(Icons.image_outlined, size: 16, color: AppColors.muted),
      ),
      data: (u) => u.isEmpty
          ? Container(
              color: AppColors.inputFill,
              child: const Icon(Icons.image_outlined,
                  size: 16, color: AppColors.muted),
            )
          : AppImage(url: u, fit: BoxFit.cover),
    );
  }
}

// --- header + money bar --------------------------------------------------

/// رأس الشاشة: رقم الطلب وحالته، والعميل تحته، وزر فتح العمود على الموبايل.
class QuoteSheetHeader extends StatelessWidget {
  const QuoteSheetHeader({
    super.key,
    required this.data,
    required this.roomName,
    required this.onOpenRail,
    required this.padding,
  });

  final QuoteRailData? data;
  final String roomName;
  final VoidCallback? onOpenRail;
  final double padding;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    final d = data;
    final number = (d?.orderNumber ?? '').isEmpty ? '—' : d!.orderNumber;
    return Container(
      color: AppColors.surface,
      padding: EdgeInsets.fromLTRB(padding, 12, padding, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Text(
                      number,
                      style: t.sheetTitle,
                    ),
                    const SizedBox(width: 8),
                    if (d != null && d.status.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.warningTint,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 5,
                              height: 5,
                              decoration: const BoxDecoration(
                                color: AppColors.warning,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              d.statusAr,
                              style: _Type.pill(t, AppColors.warning),
                            ),
                          ],
                        ),
                      ),
                    if (roomName.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Text(
                        '· $roomName',
                        style: _Type.meta(t),
                      ),
                    ],
                  ],
                ),
              ),
              if (onOpenRail != null)
                TextButton.icon(
                  onPressed: onOpenRail,
                  icon: const Icon(Icons.view_sidebar_outlined, size: 16),
                  label: Text(
                    'بيانات الطلب',
                    style: _Type.label(t).copyWith(color: AppColors.primary),
                  ),
                ),
            ],
          ),
          if (d != null) ...[
            const SizedBox(height: 2),
            Text(
              [
                d.customerName.isEmpty ? 'عميل' : d.customerName,
                if (d.phone.isNotEmpty) d.phone,
                if (d.areaText.isNotEmpty) d.areaText,
              ].join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _Type.meta(t),
            ),
          ],
        ],
      ),
    );
  }
}

/// شريط الفلوس تحت: الإجمالي والمقدم على اليمين، والحفظ والإرسال على الشمال.
class QuoteMoneyBar extends StatelessWidget {
  const QuoteMoneyBar({
    super.key,
    required this.total,
    required this.depositPercent,
    required this.deposit,
    required this.balance,
    required this.padding,
    required this.onSave,
    required this.onSend,
    required this.sendLabel,
    required this.canSend,
    required this.busy,
    this.onNewVersion,
    this.note,
  });

  final double total;
  final int depositPercent;
  final double deposit;
  final double balance;
  final double padding;
  final VoidCallback? onSave;
  final VoidCallback? onSend;
  final String sendLabel;
  final bool canSend;
  final bool busy;
  final VoidCallback? onNewVersion;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.hairline)),
      ),
      padding: EdgeInsets.fromLTRB(padding, 8, padding, 8),
      child: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, box) {
            // على التابلت: الفلوس يمين والأزرار شمال في سطر واحد.
            // على الموبايل: الفلوس في سطر، والأزرار بعرض الشاشة تحتها.
            final wide = box.maxWidth >= 560;
            final money = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (note != null && note!.isNotEmpty)
                  Text(
                    note!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _Type.meta(t).copyWith(color: AppColors.warning),
                  ),
                Text(
                  'المقدم ٪${formatNumberAr(depositPercent)} · '
                  '${formatEgpAr(deposit)}'
                  '${wide ? ' · الباقي ${formatEgpAr(balance)}' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _Type.meta(t),
                ),
                Text(
                  formatEgpAr(total),
                  style: _Type.money(t),
                ),
              ],
            );

            final save = StaffButton(
              label: busy ? 'بيتحفظ…' : 'حفظ المسودة',
              kind: StaffButtonKind.secondary,
              onPressed: busy ? null : onSave,
            );
            final send = StaffButton(
              label: sendLabel,
              onPressed: busy || !canSend ? null : onSend,
            );
            final newer = StaffButton(
              label: 'تعديل = عرض جديد',
              kind: StaffButtonKind.secondary,
              onPressed: busy ? null : onNewVersion,
            );

            if (!wide) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  money,
                  const SizedBox(height: 8),
                  if (onNewVersion != null)
                    newer
                  else
                    Row(
                      children: [
                        Expanded(child: save),
                        const SizedBox(width: 8),
                        Expanded(child: send),
                      ],
                    ),
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: money),
                const SizedBox(width: 12),
                if (onNewVersion != null)
                  SizedBox(width: 176, child: newer)
                else ...[
                  SizedBox(width: 150, child: save),
                  const SizedBox(width: 8),
                  SizedBox(width: 190, child: send),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
