import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_labels.dart';
import 'resources_materials_screens.dart';
import 'resources_repository.dart';

import '../staff_toast.dart';
// ---------------------------------------------------------------------------
// R-03/05 إضافة خامة/لون — نفس الفورم
// ---------------------------------------------------------------------------

class ResourcesAddMaterialScreen extends ConsumerStatefulWidget {
  const ResourcesAddMaterialScreen({super.key, this.colorId});
  final String? colorId; // null = add, set = edit

  @override
  ConsumerState<ResourcesAddMaterialScreen> createState() =>
      _ResourcesAddMaterialScreenState();
}

class _ResourcesAddMaterialScreenState
    extends ConsumerState<ResourcesAddMaterialScreen> {
  final _code = TextEditingController();
  final _name = TextEditingController();
  final _thickness = TextEditingController();
  final _size = TextEditingController();
  final _price = TextEditingController();
  final _hex = TextEditingController();
  String? _manufacturerId;
  String _unit = 'لوح';
  bool _busy = false;

  static const _units = ['لوح', 'متر مربع', 'قطعة'];

  @override
  void initState() {
    super.initState();
    if (widget.colorId != null) {
      // load existing for edit
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        try {
          final d =
              await ref.read(resourcesMaterialProvider(widget.colorId!).future);
          if (!mounted) return;
          final c = (d['color'] as Map?) ?? const {};
          _code.text = c['code']?.toString() ?? '';
          _name.text = c['name_ar']?.toString() ?? '';
          _thickness.text = c['thickness_mm']?.toString() ?? '';
          _size.text = c['sheet_size']?.toString() ?? '';
          _price.text = c['board_price']?.toString() ?? '';
          _hex.text = c['hex']?.toString() ?? '';
          _manufacturerId = c['manufacturer_id']?.toString();
          _unit = c['price_unit']?.toString() ?? 'لوح';
          setState(() {});
        } catch (e) {
          if (!mounted) return;
          staffToast(context, staffErrorMessage(e),
              kind: StaffToastKind.error);
        }
      });
    }
  }

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    _thickness.dispose();
    _size.dispose();
    _price.dispose();
    _hex.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final missing = [
      if (_code.text.trim().isEmpty) 'الكود',
      if (_name.text.trim().isEmpty) 'الاسم',
      if (_manufacturerId == null) 'المصنع',
      if (_price.text.trim().isEmpty) 'سعر اللوح',
    ];
    if (missing.isNotEmpty) {
      staffToast(context, 'ناقص: ${missing.join(' · ')}',
          kind: StaffToastKind.error);
      return;
    }
    setState(() => _busy = true);
    try {
      final data = {
        'manufacturer_id': _manufacturerId,
        'code': _code.text.trim(),
        'name_ar': _name.text.trim(),
        'thickness_mm': double.tryParse(_thickness.text),
        'sheet_size': _size.text.trim().isEmpty ? null : _size.text.trim(),
        'board_price': double.tryParse(_price.text),
        'price_unit': _unit,
        'hex': _hex.text.trim().isEmpty ? null : _hex.text.trim(),
      };
      await saveMaterialColor(colorId: widget.colorId, data: data);
      ref.invalidate(resourcesCatalogProvider);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        staffToast(context, 'فشل: ${staffErrorMessage(e)}', kind: StaffToastKind.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cat = ref.watch(resourcesCatalogProvider);
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: cat,
      title: widget.colorId == null ? 'إضافة خامة' : 'تعديل الخامة',
      subtitle: 'كتالوج',
      loadingRows: 4,
      onClose: staffClose(context),
      children: (d) {
        final mfrs = d['manufacturers'] as List? ?? const [];
        return [
          StaffCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('الخامة', style: StaffText.of(context).cardTitle),
                  const SizedBox(height: 8),
                  _field('الكود CL-___ · إجباري وفريد', _code),
                  _field('الاسم بالعربي', _name),
                  const SizedBox(height: 8),
                  Text('المصنع', style: StaffText.of(context).cardKey),
                  const SizedBox(height: 4),
                  DropdownButtonFormField<String>(
                    value: _manufacturerId,
                    items: [
                      for (final m in mfrs)
                        DropdownMenuItem(
                          value: (m as Map)['id'].toString(),
                          child: Text('${m['name']} · ${manufacturerKindAr(m['kind']?.toString())}'),
                        ),
                    ],
                    onChanged: (v) => setState(() => _manufacturerId = v),
                    decoration: const InputDecoration(hintText: 'اختار المصنع'),
                  ),
                  const SizedBox(height: 8),
                  _field('السماكة (مم) · مثال ١٨', _thickness),
                  _field('مقاس اللوح · مثال ١٢٢×٢٤٤', _size),
                  _field('سعر اللوح', _price, keyboard: TextInputType.number),
                  const SizedBox(height: 8),
                  Text('وحدة البيع', style: StaffText.of(context).cardKey),
                  const SizedBox(height: 4),
                  DropdownButtonFormField<String>(
                    value: _unit,
                    items: [
                      for (final u in _units)
                        DropdownMenuItem(value: u, child: Text(u)),
                    ],
                    onChanged: (v) => setState(() => _unit = v ?? 'لوح'),
                  ),
                  const SizedBox(height: 8),
                  _field('الهيكس # (اختياري)', _hex),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const StaffNote(
              text:
                  'الخامة اللي من غير سعر لوح أو وحدة بيع مش بتظهر للعميل، وبتظهر في الكتالوج بعلامة «سعر اللوح ناقص».',
            ),
            const SizedBox(height: 16),
            StaffButtonRow(children: [
              Expanded(
                child: StaffButton(
                  label: widget.colorId == null ? 'احفظ الخامة' : 'احفظ',
                  onPressed: _busy ? null : _save,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StaffButton(
                  label: 'إلغاء',
                  kind: StaffButtonKind.secondary,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
            ]),
        ];
      },
    );
  }

  Widget _field(String hint, TextEditingController c,
      {TextInputType? keyboard}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TextField(
        controller: c,
        keyboardType: keyboard,
        decoration: InputDecoration(hintText: hint),
      ),
    );
  }

}

// ---------------------------------------------------------------------------
// R-04/05 ألوان الخامة — reuse material screen with manufacturer filter
// ---------------------------------------------------------------------------

class ResourcesColorsScreen extends ConsumerWidget {
  const ResourcesColorsScreen({super.key, required this.manufacturerId});
  final String manufacturerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cat = ref.watch(resourcesCatalogProvider);
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: cat,
      title: 'ألوان الخامة',
      loadingRows: 4,
      onClose: staffClose(context),
      subtitleOf: (d) {
        final mfrs = d['manufacturers'] as List? ?? const [];
        // بحث بسيط بدل firstWhere+orElse: لو المصنّع مش في القايمة
        // الدالة بترجع خريطة فاضية بنفس النوع بدل ما توقع على النوع.
        Map<dynamic, dynamic> mfr = const {};
        for (final m in mfrs) {
          if ((m as Map)['id'] == manufacturerId) {
            mfr = m;
            break;
          }
        }
        final colors = (d['materials'] as List? ?? const [])
            .where((m) =>
                (m as Map)['manufacturer_id'] == manufacturerId)
            .toList();
        return '${mfr['name'] ?? ''} · ${colors.length} ألوان';
      },
      children: (d) {
        final colors = (d['materials'] as List? ?? const [])
            .where((m) =>
                (m as Map)['manufacturer_id'] == manufacturerId)
            .toList();
        return [
          StaffCountRow(span: staffCountSpan(context, [
            ('${colors.length} ألوان', true),
          ])),
          for (final c in colors)
            ResourcesMaterialTile(material: c as Map<String, dynamic>),
          const SizedBox(height: 16),
          StaffButton(
            label: 'أضف لون',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ResourcesAddMaterialScreen(),
              ),
            ),
          ),
        ];
      },
    );
  }

}

