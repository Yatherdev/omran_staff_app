part of 'd1_quote_editor.dart';

// --- one بند -------------------------------------------------------------

class _ItemCard extends StatelessWidget {
  const _ItemCard({
    required this.item,
    required this.enabled,
    required this.onChanged,
    this.onRemove,
  });

  final _ItemDraft item;
  final bool enabled;
  final VoidCallback onChanged;
  final VoidCallback? onRemove;

  /// الوحدات المسموحة لكل طريقة تسعير — الاختيار محكوم، مفيش كتابة حرة،
  /// فالورقة بتطلع بنفس المفردات في كل بند.
  static const Map<String, List<String>> _units = {
    'بالمتر الطولي': ['م', 'متر طولي'],
    'بالمتر المسطح': ['م²', 'متر مسطح'],
    'بالوحدة': ['عدد', 'قطعة'],
    'بالمقاس': ['مقاس'],
    'مبلغ مباشر': ['مبلغ'],
  };

  /// أقل عرض يعرض حقول البند في سطر واحد. أقل من كده بيتقسّموا سطرين.
  static const double _oneRow = 560;

  /// أقل عرض يعرض اسم البند وإجماليه في سطر واحد من غير ما الاسم يتقص.
  static const double _titleRow = 420;

  @override
  Widget build(BuildContext context) {
    final method = item.method.text.trim();
    final withStoreys = method == 'بالمتر الطولي';
    final qty = _labelled(
      context,
      'الكمية',
      _numField(context, item.qty, onChanged),
    );
    final unit = _labelled(context, 'الوحدة', _unitField(context, method));
    final price = _labelled(
      context,
      'سعر الوحدة',
      _numField(context, item.price, onChanged),
    );
    final storeys = _labelled(
      context,
      'عدد الأدوار',
      _numField(context, item.storeys, onChanged, decimals: 0),
    );
    final methodField = _labelled(
      context,
      'طريقة التسعير',
      _methodField(context),
    );

    return StaffCard(
      dense: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _head(context),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, box) {
              if (box.maxWidth >= _oneRow) {
                // سطر واحد: الطريقة والكمية والوحدة والسعر والأدوار.
                Widget cell(Widget child, int flex) =>
                    Expanded(flex: flex, child: child);
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    cell(methodField, 4),
                    const SizedBox(width: 8),
                    cell(qty, 2),
                    const SizedBox(width: 8),
                    cell(unit, 2),
                    const SizedBox(width: 8),
                    cell(price, 3),
                    if (withStoreys) ...[
                      const SizedBox(width: 8),
                      cell(storeys, 3),
                    ],
                  ],
                );
              }
              // ضيق: الطريقة والكمية فوق، والباقي تحت.
              return Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 4, child: methodField),
                      const SizedBox(width: 8),
                      Expanded(flex: 3, child: qty),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: unit),
                      const SizedBox(width: 8),
                      Expanded(flex: 4, child: price),
                      if (withStoreys) ...[
                        const SizedBox(width: 8),
                        Expanded(flex: 3, child: storeys),
                      ],
                    ],
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          _labelled(
            context,
            'البيان',
            TextField(
              controller: item.basis,
              enabled: enabled,
              maxLines: 1,
              onChanged: (_) {
                item.basisEdited = true;
                onChanged();
              },
              style: _Type.value(StaffText.of(context)),
              decoration: _fieldDeco('البيان اللي العميل هيقراه'),
            ),
          ),
        ],
      ),
    );
  }

  /// سطر العنوان: اسم البند، وإجماليه على شماله، والحذف معاهم في نفس السطر.
  /// لو العمود ضاق والإجمالي بياكل من الاسم، الإجمالي بينزل سطر تحته.
  Widget _head(BuildContext context) {
    final t = StaffText.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= _titleRow;
        final title = TextField(
          controller: item.title,
          enabled: enabled,
          maxLines: 1,
          onChanged: (_) => onChanged(),
          textAlign: TextAlign.start,
          style: _Type.title(t),
          decoration: InputDecoration(
            hintText: 'اسم البند',
            hintStyle: _Type.title(t),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            disabledBorder: InputBorder.none,
            filled: false,
            isDense: true,
            contentPadding: EdgeInsets.zero,
          ),
        );
        final total = Text(formatEgpAr(item.lineTotal), style: _Type.total(t));
        final close = onRemove == null
            ? null
            : InkWell(
                onTap: onRemove,
                borderRadius: BorderRadius.circular(8),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.close, size: 16, color: AppColors.muted),
                ),
              );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: title),
                if (wide) ...[
                  const SizedBox(width: 12),
                  total,
                ],
                if (close != null) ...[
                  const SizedBox(width: 8),
                  close,
                ],
              ],
            ),
            if (!wide) ...[
              const SizedBox(height: 2),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: total,
              ),
            ],
          ],
        );
      },
    );
  }

  /// طريقة التسعير: قايمة منسدلة بارتفاع الحقل زي باقي الحقول.
  Widget _methodField(BuildContext context) {
    final t = StaffText.of(context);
    final method = item.method.text.trim();
    return DropdownButtonFormField<String>(
      value: _kMethods.contains(method) ? method : null,
      isExpanded: true,
      style: _Type.value(t).copyWith(color: AppColors.heading),
      decoration: _fieldDeco('اختار الطريقة'),
      items: [
        for (final m in _kMethods)
          DropdownMenuItem<String>(value: m, child: Text(m)),
      ],
      onChanged: !enabled
          ? null
          : (m) {
              if (m == null) return;
              item.method.text = m;
              final allowed = _units[m];
              if (allowed != null && allowed.isNotEmpty) {
                item.unit.text = allowed.first;
              }
              if (!item.basisEdited) {
                item.basis.text = item.composeBasis();
              }
              onChanged();
            },
    );
  }

  /// الوحدة اختيار من قايمة طريقة التسعير. القيمة القديمة المحفوظة بتفضل
  /// موجودة في القايمة عشان ما تتغيّرش في عرض اتعمل قبل كده.
  Widget _unitField(BuildContext context, String method) {
    final t = StaffText.of(context);
    final allowed = _units[method] ?? const <String>[];
    final current = item.unit.text.trim();
    final options = <String>[
      ...allowed,
      if (current.isNotEmpty && !allowed.contains(current)) current,
    ];
    return DropdownButtonFormField<String>(
      value: options.contains(current) ? current : null,
      isExpanded: true,
      style: _Type.value(t).copyWith(color: AppColors.heading),
      decoration: _fieldDeco('الوحدة'),
      items: [
        for (final u in options)
          DropdownMenuItem<String>(value: u, child: Text(u)),
      ],
      onChanged: (!enabled || options.isEmpty)
          ? null
          : (u) {
              if (u == null) return;
              item.unit.text = u;
              onChanged();
            },
    );
  }

  Widget _numField(
    BuildContext context,
    TextEditingController c,
    VoidCallback onChanged, {
    int decimals = 2,
  }) {
    return TextField(
      controller: c,
      enabled: enabled,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [ArabicNumberFormatter(decimals: decimals)],
      onChanged: (_) {
        if (!item.basisEdited) item.basis.text = item.composeBasis();
        onChanged();
      },
      style: _Type.value(StaffText.of(context)),
      decoration: _fieldDeco(''),
    );
  }
}

