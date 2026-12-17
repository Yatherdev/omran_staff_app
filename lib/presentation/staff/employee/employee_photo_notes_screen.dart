// =============================================================================
// «الدبابيس على الصور» + شيت «دبوس جديد» — شاشة الموظف (خطوة ٦ في برومبت التصميم)
//
// مكان الملف في المستودع:
//   lib/presentation/staff/employee/employee_photo_notes_screen.dart
//   (بيستبدل الشاشة القديمة اللي كانت بتقرا العمود photo.annotations)
//
// بيعتمد على اللي موجود في المستودع (مش بيعيد بناءه):
//   AppColors (theme/colors.dart) · AppSpacing (theme/spacing.dart)
//   StaffText (theme/staff_type.dart) · StaffMetrics (staff/staff_metrics.dart)
//   StaffScaffold / StaffBody / StaffIconButton (staff/staff_scaffold.dart)
//   StaffCard (staff/staff_data_display.dart)
//   StaffLoadingTable / StaffEmptyState / StaffErrorState / StaffOfflineStrip
//     (staff/staff_feedback.dart)
//   StaffButton / StaffButtonKind (staff/staff_controls.dart)
//   staffShowSheet (staff/staff_overlays.dart)
//   staffToast / StaffToastKind / staffErrorMessage (staff/staff_toast.dart)
//   staffSignedUrlProvider / staffPhotoKey (staff/staff_photo_gallery.dart)
//   authStateProvider (data/auth_repository.dart) · staffDbTickProvider (staff/staff_realtime.dart)
//   formatNumberAr / formatDateAr / formatTimeAr / formatCountAr (core/formatters.dart)
//   requestStatusAr (staff/staff_labels.dart) · AppImage (widgets/app_image.dart)
//
// ملحوظة واحدة قبل التشغيل: الشاشة بتستخدم توكِنز §2 اللي بتتضاف مرة واحدة في
// colors.dart في خطوة ٣. لو لسه مش موجودة، ضيف التلاتة دول وبس:
//   static const Color staffCta = Color(0xFFC46A34);
//   static const Color staffBadgeOrangeFill = Color(0xFFFBEDE1);
//   static const Color staffBadgeOrangeText = Color(0xFFB0511F);
// =============================================================================

import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../widgets/app_image.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_labels.dart';
import '../staff_metrics.dart';
import '../staff_overlays.dart';
import '../staff_photo_gallery.dart';
import '../staff_scaffold.dart';
import 'employee_repository.dart';
import '../staff_toast.dart';

part 'employee_photo_notes_pins.dart';

// ---------------------------------------------------------------------------
// ١) البيانات — صورة الوحدة ودبابيسها (§6 و §12.5)
// ---------------------------------------------------------------------------

/// دبوس واحد على صورة الوحدة. الإحداثيات نسبية ٠..١ مش بكسل (§6.2).

// ---------------------------------------------------------------------------
// ٢) ويدجت مشترك
// ---------------------------------------------------------------------------

