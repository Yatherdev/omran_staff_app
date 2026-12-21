// اتجاه ١ — مصنع جديد: الاسم والنوع وسنة الكتالوج.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/resources/resources_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ResourcesAddManufacturerScreen extends ConsumerStatefulWidget {
  const D1ResourcesAddManufacturerScreen({super.key});

  @override
  ConsumerState<D1ResourcesAddManufacturerScreen> createState() =>
      _D1ResourcesAddManufacturerScreenState();
}

class _D1ResourcesAddManufacturerScreenState
    extends ConsumerState<D1ResourcesAddManufacturerScreen> {
  final _name = TextEditingController();
  final _kind = TextEditingController();
  final _year = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _kind.dispose();
    _year.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StaffScaffold(
      appBar: const StaffAppBar(title: 'مصنع جديد', subtitle: 'الاسم والنوع'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
        children: [
          D1Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Field(label: 'اسم المصنع', controller: _name, hint: 'مصنع النيل'),
                _Field(label: 'النوع', controller: _kind, hint: 'MDF / كونتر'),
                _Field(
                  label: 'سنة الكتالوج',
                  controller: _year,
                  hint: '2026',
                  number: true,
                ),
                const SizedBox(height: 4),
                Text(
                  'بعد الحفظ تقدر تضيف خاماته وأسعارها من شاشة المصنع.',
                  style: StaffText.of(context)
                      .s(12, FontWeight.w400, AppColors.staffQuietText),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(D1.gutter, 8, D1.gutter, 12),
          child: SizedBox(
            width: double.infinity,
            child: D1RunButton(
              label: 'احفظ المصنع',
              done: 'المصنع اتحفظ',
              run: () async {
                if (_name.text.trim().isEmpty) {
                  throw 'اكتب اسم المصنع الأول';
                }
                await createManufacturer(
                  name: _name.text.trim(),
                  kind: _kind.text.trim().isEmpty ? 'MDF' : _kind.text.trim(),
                  priceTier: 2,
                  catalogYear: int.tryParse(_year.text.trim()) ??
                      DateTime.now().year,
                );
                ref.invalidate(resourcesCatalogProvider);
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.controller,
    this.hint,
    this.number = false,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool number;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: StaffText.of(context).s(12, FontWeight.w600, AppColors.staffLabel),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: controller,
            keyboardType: number ? TextInputType.number : TextInputType.text,
            decoration: InputDecoration(
              isDense: true,
              hintText: hint,
              filled: true,
              fillColor: AppColors.staffQuiet,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(D1.radius),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
