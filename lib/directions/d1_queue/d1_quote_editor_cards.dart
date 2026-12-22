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

  @override
  Widget build(BuildContext context) {
    final method = item.method.text.trim();
    return StaffCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: item.title,
                  enabled: enabled,
                  onChanged: (_) => onChanged(),
                  style: StaffText.of(context).cardTitle,
                  decoration: const InputDecoration(hintText: 'اسم البند'),
                ),
              ),
              if (onRemove != null)
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: onRemove,
                ),
            ],
          ),
          const SizedBox(height: 8),
          // طريقة التسعير: اختيار واحد بس. البيان بيتكتب منها ويفضل قابل للتعديل.
          _labelled(
            context,
            'طريقة التسعير',
            DropdownButtonFormField<String>(
              value: _kMethods.contains(method) ? method : null,
              isExpanded: true,
              decoration: const InputDecoration(hintText: 'اختار طريقة التسعير'),
              items: [
                for (final m in _kMethods)
                  DropdownMenuItem<String>(value: m, child: Text(m)),
              ],
              onChanged: !enabled
                  ? null
                  : (m) {
                      if (m == null) return;
                      item.method.text = m;
                      if (!item.basisEdited) {
                        item.basis.text = item.composeBasis();
                      }
                      onChanged();
                    },
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: _numField(context, item.qty, 'الكمية', enabled, onChanged),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: _labelled(
                  context,
                  'الوحدة',
                  TextField(
                    controller: item.unit,
                    enabled: enabled,
                    onChanged: (_) => onChanged(),
                    style: StaffText.of(context).cardBody,
                    decoration: const InputDecoration(hintText: 'م'),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 4,
                child: _numField(
                    context, item.price, 'سعر الوحدة', enabled, onChanged),
              ),
            ],
          ),
          if (method == 'بالمتر الطولي') ...[
            const SizedBox(height: 8),
            _numField(context, item.storeys, 'عدد الأدوار', enabled, onChanged),
          ],
          const SizedBox(height: 8),
          _labelled(
            context,
            'البيان',
            TextField(
              controller: item.basis,
              enabled: enabled,
              onChanged: (_) {
                item.basisEdited = true;
                onChanged();
              },
              style: StaffText.of(context).cardBody,
              decoration: const InputDecoration(
                hintText: 'البيان اللي العميل هيقراه',
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('إجمالي البند', style: StaffText.of(context).cardKey),
              const Spacer(),
              Text(
                formatEgpAr(item.lineTotal),
                style: StaffText.of(context).cardValueBold,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _numField(
    BuildContext context,
    TextEditingController c,
    String label,
    bool enabled,
    VoidCallback onChanged,
  ) {
    return _labelled(
      context,
      label,
      TextField(
        controller: c,
        enabled: enabled,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onChanged: (_) {
          if (!item.basisEdited) item.basis.text = item.composeBasis();
          onChanged();
        },
        style: StaffText.of(context).cardBody,
        decoration: InputDecoration(hintText: label),
      ),
    );
  }
}

/// عنوان الخانة فوقها، مش على إطارها — العنوان مايتقصّش ولا يتلخبط مع الحدود.
Widget _labelled(BuildContext context, String label, Widget field) {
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
      field,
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
      padding: const EdgeInsets.all(12),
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
