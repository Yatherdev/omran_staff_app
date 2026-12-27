// اتجاه ١ — تسجيل مرحلة: المرحلة الجاية، وملاحظة بتروح لتاريخ الطلب.
//
// create_order_stage بتطلب note_ar (السجل اللي العميل والورشة بيشوفوه)،
// والصور اختيارية فيها. الصور بتترفع من شاشة الصور، والشاشة دي بتسجل
// المرحلة والملاحظة.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/production/production_repository.dart';
import '../../presentation/staff/staff_photo_upload.dart';
import '../../presentation/staff/staff_labels.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_retry.dart';
import 'd1_permissions.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ProductionRecordStageScreen extends ConsumerStatefulWidget {
  const D1ProductionRecordStageScreen({super.key, required this.orderId});

  final String orderId;

  @override
  ConsumerState<D1ProductionRecordStageScreen> createState() =>
      _D1ProductionRecordStageScreenState();
}

class _D1ProductionRecordStageScreenState
    extends ConsumerState<D1ProductionRecordStageScreen> {
  final _note = TextEditingController();
  String _stageKey = '';
  bool _saving = false;
  bool _uploading = false;

  /// مسارات الصور المرفوعة على `order-stage-photos` (٦ بالكتير في الدالة).
  final _photos = <String>[];

  Future<void> _addPhoto() async {
    if (_uploading || _photos.length >= 6) return;
    setState(() => _uploading = true);
    try {
      final path = await StaffPhotoUpload.pickAndUpload(
        bucket: 'order-stage-photos',
        folder: widget.orderId,
      );
      if (path != null && mounted) setState(() => _photos.add(path));
    } catch (e) {
      if (mounted) {
        staffToast(context, 'فشل رفع الصورة: ${staffErrorMessage(e)}',
            kind: StaffToastKind.error);
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final note = _note.text.trim();
    if (_stageKey.isEmpty || note.isEmpty || _saving) return;
    setState(() => _saving = true);
    final today = DateTime.now();
    final happenedOn = '${today.year.toString().padLeft(4, '0')}-'
        '${today.month.toString().padLeft(2, '0')}-'
        '${today.day.toString().padLeft(2, '0')}';
    try {
      await createOrderStage(
        requestId: widget.orderId,
        stageKey: _stageKey,
        happenedOn: happenedOn,
        noteAr: note,
        storagePaths: List<String>.from(_photos),
      );
      _note.clear();
      _photos.clear();
      ref.invalidate(productionOrderProvider(widget.orderId));
      if (mounted) {
        staffToast(context, 'المرحلة اتسجلت', kind: StaffToastKind.ok);
      }
    } catch (e) {
      // المحاولة بتتحفظ بنفس الملاحظة والصور — «جرّب تاني» بيعيدها زي ما هي.
      ref.read(pendingWriteProvider.notifier).set((
        label: 'تسجيل مرحلة',
        run: () => createOrderStage(
              requestId: widget.orderId,
              stageKey: _stageKey,
              happenedOn: happenedOn,
              noteAr: note,
              storagePaths: List<String>.from(_photos),
            ),
      ));
      if (mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = ref.watch(productionOrderProvider(widget.orderId));
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'تسجيل مرحلة'),
      body: order.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(productionOrderProvider(widget.orderId)),
        ),
        data: (m) {
          final o = (m['order'] as Map?) ?? const {};
          // المراحل المتاحة = اللي لسه ما اتسجلتش، بترتيبها.
          final recorded = {
            for (final s in (m['stages'] as List?) ?? const [])
              if (s is Map) '${s['stage_key'] ?? ''}',
          };
          final defs = [
            for (final d in (m['stage_defs'] as List?) ?? const [])
              if (d is Map) Map<String, dynamic>.from(d),
          ]..sort((a, b) => stageRankAr(a['key']?.toString())
              .compareTo(stageRankAr(b['key']?.toString())));
          // المرحلة الجاية بس: أول مرحلة لسه ما اتسجلتش. مفيش تخطي للمراحل.
          final openAll = [
            for (final d in defs)
              if (!recorded.contains('${d['key']}')) d,
          ];
          final open = openAll.isEmpty ? openAll : [openAll.first];
          final selected = _stageKey.isNotEmpty
              ? _stageKey
              : (open.isEmpty ? '' : '${open.first['key']}');

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  children: [
                    D1Card(
                      child: Column(
                        children: [
                          D1Row(
                            label: 'الطلب',
                            value: (o['order_number'] ?? '').toString(),
                            ltr: true,
                          ),
                          D1Row(
                            label: 'العميل',
                            value: (m['customer_name'] ?? '').toString(),
                          ),
                          D1Row(
                            label: 'المرحلة الحالية',
                            value: d1CurrentStageAr(m).isEmpty
                                ? 'لسه ما اتسجلتش'
                                : d1CurrentStageAr(m),
                            strong: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    const D1SectionTitle(title: 'المرحلة اللي بتسجلها'),
                    if (open.isEmpty)
                      const D1Card(
                        child: Text('كل المراحل اتسجلت — مفيش مرحلة جاية.'),
                      )
                    else
                      D1Card(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final d in open)
                              _StageChip(
                                label: '${d['name_ar'] ?? d['key']}',
                                on: selected == '${d['key']}',
                                onTap: () => setState(
                                    () => _stageKey = '${d['key']}'),
                              ),
                          ],
                        ),
                      ),
                    const SizedBox(height: D1.gap),
                    const D1SectionTitle(
                      title: 'ملاحظة المرحلة',
                      hint: 'مطلوبة — بتروح لتاريخ الطلب',
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.staffCard,
                        border: Border.all(color: AppColors.staffBorder),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Theme(
                        data: Theme.of(context).copyWith(
                          inputDecorationTheme: const InputDecorationTheme(
                            border: InputBorder.none,
                            filled: false,
                            isDense: true,
                          ),
                        ),
                        child: TextField(
                          controller: _note,
                          minLines: 1,
                          maxLines: 2,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration.collapsed(
                            hintText: 'مثال: خلصنا الهيكل وسلّمنا الواجهة',
                          ),
                          style: StaffText.of(context).cardBody,
                        ),
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    const D1SectionTitle(
                      title: 'صور الشغل',
                      hint: '٦ صور بالكتير — العميل بيشوفها',
                    ),
                    D1Card(
                      child: Column(
                        children: [
                          for (var i = 0; i < _photos.length; i++)
                            Row(
                              children: [
                                Expanded(
                                  child: Text('صورة ${i + 1} مرفوعة',
                                      style: StaffText.of(context).cardBody),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.close, size: 18),
                                  onPressed: () =>
                                      setState(() => _photos.removeAt(i)),
                                ),
                              ],
                            ),
                          if (_photos.isEmpty)
                            const D1Row(
                              label: 'لسه مفيش صور',
                              value: 'من غير صور العميل مش هيشوف تحديث',
                            ),
                          if (_photos.length < 6)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: TextButton.icon(
                                  onPressed: _uploading ? null : _addPhoto,
                                  icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                                  label: Text(_uploading ? 'بيرفع…' : 'صوّر'),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    const D1SectionTitle(title: 'قبل ما تحفظ'),
                    const D1Card(
                      child: Column(
                        children: [
                          D1Row(label: 'ملاحظة المرحلة', value: 'مطلوبة', strong: true),
                          D1Row(label: 'صور الشغل', value: 'اختيارية — بتترفع من هنا'),
                          D1Row(label: 'التاريخ', value: 'النهاردة'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              D1NextAction(
                // تسجيل المرحلة محتاج publish_stage_photos (نجار) أو المالك.
                cta: !canRecordStage(ref)
                    ? 'مش متاح لدورك'
                    : _saving
                    ? 'بيحفظ…'
                    : 'احفظ',
                action: !canRecordStage(ref)
                    ? 'تسجيل المرحلة للنجار'
                    : _note.text.trim().isEmpty
                    ? 'اكتب ملاحظة المرحلة'
                    : 'احفظ المرحلة',
                reason: !canRecordStage(ref)
                    ? 'انت بتشوف المراحل بس — التسجيل من الورشة'
                    : _note.text.trim().isEmpty
                    ? 'الداتابيز بترفض مرحلة من غير ملاحظة'
                    : 'هتتسجل في تاريخ الطلب والعميل يشوفها',
                onPressed: !canRecordStage(ref) ||
                        _stageKey.isEmpty ||
                        _note.text.trim().isEmpty ||
                        _saving
                    ? null
                    : _save,
              ),
            ],
          );
        },
      ),
    );
  }
}

/// شريحة اختيار مرحلة.
class _StageChip extends StatelessWidget {
  const _StageChip({required this.label, required this.on, required this.onTap});

  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: on ? AppColors.primary : AppColors.staffCard,
          border: Border.all(color: AppColors.staffBorder),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: t.s(
            12.5,
            on ? FontWeight.w700 : FontWeight.w400,
            on ? AppColors.staffOnAccent : AppColors.heading,
          ),
        ),
      ),
    );
  }
}
