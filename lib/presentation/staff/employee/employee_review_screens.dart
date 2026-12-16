import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/formatters.dart';
import '../../../data/auth_repository.dart';
import '../../../core/theme/theme.dart';
import '../../../core/theme/theme.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_journey_v2.dart';
import '../staff_overlays.dart';
import '../staff_photo_gallery.dart';
import 'employee_photo_notes_screen.dart';
import '../staff_scaffold.dart';
import 'employee_quote_builder_screens.dart';
import 'employee_repository.dart';
// ---------------------------------------------------------------------------
// E-05 معاينة الطلب
// ---------------------------------------------------------------------------

class EmployeePreviewScreen extends ConsumerWidget {
  const EmployeePreviewScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(employeeOrderDetailProvider(orderId)).valueOrNull;
    final o = d?.order;
    return StaffScaffold(
      appBar: StaffAppBar(
        title: 'معاينة الطلب',
        subtitle: o == null ? '' : '${o.orderNumber} · ${o.customerName}',
        onClose: () => Navigator.of(context).maybePop(),
      ),
      body: StaffBody(children: [
        if (d == null)
          const StaffLoadingTable(rows: 4)
        else ...[
          StaffKeyValueCard(
            title: 'صور العميل · ${d.photoCount}',
            rows: const [],
          ),
          const SizedBox(height: 8),
          StaffRemotePhotoGrid(
            paths: [for (final p in d.photos) p.path],
            captions: [for (final p in d.photos) p.caption],
            crossAxisCount: 4,
            emptyLabel: 'مفيش صور من العميل على الطلب ده',
          ),
          const SizedBox(height: 8),
          StaffButton(
            label: 'علّق على صور العميل',
            kind: StaffButtonKind.secondary,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    EmployeePhotoNotesScreen(orderId: orderId),
              ),
            ),
          ),
          if (d.photoCount > 0) ...[
            const SizedBox(height: 4),
            const StaffNote(text: 'اضغط على أي صورة تكبّرها'),
          ],
          const SizedBox(height: 16),
          StaffKeyValueCard(
            title: 'المقاس (سم)',
            rows: [
              StaffKeyValue(
                  label: 'الطول', value: '${d.widthCm ?? '—'}'),
              StaffKeyValue(
                  label: 'العرض', value: '${d.depthCm ?? '—'}'),
              StaffKeyValue(
                  label: 'الارتفاع', value: '${d.heightCm ?? '—'}'),
              StaffKeyValue(label: 'النوع', value: o!.categoryName),
              StaffKeyValue(label: 'المدينة', value: o.areaText),
            ],
          ),
          StaffJourneyV2Card(
            level: d.level,
            placeReady: d.placeReady,
            budgetBand: d.budgetBand,
            needs: d.needs,
            priorities: d.priorities,
          ),
          if (d.fieldGroups.isNotEmpty) ...[
            const SizedBox(height: 8),
            StaffFieldGroupsCard(groups: d.fieldGroups),
          ],
          const SizedBox(height: 24),
          StaffButton(
            label: 'احفظ المعاينة',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => EmployeeReviewScreen(orderId: orderId),
            )),
          ),
          const SizedBox(height: 8),
        ],
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
// E-07 مراجعة الطلب → submit_order_review
// ---------------------------------------------------------------------------

class EmployeeReviewScreen extends ConsumerStatefulWidget {
  const EmployeeReviewScreen({super.key, required this.orderId});
  final String orderId;

  @override
  ConsumerState<EmployeeReviewScreen> createState() =>
      _EmployeeReviewScreenState();
}