/// دبوس مرقّم على الصورة: دايرة ٢٨، خلفية cameraSurface ٩٢٪، حلقة ٢ staffCard.
///
/// TODO(repo §12.6): مكانه employee_units_widgets.dart مع باقي الويدجتس المشتركة.
class PinDot extends StatelessWidget {
  const PinDot({super.key, required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.cameraSurface.withValues(alpha: 0.92),
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.staffCard, width: 2),
      ),
      child: Text(
        formatCountAr(number),
        style: StaffText.of(context).s(11, FontWeight.w700, AppColors.staffOnAccent),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// ٣) الشاشة
// ---------------------------------------------------------------------------

/// «الدبابيس على الصور»: صورة الوحدة وعليها دبابيس مرقّمة، قايمة الملاحظات
/// تحت الصورة، وزرار واحد بيبعت ملاحظات الوحدة للعميل (§12.3).
class EmployeePhotoNotesScreen extends ConsumerStatefulWidget {
  const EmployeePhotoNotesScreen({
    super.key,
    required this.orderId,
    this.roomId,
  });

  /// الطلب (requests.id).
  final String orderId;

  /// الوحدة (request_rooms.id). لو مش متبعتة بنعرض أول وحدة في الطلب.
  final String? roomId;

  @override
  ConsumerState<EmployeePhotoNotesScreen> createState() =>
      _EmployeePhotoNotesScreenState();
}

class _EmployeePhotoNotesScreenState
    extends ConsumerState<EmployeePhotoNotesScreen> {
  int _photoIndex = 0;

  /// الموظف داس «أضف دبوس +» ومستني الضغطة على الصورة.
  bool _placing = false;

  /// فيه كتابة شغالة (حفظ دبوس / إرسال) — بتمنع الضغط المكرر.
  bool _busy = false;

  /// آخر كتابة فشلت — بيتعرض في StaffOfflineStrip تحت الهيدر (§14).
  String? _failedText;

  /// مفتاح الرسالة: بيتولد مرة ويتبعت زي ما هو لو الإرسال فشل في النص (§6.6).
  String? _clientMsgId;

  String get _providerKey =>
      unitPinsKey(widget.orderId, widget.roomId ?? '');

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(unitPinsProvider(_providerKey));
    final data = async.valueOrNull;

    final children = <Widget>[
      _PinsHeader(
        unitName: (data == null || data.unitName.isEmpty) ? '—' : data.unitName,
        status: data?.status ?? '',
        photoCount: data?.photos.length,
        onBack: () => Navigator.of(context).maybePop(),
      ),
      if (_failedText != null) StaffOfflineStrip(text: _failedText!),
    ];

    if (data == null && async.isLoading) {
      // نفس هندسة الشاشة وقت التحميل — مفيش spinner في نص صفحة فاضية (§14).
      children.add(const StaffLoadingTable(rows: 4));
    } else if (data == null) {
      children.add(StaffErrorState(
        message: 'حصل خطأ في تحميل صور الوحدة',
        onRetry: () => ref.invalidate(unitPinsProvider(_providerKey)),
      ));
    } else if (data.photos.isEmpty) {
      children.add(const StaffEmptyState(
        title: 'مفيش صور للوحدة دي',
        message: 'لما تترفع صور الوحدة، هتقدر تحدد عليها الدبابيس.',
        icon: Icons.photo_outlined,
      ));
    } else {
      final index = _photoIndex < data.photos.length ? _photoIndex : 0;
      final photo = data.photos[index];
      children.add(_photoCard(photo));
      if (data.photos.length > 1) children.add(_photoStrip(data, index));
      children.add(_notesCard(photo));
      children.add(_sendButton(data));
    }

    return StaffScaffold(body: StaffBody(children: children));
  }

  // ---- الصورة والدبابيس -------------------------------------------------

  Widget _photoCard(UnitPhoto photo) {
    final url = ref.watch(
      staffSignedUrlProvider(staffPhotoKey('request-media', photo.path)),
    );
    return StaffCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(StaffMetrics.radiusPhoto),
        child: url.when(
          data: (signedUrl) => _PhotoWithPins(
            url: signedUrl,
            pins: photo.pins,
            placing: _placing,
            onAddPin: _startPlacing,
            onTapPoint: (x, y) => _openNewPinSheet(photo, x, y),
          ),
          loading: () => const SizedBox(
            height: 220,
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          ),
          error: (_, __) => const SizedBox(
            height: 220,
            child: Center(
              child: Icon(Icons.broken_image_outlined,
                  color: AppColors.staffPlaceholderIcon),
            ),
          ),
        ),
      ),
    );
  }

  void _startPlacing() {
    if (_busy || _placing) return;
    setState(() => _placing = true);
  }

  /// شريط المصغّرات — بيظهر لما الوحدة فيها أكتر من صورة (§12.3.1).
  Widget _photoStrip(UnitPinsData data, int activeIndex) {
    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: data.photos.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) => _PhotoThumb(
          path: data.photos[i].path,
          active: i == activeIndex,
          onTap: () => setState(() => _photoIndex = i),
        ),
      ),
    );
  }

  // ---- قايمة الملاحظات --------------------------------------------------

  Widget _notesCard(UnitPhoto photo) {
    return StaffCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 14, 12),
            child: Row(
              children: [
                Text('ملاحظات على الصورة', style: StaffText.of(context).cardTitle),
                const Spacer(),
                _InternalNotesChip(count: photo.pins.length),
              ],
            ),
          ),
          Container(height: 1, color: AppColors.staffHairline),
          if (photo.pins.isEmpty)
            const StaffEmptyState(
              title: 'مفيش ملاحظات على الصورة دي',
              message: 'اضغط «أضف دبوس +» على الصورة عشان تحدد أول ملاحظة.',
              icon: Icons.push_pin_outlined,
            )
          else
            for (var i = 0; i < photo.pins.length; i++)
              _PinRow(
                number: i + 1,
                pin: photo.pins[i],
                isLast: i == photo.pins.length - 1,
              ),
        ],
      ),
    );
  }

  // ---- زرار الإرسال -----------------------------------------------------

  Widget _sendButton(UnitPinsData data) {
    final enabled = data.allUnsentPins.isNotEmpty && !_busy;
    final color = enabled ? AppColors.staffOnAccent : AppColors.staffPlaceholderIcon;
    return SizedBox(
      height: StaffMetrics.buttonHeight,
      child: Material(
        color: enabled ? AppColors.cameraSurface : AppColors.staffQuiet,
        borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
        child: InkWell(
          onTap: enabled ? () => _sendNotes(data) : null,
          borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  'ابعت الملاحظات للعميل',
                  style: StaffText.of(context).s(13, FontWeight.w700, color),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.send, size: 17, color: color),
            ],
          ),
        ),
      ),
    );
  }

  // ---- شيت «دبوس جديد» --------------------------------------------------

  Future<void> _openNewPinSheet(UnitPhoto photo, double x, double y) async {
    final controller = TextEditingController();
    final saved = await staffShowSheet<bool>(
      context,
      title: 'دبوس جديد',
      onClose: () => Navigator.of(context).maybePop(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // مكان الدبوس — للقراءة بس، ومبنعرضش إحداثيات خام (§12.4).
          Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.staffQuiet,
              borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
            ),
            child: Row(
              children: [
                const Icon(Icons.place_outlined,
                    size: 16, color: AppColors.staffQuietText),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'تم تحديد المكان على الصورة',
                    style: StaffText.of(context).cardBody,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(2, 0, 2, 4),
            child: Text(
              'الملاحظة',
              style: StaffText.of(context).s(11, FontWeight.w600, AppColors.staffLabel),
            ),
          ),
          TextField(
            controller: controller,
            autofocus: true,
            maxLines: 3,
            textAlign: TextAlign.start,
            style: StaffText.of(context).cardBody,
            decoration: InputDecoration(
              hintText: 'مثال: الدهان محتاج طبقة تانية',
              filled: true,
              fillColor: AppColors.staffQuiet,
              contentPadding: const EdgeInsets.all(12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
                borderSide: const BorderSide(color: AppColors.staffInputBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
                borderSide: const BorderSide(color: AppColors.staffInputBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
                borderSide:
                    const BorderSide(color: AppColors.primary, width: 1.5),
              ),
            ),
          ),
        ],
      ),
      actions: [
        StaffButton(
          label: 'إلغاء',
          kind: StaffButtonKind.secondary,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        // «حفظ الدبوس» مقفول طول ما الخانة فاضية.
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) => StaffButton(
            label: 'حفظ الدبوس',
            onPressed: value.text.trim().isEmpty
                ? null
                : () => Navigator.of(context).pop(true),
          ),
        ),
      ],
    );

    if (saved != true) {
      // إلغاء: بنرمي النقطة ونخرج من وضع التحديد (§12.4).
      if (mounted) setState(() => _placing = false);
      return;
    }
    await _savePin(photo, x, y, controller.text.trim());
  }

  Future<void> _savePin(
      UnitPhoto photo, double x, double y, String text) async {
    setState(() {
      _busy = true;
      _failedText = null;
    });
    try {
      await staffAddPhotoAnnotation(
        photoId: photo.id,
        x: x,
        y: y,
        text: text,
      );
      ref.invalidate(unitPinsProvider(_providerKey));
      if (mounted) {
        staffToast(context, 'اتضافت الملاحظة', kind: StaffToastKind.ok);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _failedText = staffErrorMessage(e));
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _placing = false;
        });
      }
    }
  }

  // ---- إرسال ملاحظات الوحدة للعميل (§6.6) -------------------------------

  Future<void> _sendNotes(UnitPinsData data) async {
    final unsent = data.allUnsentPins;
    if (unsent.isEmpty || _busy) return;

    // مفتاح واحد لكل محاولة: لو الإرسال فشل بعد ما الرسالة طلعت، الضغطة
    // التانية بتستخدم نفس المفتاح فالرسالة مش بتتكرر.
    _clientMsgId ??= _newClientMsgId();
    final clientMsgId = _clientMsgId!;

    setState(() {
      _busy = true;
      _failedText = null;
    });

    try {
      // رسالة واحدة للوحدة + تعليم الدبابيس اللي اتبعتت.
      await staffSendUnitPhotoNotes(
        orderId: widget.orderId,
        unitName: data.unitName,
        pinTexts: [for (final pin in unsent) pin.text],
        photoIds: [for (final photo in data.photosWithUnsentPins) photo.id],
        clientMsgId: clientMsgId,
      );

      _clientMsgId = null;
      ref.invalidate(unitPinsProvider(_providerKey));
      if (mounted) {
        staffToast(context, 'اتبعتت الملاحظات للعميل', kind: StaffToastKind.ok);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _failedText = staffErrorMessage(e));
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// uuid v4 بسيط من غير أي حزمة زيادة (p_client_msg_id في send_chat_message).
  String _newClientMsgId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex =
        bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}