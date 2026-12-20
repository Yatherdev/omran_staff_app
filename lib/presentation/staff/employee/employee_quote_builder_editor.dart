part of 'employee_quote_builder_screens.dart';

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
  String _roomName = '';
  String? _versionId;
  String _status = 'draft';
  String _offerNumber = '';
  bool _loaded = false;
  bool _busy = false;
  String? _error;

  bool get _editable => _versionId == null || _status == 'draft';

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
    return StaffScaffold(
      appBar: StaffAppBar(
        title: 'عرض سعر',
        subtitle: [
          if (_roomName.isNotEmpty) _roomName,
          if (_offerNumber.isNotEmpty) _offerNumber,
        ].join(' · '),
        onClose: () => Navigator.of(context).maybePop(),
      ),
      body: StaffBody(
        onRefresh: () async => ref.invalidate(quoteDraftProvider(widget.quoteId)),
        children: [
          if (!_loaded)
            const StaffLoadingTable(rows: 6)
          else ...[
            if (!_editable) _lockedNote(),
            const StaffSectionHeader(title: 'البنود'),
            const SizedBox(height: 8),
            for (var i = 0; i < _items.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ItemCard(
                  item: _items[i],
                  enabled: _editable,
                  onChanged: () => setState(() {}),
                  onRemove: (_editable && _items.length > 1)
                      ? () => setState(() => _items.removeAt(i).dispose())
                      : null,
                ),
              ),
            if (_editable)
              StaffButtonRow(children: [
                StaffButton(
                  label: '+ بند',
                  kind: StaffButtonKind.tertiary,
                  onPressed: () => setState(() => _items.add(_ItemDraft())),
                ),
              ]),
            const SizedBox(height: 16),
            StaffKeyValueCard(
              rows: [
                StaffKeyValue(
                  label: 'إجمالي الوحدة',
                  value: formatEgpAr(_total),
                  bold: true,
                  isLast: true,
                ),
              ],
            ),
            const SizedBox(height: 16),
            const StaffSectionHeader(title: 'الخامات المستخدمة'),
            const SizedBox(height: 8),
            for (var i = 0; i < _mats.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _MatCard(
                  mat: _mats[i],
                  enabled: _editable,
                  onChanged: () => setState(() {}),
                  onRemove: _editable
                      ? () => setState(() => _mats.removeAt(i).dispose())
                      : null,
                ),
              ),
            if (_editable)
              StaffButton(
                label: '+ خامة',
                kind: StaffButtonKind.tertiary,
                onPressed: () => setState(() => _mats.add(_MatDraft())),
              ),
            const SizedBox(height: 16),
            const StaffSectionHeader(title: 'الشروط'),
            const SizedBox(height: 8),
            _textField(_leadDays, 'مدة التسليم (أيام)', 'مثال: ٤٥',
                number: true),
            const SizedBox(height: 8),
            _textField(_warrantyMonths, 'الضمان (شهور)', 'من ٦ لـ٦٠ شهر',
                number: true),
            const SizedBox(height: 8),
            _textField(_replacementDays, 'مدة الاستبدال (أيام)', 'مثال: ١٤',
                number: true),
            const SizedBox(height: 8),
            _textField(_execution, 'مدة التنفيذ (نص للعميل)',
                'مثال: ٤٥ يوم من تاريخ التعاقد'),
            const SizedBox(height: 8),
            _textField(_warranty, 'الضمان (نص للعميل)', 'مثال: ٥ سنوات هيكل'),
            const SizedBox(height: 8),
            _textField(_payments, 'الدفعات', 'مثال: ٪٤٠ / ٪٦٠'),
            const SizedBox(height: 8),
            _textField(_exclusions, 'غير مشمول', 'مثال: أعمال الكهرباء والسباكة'),
            const SizedBox(height: 8),
            _textField(_deposit, 'نسبة المقدم ٪', 'اتركها فاضية لنسبة الإعدادات',
                number: true),
            const SizedBox(height: 8),
            _validUntilField(),
            const SizedBox(height: 16),
            const StaffSectionHeader(title: 'نوع التسعير'),
            const SizedBox(height: 8),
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
            if (_error != null) ...[
              const SizedBox(height: 12),
              StaffNote(text: _error!),
            ],
            if (_linesWithoutPrice.isNotEmpty) ...[
              const SizedBox(height: 12),
              StaffNote(
                kind: StaffNoteKind.amber,
                text: 'سعر ناقص في: ${_linesWithoutPrice.join(' · ')} — '
                    'المسودة بتتحفظ، لكن العرض مايتبعتش للعميل غير لما كل بند يبقى له سعر.',
              ),
            ],
            const SizedBox(height: 24),
            const StaffPermissionsBanner(),
            if (_editable && !canIssueQuote) ...[
              const StaffNote(
                text: 'مش مسموح لك تكتب عرض سعر — كلّم المدير لو ده شغلك.',
              ),
            ],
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
            const SizedBox(height: 8),
          ],
        ],
      ),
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
    return TextField(
      controller: c,
      enabled: _editable,
      keyboardType: number ? TextInputType.number : TextInputType.text,
      onChanged: (_) => setState(() {}),
      style: StaffText.of(context).cardBody,
      decoration: InputDecoration(hintText: hint, labelText: label),
    );
  }

  /// «صالح حتى» — التاريخ اللي العرض بيقف عنده، بيتحفظ على نسخة العرض.
  Widget _validUntilField() {
    final v = _validUntil.text.trim();
    return TextField(
      controller: _validUntil,
      readOnly: true,
      enabled: _editable,
      onTap: _editable ? _pickValidUntil : null,
      style: StaffText.of(context).cardBody,
      decoration: InputDecoration(
        labelText: 'صالح حتى',
        hintText: 'اختار تاريخ',
        suffixText: v.isEmpty ? null : formatDateArOr(v),
      ),
    );
  }

  Future<void> _pickValidUntil() async {
    final now = DateTime.now();
    final current = DateTime.tryParse(_validUntil.text.trim());
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? now.add(const Duration(days: 14)),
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

  /// الضمان في القاعدة من ٦ لـ٦٠ شهر — بنقولها هنا بدل ما السيرفر يرفض.
  String? _numbersError() {
    final w = int.tryParse(_warrantyMonths.text.trim());
    if (_warrantyMonths.text.trim().isNotEmpty &&
        (w == null || w < 6 || w > 60)) {
      return 'الضمان لازم يكون من ٦ لـ٦٠ شهر.';
    }
    for (final c in [_leadDays, _replacementDays]) {
      final v = int.tryParse(c.text.trim());
      if (c.text.trim().isNotEmpty && (v == null || v < 1 || v > 365)) {
        return 'المدة لازم تكون عدد أيام من ١ لـ٣٦٥.';
      }
    }
    return null;
  }

  Future<void> _save({required bool send}) async {
    final numbersError = _numbersError();
    if (numbersError != null) {
      setState(() => _error = numbersError);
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