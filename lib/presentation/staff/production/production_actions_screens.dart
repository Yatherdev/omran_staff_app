import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../auth/staff_session.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_offline_queue.dart';
import '../staff_overlays.dart';
import '../staff_photo_upload.dart';
import '../staff_scaffold.dart';
import 'production_repository.dart';

import '../staff_toast.dart';
// ---------------------------------------------------------------------------
// P-04/05 تسجيل مرحلة + صور
// ---------------------------------------------------------------------------

/// الشبكة بس هي اللي بتوقف الكتابة وتستحق الطابور. أي رفض من السيرفر
/// (صلاحية، بيانات، تكرار) بيظهر للموظف فورًا.
bool _isOffline(Object e) =>
    e is SocketException || e is TimeoutException || e is http.ClientException;

class ProductionRecordStageScreen extends ConsumerStatefulWidget {
  const ProductionRecordStageScreen({
    super.key,
    required this.orderId,
    required this.stageKey,
    required this.stageName,
  });
  final String orderId;
  final String stageKey;
  final String stageName;

  @override
  ConsumerState<ProductionRecordStageScreen> createState() =>
      _ProductionRecordStageScreenState();
}

class _ProductionRecordStageScreenState
    extends ConsumerState<ProductionRecordStageScreen> {
  final _note = TextEditingController();
  final List<String> _photos = []; // storage paths
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    if (_photos.length >= 6) return;
    setState(() => _busy = true);
    try {
      final path = await StaffPhotoUpload.pickAndUpload(
        bucket: 'order-stage-photos',
        folder: widget.orderId,
      );
      if (path != null && mounted) setState(() => _photos.add(path));
    } catch (e) {
      if (mounted) {
        staffToast(
          context,
          'فشل رفع الصورة: ${staffErrorMessage(e)}',
          kind: StaffToastKind.error,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() async {
    if (_note.text.trim().isEmpty) return;
    setState(() => _busy = true);
    final params = {
      'p_request_id': widget.orderId,
      'p_stage_key': widget.stageKey,
      'p_happened_on': DateTime.now().toIso8601String().substring(0, 10),
      'p_note_ar': _note.text.trim(),
      'p_storage_paths': _photos,
    };
    try {
      await createOrderStage(
        requestId: widget.orderId,
        stageKey: widget.stageKey,
        happenedOn: DateTime.now().toIso8601String().substring(0, 10),
        noteAr: _note.text.trim(),
        storagePaths: _photos,
      );
      ref.invalidate(productionOrderProvider(widget.orderId));
      ref.invalidate(productionOrdersProvider);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      // Offline or transport failure → park the job in the local queue
      // (P-12); server-side errors (PostgrestException) surface directly.
      if (_isOffline(e) && mounted) {
        await StaffOfflineQueue.enqueue(
          rpc: 'create_order_stage',
          params: params,
          label: 'مرحلة ${widget.stageName} · طلب ${widget.orderId}',
        );
        if (mounted) {
          staffToast(
            context,
            'مفيش نت — اتحفظ في الطابور وهيتبعت لوحده',
            kind: StaffToastKind.ok,
          );
          Navigator.of(context).pop();
        }
        return;
      }
      if (mounted) {
        staffToast(
          context,
          'فشل: ${staffErrorMessage(e)}',
          kind: StaffToastKind.error,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // نشر المرحلة مفتاحه publish_stage_photos، والقفل fail-closed.
    final canPublish =
        staffSessionNow(ref)?.can('publish_stage_photos') ?? false;
    return StaffScaffold(
      appBar: StaffAppBar(
        title: 'تسجيل مرحلة',
        subtitle: '${widget.stageName} · ${widget.orderId}',
        onClose: () => Navigator.of(context).maybePop(),
      ),
      body: StaffBody(
        children: [
          StaffCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('المرحلة', style: StaffText.of(context).cardTitle),
                const SizedBox(height: 4),
                Text(widget.stageName, style: StaffText.of(context).cardBody),
              ],
            ),
          ),
          const SizedBox(height: 12),
          StaffCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('صور المرحلة', style: StaffText.of(context).cardTitle),
                const SizedBox(height: 8),
                StaffPhotoGrid(
                  itemCount: _photos.length,
                  crossAxisCount: 3,
                  onAddTap: _busy ? null : _pickPhoto,
                ),
                const SizedBox(height: 4),
                Text(
                  '${_photos.length} من ٦ صور',
                  style: StaffText.of(context).cardKey,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          StaffCard(
            child: TextField(
              controller: _note,
              maxLines: 3,
              // من غير setState ده الزرار بيفضل مقفول وانت بتكتب الملاحظة،
              // فالنجار ما يقدرش يبعت أول مرحلة أبدًا.
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'ملاحظة المرحلة (إلزامية)',
              ),
            ),
          ),
          const SizedBox(height: 8),
          const StaffNote(
            text:
                'راجع الصور قبل الإرسال · المرحلة والصور هيوصلوا للعميل، والمدير بيوصله إشعار.',
          ),
          const SizedBox(height: 16),
          if (!canPublish) ...[
            const StaffNote(
              text:
                  'نشر المراحل والصور مش من صلاحياتك — كلّم المدير لو ده شغلك.',
            ),
            const SizedBox(height: 8),
          ],
          StaffButtonRow(
            children: [
              Expanded(
                child: StaffButton(
                  label: 'ابعت المرحلة',
                  onPressed: !canPublish || _busy || _note.text.trim().isEmpty
                      ? null
                      : _submit,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StaffButton(
                  label: 'صورة كمان',
                  kind: StaffButtonKind.secondary,
                  onPressed: _busy ? null : _pickPhoto,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// P-06 تسجيل تأخير
// ---------------------------------------------------------------------------

class ProductionDelayScreen extends ConsumerStatefulWidget {
  const ProductionDelayScreen({super.key, required this.orderId});
  final String orderId;

  @override
  ConsumerState<ProductionDelayScreen> createState() =>
      _ProductionDelayScreenState();
}

class _ProductionDelayScreenState extends ConsumerState<ProductionDelayScreen> {
  String _reason = 'خامة مش موجودة';
  DateTime _newDate = DateTime.now().add(const Duration(days: 7));
  bool _busy = false;

  static const _reasons = [
    'خامة مش موجودة',
    'الشركة متأخرة',
    'العميل أجّل',
    'تعديل على التصميم',
    'سبب تاني',
  ];

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(productionOrderProvider(widget.orderId));
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: d,
      title: 'تسجيل تأخير',
      loadingRows: 3,
      onClose: staffClose(context),
      subtitleOf: (m) =>
          '${(m['order'] as Map?)?['order_number'] ?? ''} · ${m['customer_name'] ?? ''}',
      children: (m) {
        final c = m['contract'] as Map?;
        // find current stage row
        Map? current;
        for (final s in (m['stages'] as List? ?? const [])) {
          if ((s as Map)['stage_key'] != null) current = s;
        }
        return [
          StaffKeyValueCard(
            title: 'الأمر',
            rows: [
              StaffKeyValue(
                label: 'التسليم في العقد',
                value: formatDateArOr(c?['delivery_date']?.toString()),
              ),
            ],
          ),
          const SizedBox(height: 12),
          StaffCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'سبب التأخير · اختار سبب واحد',
                  style: StaffText.of(context).cardTitle,
                ),
                const SizedBox(height: 8),
                for (final r in _reasons)
                  RadioListTile<String>(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(r, style: StaffText.of(context).cardBody),
                    value: r,
                    groupValue: _reason,
                    onChanged: (v) => setState(() => _reason = v ?? _reason),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          StaffCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('الميعاد الجديد', style: StaffText.of(context).cardTitle),
                const SizedBox(height: 8),
                Text(
                  '${_newDate.day}/${_newDate.month}/${_newDate.year}',
                  style: StaffText.of(context).cardBody,
                ),
                TextButton(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _newDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) {
                      setState(() => _newDate = picked);
                    }
                  },
                  child: const Text('اختار ميعاد'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const StaffNote(
            text: 'ميعاد العقد مش بيتغير · التأخير بيظهر للعميل وبيوصل للمدير.',
          ),
          const SizedBox(height: 16),
          StaffButton(
            label: 'سجّل التأخير',
            onPressed: _busy
                ? null
                : () async {
                    setState(() => _busy = true);
                    try {
                      // update the latest stage's expected_on/delay_reason
                      final stageId = current?['id']?.toString();
                      if (stageId == null) {
                        if (context.mounted) {
                          staffToast(
                            context,
                            'مفيش مرحلة مسجّلة على الطلب — سجّل المرحلة الأول',
                            kind: StaffToastKind.error,
                          );
                        }
                        return;
                      }
                      final saved = await updateStageSchedule(
                        stageId: stageId,
                        expectedOn: _newDate.toIso8601String().substring(0, 10),
                        delayReason: _reason,
                      );
                      if (!saved) {
                        if (context.mounted) {
                          staffToast(
                            context,
                            'التأخير ماتسجلش — المرحلة اتغيرت أو ملكش صلاحية',
                            kind: StaffToastKind.error,
                          );
                        }
                        return;
                      }
                      ref.invalidate(productionOrderProvider(widget.orderId));
                      if (context.mounted) Navigator.of(context).pop();
                    } catch (e) {
                      if (context.mounted) {
                        staffToast(
                          context,
                          'فشل: ${staffErrorMessage(e)}',
                          kind: StaffToastKind.error,
                        );
                      }
                    } finally {
                      if (mounted) setState(() => _busy = false);
                    }
                  },
          ),
        ];
      },
    );
  }
}

// ---------------------------------------------------------------------------
// P-07 إعادة تصنيع
// ---------------------------------------------------------------------------

class ProductionRemakeScreen extends ConsumerStatefulWidget {
  const ProductionRemakeScreen({super.key, required this.orderId});
  final String orderId;

  @override
  ConsumerState<ProductionRemakeScreen> createState() =>
      _ProductionRemakeScreenState();
}

class _ProductionRemakeScreenState
    extends ConsumerState<ProductionRemakeScreen> {
  final _reason = TextEditingController();
  String? _backTo;
  bool _busy = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(productionOrderProvider(widget.orderId));
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: d,
      title: 'إعادة تصنيع',
      loadingRows: 3,
      onClose: staffClose(context),
      subtitleOf: (m) =>
          '${(m['order'] as Map?)?['order_number'] ?? ''} · ${m['customer_name'] ?? ''}',
      children: (m) {
        final defs = m['stage_defs'] as List? ?? const [];
        final stageByKey = m['stage_by_key'] as Map? ?? const {};
        final names = m['stage_names'] as Map? ?? const {};
        final recorded = [
          for (final def in defs)
            if (stageByKey.containsKey((def as Map)['key']))
              (def)['key'] as String,
        ];
        return [
          const StaffNote(
            text:
                'إعادة التصنيع بترجّع الأمر لمرحلة سابقة، وبتبلّغ المدير والعميل. مينفعش تتراجع.',
          ),
          const SizedBox(height: 12),
          StaffCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('رجّع لمرحلة', style: StaffText.of(context).cardTitle),
                const SizedBox(height: 8),
                for (final key in recorded)
                  RadioListTile<String>(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      names[key]?.toString() ?? key,
                      style: StaffText.of(context).cardBody,
                    ),
                    value: key,
                    groupValue: _backTo,
                    onChanged: (v) => setState(() => _backTo = v),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          StaffCard(
            child: TextField(
              controller: _reason,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'السبب (إلزامي · بيوصل للعميل كتعديل على الأمر)',
              ),
            ),
          ),
          const SizedBox(height: 16),
          StaffButtonRow(
            children: [
              Expanded(
                child: StaffButton(
                  label: 'رجّع للتصنيع',
                  kind: StaffButtonKind.destructive,
                  onPressed:
                      _busy || _backTo == null || _reason.text.trim().isEmpty
                      ? null
                      : () async {
                          setState(() => _busy = true);
                          try {
                            // upsert the earlier stage with the remake note;
                            // later stages stay recorded but the order
                            // status rolls back via the stage position.
                            await createOrderStage(
                              requestId: widget.orderId,
                              stageKey: _backTo!,
                              happenedOn: DateTime.now()
                                  .toIso8601String()
                                  .substring(0, 10),
                              noteAr: 'إعادة تصنيع: ${_reason.text.trim()}',
                              storagePaths: const <String>[],
                            );
                            ref.invalidate(
                              productionOrderProvider(widget.orderId),
                            );
                            ref.invalidate(productionOrdersProvider);
                            if (context.mounted) Navigator.of(context).pop();
                          } catch (e) {
                            if (context.mounted) {
                              staffToast(
                                context,
                                'فشل: ${staffErrorMessage(e)}',
                                kind: StaffToastKind.error,
                              );
                            }
                          } finally {
                            if (mounted) setState(() => _busy = false);
                          }
                        },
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
            ],
          ),
        ];
      },
    );
  }
}
