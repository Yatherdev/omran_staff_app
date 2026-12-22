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
  final List<_MatDraft> _mats = [];
  final _execution = TextEditingController();
  final _warranty = TextEditingController();
  final _payments = TextEditingController();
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
    final typed = int.tryParse(_deposit.text.trim());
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
    _execution.dispose();
    _warranty.dispose();
    _payments.dispose();
    _exclusions.dispose();
    _deposit.dispose();
    _leadDays.dispose();
    _warrantyMonths.dispose();
    _replacementDays.dispose();
    _validUntil.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final d = await ref.read(quoteDraftProvider(widget.quoteId).future);
      if (!mounted) return;
      setState(() {
        _roomName = d.roomName;
        _versionId = d.versionId;
        _status = d.status;
        _offerNumber = d.offerNumber;
        _confidence = d.pricingConfidence;
        _execution.text = d.executionPeriod;
        _warranty.text = d.warrantyTerms;
        _payments.text = d.paymentTerms;
        _exclusions.text = d.exclusions;
        _deposit.text = d.depositPercent == null ? '' : '${d.depositPercent}';
        _defaultDeposit = d.depositPercent ?? 40;
        _validUntil.text = d.validUntil;
        _leadDays.text = d.leadDays == null ? '' : '${d.leadDays}';
        _warrantyMonths.text =
            d.warrantyMonths == null ? '' : '${d.warrantyMonths}';
        _replacementDays.text =
            d.replacementDays == null ? '' : '${d.replacementDays}';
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
    // والقراءة بس اللي مفتوحة. can() بترجّع false في الحالتين.
    final canIssueQuote = staffSessionNow(ref)?.can('issue_quote') ?? false;
    // بيانات العميل والطلب بتتقرا من الطلب نفسه — المحرر بيعرضها زي ما هي
    // في الورقة، والموظف مش بيكتبها من جديد.
    final units = ref.watch(employeeOrderUnitsProvider(widget.orderId)).valueOrNull;
    final depositPercent = _depositPercent;
    final depositAmount = _total * depositPercent / 100;
    final balance = _total - depositAmount;
    return StaffScaffold(
      appBar: StaffAppBar(
        title: 'عرض سعر',
        subtitle: [
          if (_roomName.isNotEmpty) _roomName,
          if (_offerNumber.isNotEmpty) _offerNumber,
        ].join(' · '),
        onClose: () => Navigator.of(context).maybePop(),
      ),
      // على التابلت المحتوى بيتوسّط بعرض مقروء بدل ما يتفرش على الشاشة كلها.
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: StaffBody(
        onRefresh: () async => ref.invalidate(quoteDraftProvider(widget.quoteId)),
        children: [
          if (!_loaded)
            const StaffLoadingTable(rows: 6)
          else ...[
            if (!_editable) _lockedNote(),
            // ١) رأس الورقة: رقم العرض والتاريخ والصلاحية.
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                StaffKeyValueCard(
                  rows: [
                    StaffKeyValue(
                      label: 'رقم العرض',
                      value: _offerNumber.isEmpty
                          ? 'هيتحدد وقت الإرسال'
                          : _offerNumber,
                    ),
                    StaffKeyValue(
                      label: 'التاريخ (بيتسجل وقت الإرسال)',
                      value: formatDateArOr(isoDateOnly(appNow())),
                      isLast: true,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _validUntilField(),
              ],
            ),

            // ٢) بيانات العميل — من الطلب، مش بتتكتب هنا.
            _section('بيانات العميل', [
              StaffKeyValueCard(
                rows: [
                  StaffKeyValue(
                    label: 'الاسم',
                    value: units == null || units.customerName.isEmpty
                        ? '—'
                        : units.customerName,
                  ),
                  StaffKeyValue(
                    label: 'الموبايل',
                    value: units == null || units.phone.isEmpty
                        ? '—'
                        : units.phone,
                  ),
                  StaffKeyValue(
                    label: 'العنوان',
                    value: units == null || units.area.isEmpty ? '—' : units.area,
                  ),
                  StaffKeyValue(
                    label: 'رقم الطلب',
                    value: units == null || units.orderNumber.isEmpty
                        ? '—'
                        : units.orderNumber,
                    isLast: true,
                  ),
                ],
              ),
            ]),

            // ٣) بيانات العرض.
            _section('بيانات العرض', [
              StaffKeyValueCard(
                rows: [
                  StaffKeyValue(
                    label: 'الوحدة',
                    value: _roomName.isEmpty ? '—' : _roomName,
                    isLast: true,
                  ),
                ],
              ),
              _textField(_execution, 'مدة التنفيذ', 'مثال: ٤٥ يوم من تاريخ التعاقد'),
              _textField(_warranty, 'الضمان', 'مثال: ٥ سنوات هيكل'),
              _textField(_payments, 'الدفعات', 'مثال: ٪٤٠/٪٣٠/٪٣٠'),
            ]),

            // ٤) البنود.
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

            // ٥) الخامات المستخدمة.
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

            // ٦) الإجمالي والدفعات — كل رقم بيقول هو إيه.
            _section('الإجمالي والدفعات', [
              StaffKeyValueCard(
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
              _textField(_deposit, 'نسبة المقدم ٪', 'من ١ لـ١٠٠ — فاضية = نسبة الإعدادات',
                  number: true),
            ]),

            // ٧) الشروط.
            _section('الشروط', [
              _textField(_leadDays, 'مدة التسليم (أيام)', 'مثال: ٤٥', number: true),
              _textField(_warrantyMonths, 'الضمان (شهور)', 'من ٦ لـ٦٠ شهر',
                  number: true),
              _textField(_replacementDays, 'مدة الاستبدال (أيام)', 'مثال: ١٤',
                  number: true),
              _textField(_exclusions, 'غير مشمول', 'مثال: أعمال الكهرباء والسباكة'),
            ]),

            // ٨) نوع التسعير.
            _section('نوع التسعير', [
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
              if (_error != null) StaffNote(text: _error!),
              if (_linesWithoutPrice.isNotEmpty)
                StaffNote(
                  kind: StaffNoteKind.amber,
                  text: 'سعر ناقص في: ${_linesWithoutPrice.join(' · ')} — '
                      'المسودة بتتحفظ، لكن العرض مايتبعتش للعميل غير لما كل بند يبقى له سعر.',
                ),
            ]),

            const StaffPermissionsBanner(),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_editable && !canIssueQuote)
                  const StaffNote(
                    text: 'مش مسموح لك تكتب عرض سعر — كلّم المدير لو ده شغلك.',
                  ),
                if (_editable && canIssueQuote) ...[
                  StaffButton(
                    label: _busy ? 'بيتحفظ...' : 'حفظ المسودة',
                    kind: StaffButtonKind.secondary,
                    onPressed: _busy ? null : () => _save(send: false),
                  ),
                  const SizedBox(height: 8),
                  StaffButton(
                    label: _linesWithoutPrice.isEmpty ? 'ابعت العرض للعميل' : 'سعر ناقص',
                    onPressed: _busy || _linesWithoutPrice.isNotEmpty
                        ? null
                        : () => _save(send: true),
                  ),
                  const SizedBox(height: 8),
                  StaffButton(
                    label: 'اللي العميل شايفه',
                    kind: StaffButtonKind.secondary,
                    onPressed: _versionId == null
                        ? null
                        : () => Navigator.of(context).push(MaterialPageRoute<void>(
                              builder: (_) => EmployeeQuoteDocumentScreen(
                                orderId: widget.orderId,
                                versionId: _versionId!,
                              ),
                            )),
                  ),
                  const SizedBox(height: 8),
                  const StaffNote(
                    text: 'بعد الإرسال العرض بيتقفل: تعديله = عرض جديد برقم جديد، والقديم يفضل في السجل.',
                  ),
                ] else
                  StaffButton(
                    label: 'تعديل = عرض جديد',
                    onPressed: _busy ? null : _newVersion,
                  ),
              ],
            ),
          ],
        ],
          ),
        ),
      ),
    );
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
          if (i > 0) const SizedBox(height: 8),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            label,
            style: StaffText.of(context).s(12, FontWeight.w600, AppColors.muted),
          ),
        ),
        TextField(
          controller: c,
          enabled: _editable,
          keyboardType: number ? TextInputType.number : TextInputType.text,
          onChanged: (_) => setState(() {}),
          style: StaffText.of(context).cardValue,
          decoration: InputDecoration(hintText: hint),
        ),
      ],
    );
  }

  /// «صالح حتى» — التاريخ اللي العرض بيقف عنده، بيتحفظ على نسخة العرض.
  /// الخانة بتعرض التاريخ بالعربي بس؛ القيمة اللي بتتحفظ فضلت ISO.
  Widget _validUntilField() {
    final v = _validUntil.text.trim();
    return StaffCard(
      child: InkWell(
        onTap: _editable ? _pickValidUntil : null,
        child: Row(
          children: [
            Expanded(
              child: Text(
                'صالح حتى',
                style: StaffText.of(context).s(12.5, FontWeight.w400, AppColors.muted),
              ),
            ),
            Text(
              v.isEmpty ? 'اختار تاريخ' : formatDateArOr(v),
              style: StaffText.of(context).s(13, FontWeight.w700, AppColors.heading),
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
    final w = int.tryParse(_warrantyMonths.text.trim());
    if (_warrantyMonths.text.trim().isNotEmpty &&
        (w == null || w < 6 || w > 60)) {
      errors.add('الضمان لازم يكون من ٦ لـ٦٠ شهر.');
    }
    // مدد الأيام: ١ لـ٣٦٥.
    for (final c in [_leadDays, _replacementDays]) {
      final v = int.tryParse(c.text.trim());
      if (c.text.trim().isNotEmpty && (v == null || v < 1 || v > 365)) {
        errors.add('المدة لازم تكون عدد أيام من ١ لـ٣٦٥.');
        break;
      }
    }
    // نسبة المقدم: ١ لـ١٠٠.
    final d = int.tryParse(_deposit.text.trim());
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
        requestId: widget.orderId,
        quoteId: widget.quoteId,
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
        executionPeriod: _execution.text.trim(),
        warrantyTerms: _warranty.text.trim(),
        paymentTerms: _payments.text.trim(),
        exclusions: _exclusions.text.trim(),
        pricingConfidence: _confidence,
        depositPercent: int.tryParse(_deposit.text.trim()),
        validUntil:
            _validUntil.text.trim().isEmpty ? null : _validUntil.text.trim(),
        leadDays: int.tryParse(_leadDays.text.trim()),
        warrantyMonths: int.tryParse(_warrantyMonths.text.trim()),
        replacementDays: int.tryParse(_replacementDays.text.trim()),
      );

      if (send) {
        await staffSendQuote(versionId);
      }

      ref.invalidate(quoteDraftProvider(widget.quoteId));
      ref.invalidate(quoteBuilderProvider(widget.orderId));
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
      await staffNewQuoteVersion(widget.quoteId);
      ref.invalidate(quoteDraftProvider(widget.quoteId));
      ref.invalidate(quoteBuilderProvider(widget.orderId));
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