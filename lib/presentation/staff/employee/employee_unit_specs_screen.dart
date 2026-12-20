import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_labels.dart';
import '../staff_scaffold.dart';
import '../staff_toast.dart';
import 'employee_repository.dart';

/// تعديل مواصفات وحدة: المقاسات والملاحظات.
///
/// الحفظ بيمشي على `staff_update_unit` في القاعدة — بتتحقق من الصلاحية
/// والقيم، وبتسجّل قبل/بعد في سجل الإجراءات. الشاشة مش بتكتب في الجداول
/// مباشرة.
class EmployeeUnitSpecsScreen extends ConsumerStatefulWidget {
  const EmployeeUnitSpecsScreen({
    super.key,
    required this.orderId,
    required this.unitId,
  });

  final String orderId;

  /// request_rooms.id
  final String unitId;

  @override
  ConsumerState<EmployeeUnitSpecsScreen> createState() =>
      _EmployeeUnitSpecsScreenState();
}

class _EmployeeUnitSpecsScreenState
    extends ConsumerState<EmployeeUnitSpecsScreen> {
  final _controllers = <String, TextEditingController>{};
  final _notes = TextEditingController();
  final _staffNote = TextEditingController();
  bool _seeded = false;
  bool _saving = false;

  UnitRef get _unitRef => (orderId: widget.orderId, unitId: widget.unitId);

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    _notes.dispose();
    _staffNote.dispose();
    super.dispose();
  }

  /// بيملا الخانات مرة واحدة من البيانات المحمّلة، وبعدها سايب للموظف.
  void _seed(UnitSpecs specs) {
    if (_seeded) return;
    _seeded = true;
    for (final entry in specs.fields.entries) {
      final v = (entry.value as Map?)?['value_cm'];
      _controllers[entry.key] =
          TextEditingController(text: v == null ? '' : _trimNum(v));
    }
    _notes.text = specs.notes;
    _staffNote.text = specs.staffNote;
  }

  static String _trimNum(Object v) {
    final d = (v as num).toDouble();
    return d == d.roundToDouble()
        ? d.toInt().toString()
        : d.toString();
  }

  Future<void> _save() async {
    final values = <String, dynamic>{};
    for (final entry in _controllers.entries) {
      final raw = entry.value.text.trim();
      if (raw.isEmpty) continue;
      final cm = double.tryParse(raw.replaceAll(',', '.'));
      if (cm == null) {
        staffToast(context, 'المقاس «${entry.key}» مش رقم',
            kind: StaffToastKind.error);
        return;
      }
      values[entry.key] = cm;
    }
    if (values.isEmpty) {
      staffToast(context, 'مفيش مقاس اتعدّل', kind: StaffToastKind.error);
      return;
    }
    setState(() => _saving = true);
    try {
      await staffUpdateUnit(
        orderId: widget.orderId,
        unitId: widget.unitId,
        fields: values,
        notes: _notes.text.trim(),
        staffNote: _staffNote.text.trim(),
      );
      ref.invalidate(unitSpecsProvider(_unitRef));
      ref.invalidate(employeeUnitProvider(_unitRef));
      if (!mounted) return;
      staffToast(context, 'المواصفات اتحفظت', kind: StaffToastKind.ok);
      Navigator.of(context).maybePop();
    } catch (e) {
      if (!mounted) return;
      staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(unitSpecsProvider(_unitRef));
    return StaffAsyncScaffold<UnitSpecs>(
      value: async,
      title: 'تعديل المواصفات',
      subtitle: 'المقاسات والملاحظات',
      loadingRows: 4,
      onClose: staffClose(context),
      onRetry: () => ref.invalidate(unitSpecsProvider(_unitRef)),
      subtitleOf: (s) => s.name.isEmpty ? 'وحدة' : s.name,
      children: (specs) {
        _seed(specs);
        if (specs.fields.isEmpty) {
          return [
            const StaffEmptyState(
              title: 'مفيش مقاسات مسجلة للوحدة دي',
              message: 'العميل ما سجّلش مقاسات. اطلبها منه من المحادثة الأول.',
            ),
          ];
        }
        return [
          StaffSectionHeader(title: 'المقاسات بالسنتيمتر'),
          const SizedBox(height: 8),
          for (final entry in specs.fields.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Text(
                      ((entry.value as Map?)?['label'] ?? entry.key).toString(),
                      style: StaffText.of(context).tableName,
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 140,
                    child: TextField(
                      controller: _controllers[entry.key],
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      textAlign: TextAlign.center,
                      decoration: const InputDecoration(
                        isDense: true,
                        hintText: 'سم',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          StaffSectionHeader(title: 'ملاحظات'),
          const SizedBox(height: 8),
          TextField(
            controller: _notes,
            maxLines: 3,
            maxLength: 2000,
            decoration: const InputDecoration(
              hintText: 'ملاحظات على الوحدة (بتظهر في الطلب)',
              border: OutlineInputBorder(),
            ),
          ),
          StaffSectionHeader(title: 'ملاحظة للفريق'),
          const SizedBox(height: 8),
          TextField(
            controller: _staffNote,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'ملاحظة داخلية — مش بتظهر للعميل',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          StaffButton(
            label: _saving ? 'بيحفظ…' : 'احفظ المواصفات',
            icon: Icons.save_outlined,
            onPressed: _saving ? null : _save,
          ),
          const SizedBox(height: 8),
          const StaffNote(
            text: 'الحفظ بيسجّل قبل/بعد في سجل الإجراءات باسمك. '
                'تعديل المقاسات بعد اعتماد العرض يبقى طلب تغيير للعميل.',
          ),
        ];
      },
    );
  }
}