class _EmployeeReviewScreenState extends ConsumerState<EmployeeReviewScreen> {
  final List<TextEditingController> _notes = [TextEditingController()];
  final _from = TextEditingController();
  final _to = TextEditingController();
  final _saving = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in _notes) {
      c.dispose();
    }
    _from.dispose();
    _to.dispose();
    _saving.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final notes = _notes
          .map((c) => c.text.trim())
          .where((t) => t.isNotEmpty)
          .toList();
      Map<String, dynamic>? change;
      if (_from.text.trim().isNotEmpty && _to.text.trim().isNotEmpty) {
        change = {
          'from_ar': _from.text.trim(),
          'to_ar': _to.text.trim(),
          if (_saving.text.trim().isNotEmpty)
            'saving_egp': int.tryParse(_saving.text.trim()) ?? 0,
        };
      }
      await Supabase.instance.client.rpc('submit_order_review', params: {
        'p_request_id': widget.orderId,
        'p_notes_ar': notes,
        'p_change': change,
      });
      if (mounted) {
        Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => EmployeeReviewSentScreen(orderId: widget.orderId),
        ));
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'حصل خطأ: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(employeeOrderDetailProvider(widget.orderId)).valueOrNull;
    final o = d?.order;
    return StaffScaffold(
      appBar: StaffAppBar(
        title: 'مراجعة الطلب',
        subtitle: o == null ? '' : '${o.orderNumber} · ${o.customerName}',
        onClose: () => Navigator.of(context).maybePop(),
      ),
      body: StaffBody(children: [
        if (d == null)
          const StaffLoadingTable(rows: 4)
        else ...[
          StaffKeyValueCard(
            title: 'الطلب',
            rows: [
              StaffKeyValue(label: 'النوع', value: o!.categoryName),
              StaffKeyValue(
                  label: 'المقاس (سم)',
                  value: [
                    if (d.widthCm != null) 'الطول ${_numAr(d.widthCm!)}',
                    if (d.depthCm != null) 'العرض ${_numAr(d.depthCm!)}',
                    if (d.heightCm != null) 'الارتفاع ${_numAr(d.heightCm!)}',
                  ].join(' × ')),
              StaffKeyValue(label: 'الخامات', value: o.categoryName),
              StaffKeyValue(label: 'وصل', value: 'من تطبيق العميل'),
            ],
          ),
          StaffJourneyV2Card(
            level: d.level,
            placeReady: d.placeReady,
            budgetBand: d.budgetBand,
            needs: d.needs,
            priorities: d.priorities,
          ),
          if (d.fieldGroups.isNotEmpty) ...[
            const SizedBox(height: 8),
            StaffFieldGroupsCard(groups: d.fieldGroups),
          ],
          const SizedBox(height: 16),
          StaffCard(
            title: 'ملاحظات المراجعة',
            child: Column(
              children: [
              for (var i = 0; i < _notes.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _notes[i],
                          style: StaffText.of(context).cardBody,
                          decoration: InputDecoration(
                            hintText: 'ملاحظة ${i + 1}',
                            filled: true,
                            fillColor: AppColors.staffQuiet,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: const BorderSide(
                                  color: AppColors.staffInputBorder),
                            ),
                          ),
                        ),
                      ),
                      if (_notes.length > 1)
                        IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () =>
                              setState(() => _notes.removeAt(i).dispose()),
                        ),
                    ],
                  ),
                ),
              StaffButton(
                label: '+ إضافة ملاحظة',
                kind: StaffButtonKind.tertiary,
                expand: false,
                onPressed: () =>
                    setState(() => _notes.add(TextEditingController())),
              ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          StaffCard(
            title: 'تعديلات مقترحة',
            child: Column(
              children: [
                _MiniField(label: 'من', controller: _from),
                _MiniField(label: 'إلى', controller: _to),
                _MiniField(label: 'التوفير ج.م', controller: _saving),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            StaffNote(text: _error!),
          ],
          const SizedBox(height: 24),
          StaffButton(
            label: 'ابعت المراجعة للعميل',
            onPressed: _busy ? null : _submit,
          ),
          const SizedBox(height: 8),
        ],
      ]),
    );
  }
}

class _MiniField extends StatelessWidget {
  const _MiniField({required this.label, required this.controller});
  final String label;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: StaffText.of(context).sheetKey),
          const SizedBox(height: 4),
          TextField(
            controller: controller,
            style: StaffText.of(context).cardBody,
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.staffQuiet,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide:
                    const BorderSide(color: AppColors.staffInputBorder),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// E-08 المراجعة اتبعتت
// ---------------------------------------------------------------------------

class EmployeeReviewSentScreen extends ConsumerWidget {
  const EmployeeReviewSentScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final review = ref.watch(employeeReviewProvider(orderId));
    final d = ref.watch(employeeOrderDetailProvider(orderId)).valueOrNull;
    final o = d?.order;
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: review,
      title: 'المراجعة اتبعتت',
      loadingRows: 4,
      onClose: staffClose(context),
      subtitleOf: (r) =>
          o == null ? '' : '${o.orderNumber} · ${o.customerName}',
      children: (r) {
        final notes = (r['notes'] as List? ?? const []);
        final changes = (r['changes'] as List? ?? const []);
        final reviewRow = r['review'] as Map?;
        return [
          const StaffNote(
              text: 'المراجعة ظهرت في تطبيق العميل',
              kind: StaffNoteKind.green,
            ),
            const SizedBox(height: 16),
            if (changes.isNotEmpty)
              StaffKeyValueCard(
                title: 'التعديلات · ${changes.length}',
                rows: [
                  for (final c in changes)
                    StaffKeyValue(
                      label:
                          '${(c as Map)['from_ar']} → ${(c)['to_ar']}',
                      value: switch (c['state']) {
                        'accepted' => 'مقبول',
                        'declined' => 'مرفوض',
                        _ => 'في انتظار الرد',
                      },
                    ),
                ],
              ),
            if (changes.isNotEmpty) const SizedBox(height: 16),
            if (notes.isNotEmpty)
              StaffKeyValueCard(
                title: 'ملاحظات شافها العميل',
                rows: [
                  for (final n in notes)
                    StaffKeyValue(
                        label: 'ملاحظة ${(n as Map)['position']}',
                        value: n['body_ar'] as String),
                ],
              ),
            const SizedBox(height: 24),
            StaffButton(
              label: 'كمّل لعرض السعر',
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => EmployeeQuoteBuilderScreen(orderId: orderId),
              )),
            ),
            const SizedBox(height: 8),
            Text(
              reviewRow == null ? '' : 'اتسجلت مراجعة رقم ${reviewRow['round']}',
              style: StaffText.of(context).count,
              textAlign: TextAlign.center,
            ),
        ];
      },
    );
  }

  static void _noop() {}
}

// ---------------------------------------------------------------------------
// E-09 / E-10 كتابة السعر — staff_save_quote + warranty chips
// ---------------------------------------------------------------------------


String _numAr(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toString();
