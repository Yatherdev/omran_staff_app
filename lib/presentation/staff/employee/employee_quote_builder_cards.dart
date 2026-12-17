part of 'employee_quote_builder_screens.dart';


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
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final m in _kMethods)
                StaffChip(
                  label: m,
                  selected: item.method.text == m,
                  onTap: enabled
                      ? () {
                          item.method.text = m;
                          if (!item.basisEdited) {
                            item.basis.text = item.composeBasis();
                          }
                          onChanged();
                        }
                      : () {},
                ),
            ],
          ),
          const SizedBox(height: 6),
          TextField(
            controller: item.method,
            enabled: enabled,
            onChanged: (_) {
              if (!item.basisEdited) item.basis.text = item.composeBasis();
              onChanged();
            },
            style: StaffText.of(context).cardBody,
            decoration: const InputDecoration(
              hintText: 'طريقة التسعير (اكتبها بحريتك)',
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _numField(context,
                  item.qty,
                  'الكمية',
                  enabled,
                  onChanged,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: TextField(
                  controller: item.unit,
                  enabled: enabled,
                  onChanged: (_) => onChanged(),
                  style: StaffText.of(context).cardBody,
                  decoration: const InputDecoration(hintText: 'الوحدة'),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _numField(context,
                  item.price,
                  'سعر الوحدة',
                  enabled,
                  onChanged,
                ),
              ),
            ],
          ),
          if (item.method.text == 'بالمتر الطولي') ...[
            const SizedBox(height: 6),
            _numField(context, item.storeys, 'عدد الأدوار', enabled, onChanged),
          ],
          const SizedBox(height: 6),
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
    String hint,
    bool enabled,
    VoidCallback onChanged,
  ) {
    return TextField(
      controller: c,
      enabled: enabled,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (_) {
        if (!item.basisEdited) item.basis.text = item.composeBasis();
        onChanged();
      },
      style: StaffText.of(context).cardBody,
      decoration: InputDecoration(hintText: hint),
    );
  }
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
    return StaffCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: mat.name,
                  enabled: enabled,
                  onChanged: (_) => onChanged(),
                  style: StaffText.of(context).cardBody,
                  decoration: const InputDecoration(hintText: 'الخامة'),
                ),
              ),
              if (onRemove != null)
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: onRemove,
                ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: mat.code,
                  enabled: enabled,
                  onChanged: (_) => onChanged(),
                  style: StaffText.of(context).cardBody,
                  decoration: const InputDecoration(hintText: 'الكود'),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: TextField(
                  controller: mat.kind,
                  enabled: enabled,
                  onChanged: (_) => onChanged(),
                  style: StaffText.of(context).cardBody,
                  decoration: const InputDecoration(hintText: 'النوع'),
                ),
              ),
            ],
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