/// حشو الحقل الواحد: التسمية والقيمة بيبدأوا من نفس الحافة الرأسية.
InputDecoration _fieldDeco(String hint) => InputDecoration(
      hintText: hint,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: _Grid.fieldPad,
        vertical: 10,
      ),
    );

/// تسمية فوق الحقل، على نفس حافة النص اللي جوه الحقل، وارتفاع الحقل ثابت.
Widget _labelled(BuildContext context, String label, Widget field) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsetsDirectional.only(
          bottom: 4,
          start: _Grid.fieldPad,
          end: _Grid.fieldPad,
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _Type.label(StaffText.of(context)),
        ),
      ),
      SizedBox(height: _Grid.fieldH, child: field),
    ],
  );
}

// --- one material --------------------------------------------------------

class _MatCard extends StatelessWidget {
  const _MatCard({
    required this.mat,
    required this.enabled,
    required this.onChanged,
    this.onRemove,
  });

  final _MatDraft mat;
  final bool enabled;
  final VoidCallback onChanged;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    // زر الحذف بره البلوك كله، فالحقول بتبدأ من نفس الخط.
    return StaffCard(
      dense: true,
      padding: const EdgeInsets.all(_Grid.pad),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (onRemove != null)
            IconButton(
              icon: const Icon(Icons.close, size: 18),
              onPressed: onRemove,
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _labelled(
                  context,
                  'الخامة',
                  TextField(
                    controller: mat.name,
                    enabled: enabled,
                    onChanged: (_) => onChanged(),
                    style: StaffText.of(context).cardValue,
                    decoration: const InputDecoration(hintText: 'اسم الخامة'),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _labelled(
                        context,
                        'الكود',
                        TextField(
                          controller: mat.code,
                          enabled: enabled,
                          onChanged: (_) => onChanged(),
                          style: StaffText.of(context).cardValue,
                          decoration: const InputDecoration(hintText: 'الكود'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _labelled(
                        context,
                        'النوع',
                        TextField(
                          controller: mat.kind,
                          enabled: enabled,
                          onChanged: (_) => onChanged(),
                          style: StaffText.of(context).cardValue,
                          decoration: const InputDecoration(hintText: 'النوع'),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// --- one-line prompt -----------------------------------------------------

Future<String?> _askText(
  BuildContext context, {
  required String title,
  required String hint,
}) async {
  final c = TextEditingController();
  final result = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: StaffText.of(context).cardTitle),
      content: TextField(
        controller: c,
        autofocus: true,
        style: StaffText.of(context).cardBody,
        decoration: InputDecoration(hintText: hint),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(null),
          child: const Text('إلغاء'),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(c.text),
          child: const Text('تمام'),
        ),
      ],
    ),
  );
  c.dispose();
  return result;
}
