// اتجاه ١ — خامة جديدة: الاسم والسعر قبل الحفظ، مع معاينة الفرق.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/resources/resources_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ResourcesAddMaterialScreen extends ConsumerStatefulWidget {
  const D1ResourcesAddMaterialScreen({super.key});

  @override
  ConsumerState<D1ResourcesAddMaterialScreen> createState() =>
      _D1ResourcesAddMaterialScreenState();
}

class _D1ResourcesAddMaterialScreenState
    extends ConsumerState<D1ResourcesAddMaterialScreen> {
  final _name = TextEditingController();
  final _code = TextEditingController();
  final _price = TextEditingController();
  final _cost = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    _price.dispose();
    _cost.dispose();
    super.dispose();
  }

  double get _priceValue => double.tryParse(_price.text.trim()) ?? 0;
  double get _costValue => double.tryParse(_cost.text.trim()) ?? 0;

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(resourcesCatalogProvider);
    final mfrs = ((catalog.valueOrNull?['manufacturers'] as List?) ?? const [])
        .cast<Map<String, dynamic>>();
    final margin = _priceValue > 0 && _costValue > 0 ? _priceValue - _costValue : null;

    return StaffScaffold(
      appBar: const StaffAppBar(title: 'خامة جديدة', subtitle: 'الاسم والسعر'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
        children: [
          D1Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Field(label: 'اسم الخامة', controller: _name, hint: 'كونتر أبيض'),
                _Field(label: 'الكود', controller: _code, hint: 'WD-101'),
                _Field(
                  label: 'سعر العميل (لوح)',
                  controller: _price,
                  hint: '1450',
                  number: true,
                ),
                _Field(
                  label: 'التكلفة (لوح)',
                  controller: _cost,
                  hint: '1200',
                  number: true,
                ),
                const SizedBox(height: 6),
                Text(
                  'المصنع',
                  style: StaffText.of(context).s(12, FontWeight.w600, AppColors.staffLabel),
                ),
                const SizedBox(height: 4),
                Text(
                  mfrs.isEmpty
                      ? 'مفيش مصانع مسجلة'
                      : mfrs.map((m) => '${m['name']}').join(' · '),
                  style: StaffText.of(context)
                      .s(13, FontWeight.w400, AppColors.staffQuietText),
                ),
              ],
            ),
          ),
          const SizedBox(height: D1.gap),
          D1Card(
            child: Row(
              children: [
                D1Stat(
                  label: 'الفرق',
                  value: margin == null ? '—' : formatEgpAr(margin),
                  tone: (margin ?? 0) > 0 ? D1StatTone.good : D1StatTone.bad,
                ),
                const SizedBox(width: 12),
                D1Stat(
                  label: 'نسبة الربح',
                  value: margin == null || _priceValue == 0
                      ? '—'
                      : formatPercentAr(margin / _priceValue * 100),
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
              label: 'احفظ الخامة',
              done: 'الخامة اتحفظت',
              run: () async {
                if (_name.text.trim().isEmpty) {
                  throw 'اكتب اسم الخامة الأول';
                }
                await saveMaterialColor(
                  data: {
                    'name_ar': _name.text.trim(),
                    if (_code.text.trim().isNotEmpty) 'code': _code.text.trim(),
                    if (_priceValue > 0) 'board_price': _priceValue,
                    if (_priceValue > 0) 'price_unit': 'لوح',
                    'is_active': true,
                  },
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
