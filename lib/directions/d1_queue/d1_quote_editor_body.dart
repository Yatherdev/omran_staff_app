part of 'd1_quote_editor.dart';

class _QuoteEditor extends ConsumerStatefulWidget {
  const _QuoteEditor({required this.orderId, required this.quoteId});

  final String orderId;
  final String quoteId;

  @override
  ConsumerState<_QuoteEditor> createState() => _QuoteEditorState();
}

class _QuoteEditorState extends ConsumerState<_QuoteEditor> {
  final List<_ItemDraft> _items = [];

  /// الطلب والعرض اللي الشاشة واقفة عليهم دلوقتي. المبدّل بيغيّرهم في نفس
  /// الشاشة، فمش بنعتمد على اللي جاي من برّه بعد أول تحميل.
  late String _orderId = widget.orderId;
  late String _quoteId = widget.quoteId;

  /// الطلب المختار لسه مفيش له عرض سعر — بنعرض بطاقة البدء بدل المحرر.
  bool _hasQuote = true;

  /// الدراور (العمود الجانبي على الموبايل) مفتوح — بيقفل زرار قفل الهيدر.
  bool _railOpen = false;
  final List<_MatDraft> _mats = [];
  final _warranty = TextEditingController();
  final _exclusions = TextEditingController();
  final _deposit = TextEditingController();
  final _validUntil = TextEditingController();
  final _leadDays = TextEditingController();
  final _warrantyMonths = TextEditingController();
  final _replacementDays = TextEditingController();

  String? _confidence;
  int _defaultDeposit = 40;
  String _roomName = '';
  String? _versionId;
  String _status = 'draft';
  String _offerNumber = '';
  bool _loaded = false;
  bool _busy = false;
  String? _error;

  bool get _editable => _versionId == null || _status == 'draft';

  /// نسبة المقدم اللي الورقة بتطبعها: اللي الموظف كتبه، وإلا نسبة الإعدادات.
  int get _depositPercent {
    final typed = parseIntAr(_deposit.text);
    if (typed != null && typed > 0 && typed <= 100) return typed;
    return _defaultDeposit;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    for (final i in _items) {
      i.dispose();
    }
    for (final m in _mats) {
      m.dispose();
    }
    _warranty.dispose();
    _exclusions.dispose();
    _deposit.dispose();
    _leadDays.dispose();
    _warrantyMonths.dispose();
    _replacementDays.dispose();
    _validUntil.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!_hasQuote || _quoteId.isEmpty) {
      if (mounted) setState(() => _loaded = true);
      return;
    }
    try {
      final d = await ref.read(quoteDraftProvider(_quoteId).future);
      if (!mounted) return;
      setState(() {
        _roomName = d.roomName;
        _versionId = d.versionId;
        _status = d.status;
        _offerNumber = d.offerNumber;
        _confidence = d.pricingConfidence;
        _warranty.text = d.warrantyTerms;
        _exclusions.text = d.exclusions;
        _deposit.text =
            d.depositPercent == null ? '' : formatNumberAr(d.depositPercent);
        _defaultDeposit = d.depositPercent ?? 40;
        _validUntil.text = d.validUntil;
        _leadDays.text =
            d.leadDays == null ? '' : formatNumberAr(d.leadDays);
        _warrantyMonths.text =
            d.warrantyMonths == null ? '' : formatNumberAr(d.warrantyMonths);
        _replacementDays.text =
            d.replacementDays == null ? '' : formatNumberAr(d.replacementDays);
        for (final i in _items) {
          i.dispose();
        }
        _items
          ..clear()
          ..addAll([for (final i in d.items) _ItemDraft(from: i)]);
        if (_items.isEmpty) _items.add(_ItemDraft());
        for (final m in _mats) {
          m.dispose();
        }
        _mats
          ..clear()
          ..addAll([for (final m in d.materials) _MatDraft(from: m)]);
        _loaded = true;
      });
    } catch (e) {
      // القراءة ممكن تفشل (شبكة، صلاحية، عمود) — الشاشة تقول السبب بدل ما
      // تفضل على التحميل للأبد.
      if (mounted) {
        setState(() {
          _error = staffErrorMessage(e);
          _loaded = true;
        });
      }
    }
  }

  double get _total =>
      _items.fold(0, (s, i) => s + i.lineTotal);

  /// بنود مكتوب لها اسم من غير سعر — العرض ماينفعش يتبعت كده.
  List<String> get _linesWithoutPrice => [
        for (final i in _items)
          if (i.title.text.trim().isNotEmpty && i.priceValue <= 0)
            i.title.text.trim(),
      ];

  @override
  Widget build(BuildContext context) {
    // الجلسة لو لسه بتحمّل أو الصلاحيات مش معروفة: الفعل الكتابي مقفول،
    // والقراءة بس اللي مفتوحة. can() بترجع false في الحالتين.
    final canIssueQuote = staffSessionNow(ref)?.can('issue_quote') ?? false;
    // العمود الجانبي بيقرا بيانات العميل من نفس الطلب — مش من الشاشة.
    final rail = ref.watch(
      quoteRailProvider((orderId: _orderId, roomName: _roomName)),
    );
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= _Rail.breakpoint;
    final padding = wide ? _Rail.pageWide : _Rail.pageNarrow;
    final depositPercent = _depositPercent;
    final depositAmount = _total * depositPercent / 100;
    final balance = _total - depositAmount;
    final canSend =
        _hasQuote && canIssueQuote && _editable && _linesWithoutPrice.isEmpty;
    final sendLabel =
        _linesWithoutPrice.isEmpty ? 'ابعت العرض للعميل' : 'سعر ناقص';
    final barNote = !_editable
        ? null
        : (!canIssueQuote
            ? 'مش مسموح لك تكتب عرض سعر — كلّم المدير لو ده شغلك.'
            : (_linesWithoutPrice.isEmpty
                ? null
                : 'سعر ناقص في: ${_linesWithoutPrice.join(' · ')}'));

    final railPanel = QuoteRailPanel(
      orderId: _orderId,
      quoteId: _quoteId,
      data: rail,
      onOpenOrder: _openOrder,
      onClose: wide ? null : () => Navigator.of(context).maybePop(),
      // على التابلت العمود بيقف على حافة الصفحة زي عمود الشغل بالظبط.
      padding: wide ? const EdgeInsets.only(top: 12) : null,
    );

    return StaffScaffold(
      appBar: StaffAppBar(
        title: 'عرض سعر',
        subtitle: [
          if (_roomName.isNotEmpty) _roomName,
          if (_offerNumber.isNotEmpty) _offerNumber,
        ].join(' · '),
        // والدراور مفتوح، زرار قفله هو الظاهر — قفل الهيدر بيختفي.
        onClose: _railOpen ? null : () => Navigator.of(context).maybePop(),
      ),
      onEndDrawerChanged: (open) {
        if (open != _railOpen) setState(() => _railOpen = open);
      },
      // الموبايل: نفس العمود بيتسحب من الجناب عشان مساحة الشغل تفضل كلها.
      endDrawer: wide
          ? null
          : Drawer(
              width: size.width * 0.88 > 360 ? 360 : size.width * 0.88,
              backgroundColor: AppColors.page,
              child: SafeArea(child: railPanel),
            ),
      body: !_loaded
          ? const StaffLoadingTable(rows: 6)
          : Column(
              children: [
                Builder(
                  builder: (inner) => QuoteSheetHeader(
                    data: rail.valueOrNull,
                    roomName: _roomName,
                    padding: padding,
                    onOpenRail: wide
                        ? null
                        : () => Scaffold.of(inner).openEndDrawer(),
                  ),
                ),
                Expanded(
                  child: wide
                      ? Padding(
                          padding: EdgeInsets.fromLTRB(padding, 12, padding, 0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: size.width >= 1000
                                    ? _Rail.width
                                    : _Rail.widthNarrow,
                                child: railPanel,
                              ),
                              const SizedBox(width: _Rail.gap),
                              Expanded(
                                child: _work(
                                  horizontal: 0,
                                  canIssueQuote: canIssueQuote,
                                  depositPercent: depositPercent,
                                  depositAmount: depositAmount,
                                  balance: balance,
                                  padding: padding,
                                ),
                              ),
                            ],
                          ),
                        )
                      : _work(
                          horizontal: padding,
                          canIssueQuote: canIssueQuote,
                          depositPercent: depositPercent,
                          depositAmount: depositAmount,
                          balance: balance,
                          padding: padding,
                        ),
                ),
              ],
            ),
      bottomNavigationBar: (!_loaded || !_hasQuote)
          ? null
          : QuoteMoneyBar(
              total: _total,
              depositPercent: depositPercent,
              deposit: depositAmount,
              balance: balance,
              padding: padding,
              busy: _busy,
              canSend: canSend,
              sendLabel: sendLabel,
              note: barNote,
              onSave: _editable && canIssueQuote ? () => _save(send: false) : null,
              onSend: canSend ? () => _save(send: true) : null,
              onNewVersion: _editable ? null : _newVersion,
            ),
    );
  }

  /// عمود الشغل: البنود، الخامات، الشروط، الإجمالي، والورقة.
  ///
  /// كل حاجة الموظف بيدخلها هنا حقل. اللي العميل جاوبه في العمود الجانبي
  /// (مقاساته وملاحظته وصوره) — ودي مش بتتكتب من هنا.
  Widget _work({
    required double horizontal,
    required bool canIssueQuote,
    required int depositPercent,
    required double depositAmount,
    required double balance,
    required double padding,
  }) {
    if (!_hasQuote) {
      return SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(horizontal, 12, horizontal, _Grid.bottom),
        child: _startQuote(),
      );
    }
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(horizontal, 12, horizontal, _Grid.bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
        if (!_editable) ...[
          _lockedNote(),
          const SizedBox(height: 12),
        ],
        _section('البنود', [
          for (var i = 0; i < _items.length; i++)
            _ItemCard(
              item: _items[i],
              enabled: _editable,
              onChanged: () => setState(() {}),
              onRemove: (_editable && _items.length > 1)
                  ? () => setState(() => _items.removeAt(i).dispose())
                  : null,
            ),
          if (_editable)
            StaffButtonRow(children: [
              StaffButton(
                label: '+ بند',
                kind: StaffButtonKind.tertiary,
                onPressed: () => setState(() => _items.add(_ItemDraft())),
              ),
            ]),
        ]),
        const SizedBox(height: _Grid.gap),
        _section('الخامات المستخدمة', [
          for (var i = 0; i < _mats.length; i++)
            _MatCard(
              mat: _mats[i],
              enabled: _editable,
              onChanged: () => setState(() {}),
              onRemove: _editable
                  ? () => setState(() => _mats.removeAt(i).dispose())
                  : null,
            ),
          if (_editable)
            StaffButton(
              label: '+ خامة',
              kind: StaffButtonKind.tertiary,
              onPressed: () => setState(() => _mats.add(_MatDraft())),
            ),
        ]),
        const SizedBox(height: _Grid.gap),
        _section('الشروط والتسعير', [
          _textField(_warranty, 'الضمان', 'مثال: ٥ سنوات هيكل'),
          _textField(_exclusions, 'غير مشمول', 'مثال: أعمال الكهرباء والسباكة'),
          _validUntilField(),
          _textField(_leadDays, 'مدة التنفيذ (أيام)', 'مثال: ٤٥', number: true),
          _textField(_warrantyMonths, 'الضمان (شهور)', 'من ٦ لـ٦٠ شهر',
              number: true),
          _textField(_replacementDays, 'مدة الاستبدال (أيام)', 'مثال: ١٤',
              number: true),
          _textField(_deposit, 'نسبة المقدم ٪',
              'من ١ لـ١٠٠ — فاضية = نسبة الإعدادات',
              number: true),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StaffChip(
                label: 'تسعير مؤكد',
                selected: _confidence == 'confirmed',
                onTap: _editable
                    ? () => setState(() => _confidence = 'confirmed')
                    : () => setState(() {}),
              ),
              StaffChip(
                label: 'تقديري',
                selected: _confidence == 'estimate',
                onTap: _editable
                    ? () => setState(() => _confidence = 'estimate')
                    : () => setState(() {}),
              ),
            ],
          ),
          // اللي في الورقة ثابت مش بيتكتب هنا — بنقوله عشان يبان الفرق.
          const StaffNote(
            text: 'الشروط والأحكام (٦ بنود) وأرقام العرض والتاريخ والتوقيعات '
                'ثابتة في الورقة. الدفعات التلاتة بتتوزّع من نسبة المقدم.',
          ),
        ]),
        const SizedBox(height: _Grid.gap),
        _section('الإجمالي والدفعات', [
          StaffKeyValueCard(
            dense: true,
            rows: [
              StaffKeyValue(
                label: 'إجمالي الوحدة (مجموع البنود)',
                value: formatEgpAr(_total),
                bold: true,
              ),
              StaffKeyValue(
                label: 'المقدم المطلوب (٪${formatNumberAr(depositPercent)})',
                value: formatEgpAr(depositAmount),
              ),
              StaffKeyValue(
                label: 'الباقي بعد المقدم',
                value: formatEgpAr(balance),
                isLast: true,
              ),
            ],
          ),
        ]),
        const SizedBox(height: _Grid.gap),
        _section('الورقة', [
          if (_error != null) StaffNote(text: _error!),
          StaffButton(
            label: 'اللي العميل شايفه',
            kind: StaffButtonKind.secondary,
            onPressed: _versionId == null
                ? null
                : () => Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => EmployeeQuoteDocumentScreen(
                        orderId: _orderId,
                        versionId: _versionId!,
                      ),
                    )),
          ),
          const StaffPermissionsBanner(),
          if (_editable)
            const StaffNote(
              text: 'بعد الإرسال العرض بيتقفل: تعديله = عرض جديد برقم جديد، '
                  'والقديم يفضل في السجل.',
            ),
        ]),
        ],
      ),
    );
  }

  /// المبدّل: نفس شاشة التسعير على طلب تاني لنفس العميل.
  ///
  /// الطلب مش بيفتح في شاشة تانية فوق الحالية — بنستبدلها، عشان «رجوع»
  /// ترجّع لشاشة الطلب مش لسلسلة طلبات.
  /// الطلب المختار مفيهوش عرض سعر لسه: بنبدأ واحد من نفس الشاشة،
  /// من غير أي تنقّل — الوحدات اللي العميل طلبها جاهزة للاختيار.
  Widget _startQuote() {
    final t = StaffText.of(context);
    final data = ref.watch(quoteBuilderProvider(_orderId)).valueOrNull;
    final rooms = data?.rooms ?? const <QuoteRoomOption>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StaffSectionHeader(
          title: 'مفيش عرض سعر للطلب ده',
          qualifier: data?.orderNumber ?? '',
        ),
        const SizedBox(height: 8),
        StaffCard(
          dense: true,
          padding: const EdgeInsets.all(_Grid.pad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'العرض بيتعمل لوحدة واحدة. اختار الوحدة اللي هتتسعّر:',
                style: _Type.value(t),
              ),
              const SizedBox(height: 12),
              for (final r in rooms) ...[
                StaffButton(
                  label: r.name,
                  kind: StaffButtonKind.secondary,
                  onPressed: () => _createQuote(room: r),
                ),
                const SizedBox(height: 8),
              ],
              StaffButton(
                label: '+ وحدة جديدة',
                kind: StaffButtonKind.tertiary,
                onPressed: () => _createQuote(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// بيعمل عرض جديد للطلب المختار ويفتحه في نفس الشاشة.
  Future<void> _createQuote({QuoteRoomOption? room}) async {
    var name = room?.name ?? '';
    if (room == null) {
      final typed = await _askText(
        context,
        title: 'اسم الوحدة',
        hint: 'مثال: المطبخ',
      );
      if (typed == null || typed.trim().isEmpty) return;
      name = typed.trim();
    }
    setState(() => _busy = true);
    try {
      final id = await staffCreateQuote(
        requestId: _orderId,
        roomName: name,
        requestRoomId: room?.requestRoomId,
      );
      ref.invalidate(quoteBuilderProvider(_orderId));
      if (!mounted) return;
      setState(() {
        _quoteId = id;
        _hasQuote = true;
        _loaded = false;
        _resetDraft();
      });
      await _load();
    } catch (e) {
      if (mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openOrder(QuoteOrderRef order) async {
    if (order.id == _orderId) return;
    QuoteBuilderData target;
    try {
      target = await ref.read(quoteBuilderProvider(order.id).future);
    } catch (e) {
      // فشل القراءة مش معناه إن الطلب مفيهوش عرض — بنقول للموظف ونقف.
      if (mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
      return;
    }
    if (!mounted) return;
    final quoteId = quoteToOpen(target.quotes);
    setState(() {
      _orderId = order.id;
      _quoteId = quoteId ?? '';
      _hasQuote = quoteId != null;
      _resetDraft();
      _loaded = quoteId == null;
    });
    if (quoteId != null) await _load();
  }

  /// بيفرّغ المحرر قبل تحميل طلب تاني: مفيش بند ولا رقم من الطلب القديم
  /// بيفضل على الشاشة.
  void _resetDraft() {
    for (final i in _items) {
      i.dispose();
    }
    _items.clear();
    for (final m in _mats) {
      m.dispose();
    }
    _mats.clear();
    _roomName = '';
    _versionId = null;
    _status = 'draft';
    _offerNumber = '';
    _error = null;
    _confidence = null;
    _warranty.clear();
    _exclusions.clear();
    _deposit.clear();
    _validUntil.clear();
    _leadDays.clear();
    _warrantyMonths.clear();
    _replacementDays.clear();
  }

  /// قسم واحد: عنوان + عناصره، بمسافة ٨ بين العناصر.
  /// المسافة ١٦ بين الأقسام جاية من StaffBody نفسه، فمفيش تكرار.
  Widget _section(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StaffSectionHeader(title: title),
        const SizedBox(height: 8),
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: _Grid.gap),
          children[i],
        ],
      ],
    );
  }

  Widget _lockedNote() => const Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: StaffNote(
          text: 'العرض ده خرج خلاص ومش بيتعدل. تعديله بيعمل عرض جديد برقم جديد.',
        ),
      );

  Widget _textField(
    TextEditingController c,
    String label,
    String hint, {
    bool number = false,
  }) {
    return _labelled(
      context,
      label,
      TextField(
        controller: c,
        enabled: _editable,
        keyboardType: number ? TextInputType.number : TextInputType.text,
        inputFormatters:
            number ? const [ArabicNumberFormatter(decimals: 0)] : null,
        onChanged: (_) => setState(() {}),
        style: _Type.value(StaffText.of(context)),
        decoration: _fieldDeco(hint),
      ),
    );
  }

  /// «صالح حتى» — التاريخ اللي العرض بيقف عنده، بيتحفظ على نسخة العرض.
  /// الخانة بتعرض التاريخ بالعربي بس؛ القيمة اللي بتتحفظ فضلت ISO.
  Widget _validUntilField() {
    final v = _validUntil.text.trim();
    return StaffCard(
      dense: true,
      padding: const EdgeInsets.all(_Grid.pad),
      child: InkWell(
        onTap: _editable ? _pickValidUntil : null,
        child: Row(
          children: [
            Expanded(
              child: Text(
                'صالح حتى',
                style: _Type.label(StaffText.of(context)),
              ),
            ),
            Text(
              v.isEmpty ? 'اختار تاريخ' : formatDateArOr(v),
              style: _Type.total(StaffText.of(context)),
            ),
            if (_editable) ...[
              const SizedBox(width: 6),
              const Icon(Icons.edit_calendar_outlined, size: 16),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _pickValidUntil() async {
    final now = DateTime.now();
    final current = DateTime.tryParse(_validUntil.text.trim());
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? now.add(const Duration(days: 15)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _validUntil.text = isoDateOnly(picked));
    }
  }

  List<Map<String, dynamic>> _itemsPayload() => [
        for (final i in _items)
          if (i.title.text.trim().isNotEmpty)
            <String, dynamic>{
              'kind': 'unit',
              'title': i.title.text.trim(),
              'pricing_method': i.method.text.trim(),
              'basis_line': i.basis.text.trim(),
              'qty': i.qtyValue,
              'unit': i.unit.text.trim(),
              'unit_price': i.priceValue,
              'storeys': i.storeysValue,
            },
      ];

  /// تحقق البيانات قبل أي حفظ: كل رقم بيتقال هو إيه، وكل شرط بيتقال بسببه.
  /// نفس الحدود اللي في القاعدة، عشان الموظف مايتفاجئش برفض من السيرفر.
  List<String> _validationErrors() {
    final errors = <String>[];

    // الضمان: ٦ لـ٦٠ شهر.
    final w = parseIntAr(_warrantyMonths.text);
    if (_warrantyMonths.text.trim().isNotEmpty &&
        (w == null || w < 6 || w > 60)) {
      errors.add('الضمان لازم يكون من ٦ لـ٦٠ شهر.');
    }
    // مدد الأيام: ١ لـ٣٦٥.
    for (final c in [_leadDays, _replacementDays]) {
      final v = parseIntAr(c.text);
      if (c.text.trim().isNotEmpty && (v == null || v < 1 || v > 365)) {
        errors.add('المدة لازم تكون عدد أيام من ١ لـ٣٦٥.');
        break;
      }
    }
    // نسبة المقدم: ١ لـ١٠٠.
    final d = parseIntAr(_deposit.text);
    if (_deposit.text.trim().isNotEmpty && (d == null || d < 1 || d > 100)) {
      errors.add('نسبة المقدم لازم تكون من ١ لـ١٠٠.');
    }
    // الصلاحية: تاريخ صالح، ومش في الماضي.
    final until = _validUntil.text.trim();
    if (until.isNotEmpty) {
      final date = DateTime.tryParse(until);
      if (date == null) {
        errors.add('تاريخ الصلاحية مش مفهوم.');
      } else {
        final today = DateTime(appNow().year, appNow().month, appNow().day);
        if (date.isBefore(today)) {
          errors.add('تاريخ الصلاحية عدّى — اختار تاريخ من النهاردة ورايح.');
        }
      }
    }
    // البنود: كل بند ليه اسم، وكمية أكبر من صفر، وسعر مش سالب.
    for (var i = 0; i < _items.length; i++) {
      final it = _items[i];
      final hasAnything = it.title.text.trim().isNotEmpty ||
          it.price.text.trim().isNotEmpty ||
          it.basis.text.trim().isNotEmpty;
      if (!hasAnything) continue;
      final n = i + 1;
      if (it.title.text.trim().isEmpty) {
        errors.add('البند رقم $n من غير اسم.');
      }
      if (it.qtyValue <= 0) {
        errors.add('كمية البند رقم $n لازم تكون أكبر من صفر.');
      }
      if (it.priceValue < 0) {
        errors.add('سعر البند رقم $n مش ممكن يكون بالسالب.');
      }
    }
    // الخامات: الخامة اللي ليها كود أو نوع لازم يبقى ليها اسم.
    for (var i = 0; i < _mats.length; i++) {
      final m = _mats[i];
      final hasAnything = m.code.text.trim().isNotEmpty ||
          m.kind.text.trim().isNotEmpty ||
          m.name.text.trim().isNotEmpty;
      if (hasAnything && m.name.text.trim().isEmpty) {
        errors.add('الخامة رقم ${i + 1} من غير اسم.');
      }
    }
    return errors;
  }

  Future<void> _save({required bool send}) async {
    final errors = _validationErrors();
    if (errors.isNotEmpty) {
      setState(() => _error = errors.first);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final versionId = await staffSaveQuote(
        requestId: _orderId,
        quoteId: _quoteId,
        roomName: _roomName.isEmpty ? null : _roomName,
        items: _itemsPayload(),
        materials: [
          for (final m in _mats)
            if (m.name.text.trim().isNotEmpty)
              {
                'name': m.name.text.trim(),
                'code': m.code.text.trim(),
                'kind': m.kind.text.trim(),
              },
        ],
        executionPeriod: _executionPeriodText(parseIntAr(_leadDays.text)),
        warrantyTerms: _warranty.text.trim(),
        paymentTerms: _paymentTermsText(parseIntAr(_deposit.text)),
        exclusions: _exclusions.text.trim(),
        pricingConfidence: _confidence,
        depositPercent: parseIntAr(_deposit.text),
        validUntil:
            _validUntil.text.trim().isEmpty ? null : _validUntil.text.trim(),
        leadDays: parseIntAr(_leadDays.text),
        warrantyMonths: parseIntAr(_warrantyMonths.text),
        replacementDays: parseIntAr(_replacementDays.text),
      );

      if (send) {
        await staffSendQuote(versionId);
      }

      ref.invalidate(quoteDraftProvider(_quoteId));
      ref.invalidate(quoteBuilderProvider(_orderId));
      if (!mounted) return;
      staffToast(
        context,
        send ? 'العرض اتبعت للعميل' : 'اتحفظ',
        kind: StaffToastKind.ok,
      );
      if (send) Navigator.of(context).pop();
      await _load();
    } catch (e) {
      if (mounted) {
        setState(() => _error = staffErrorMessage(e));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _newVersion() async {
    setState(() => _busy = true);
    try {
      await staffNewQuoteVersion(_quoteId);
      ref.invalidate(quoteDraftProvider(_quoteId));
      ref.invalidate(quoteBuilderProvider(_orderId));
      await _load();
    } catch (e) {
      if (mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

/// نص مدة التنفيذ اللي بيتحفظ مع العرض — بيتولّد من الرقم المكتوب في حقل
/// «مدة التنفيذ (أيام)»، عشان الموظف يكتب الرقم مرة واحدة.
String _executionPeriodText(int? leadDays) {
  if (leadDays == null || leadDays <= 0) return '';
  return '${formatNumberAr(leadDays)} يوم من تاريخ التعاقد';
}

/// نص الدفعات اللي بيتحفظ مع العرض: بيتحسب من نسبة المقدم زي القاعدة
/// بالظبط — الموظف مش بيكتبه بإيده.
String _paymentTermsText(int? depositPercent) {
  final split = paymentSplitFor(depositPercent);
  return '٪${formatNumberAr(split.first)}/٪${formatNumberAr(split.making)}'
      '/٪${formatNumberAr(split.delivery)}';
}

