// صفحة الوحدة — شاشة الموظف لعرض وحدة واحدة من طلب.
//
// البنية: الشاشة + الحالة في الملف ده، والأقسام في
// employee_unit_header.dart / employee_unit_photos.dart (parts).
// البيانات والـprovider (employeeUnitProvider) في
// employee_repository.dart (employee_repository_unit_detail.dart).
//
// التوكنات من core/theme/theme.dart: AppColors · AppSpace · StaffText.of(context)
// · StaffMetrics · StaffBreakpoints. النصوص من core/formatters.dart.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../widgets/app_image.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_metrics.dart';
import '../staff_photo_gallery.dart';
import '../staff_scaffold.dart';
import '../staff_toast.dart';
import 'employee_photo_notes_screen.dart';
import '../../../directions/d1_queue/d1_quote_editor.dart';
import 'employee_repository.dart';
import 'employee_unit_specs_screen.dart';

part 'employee_unit_header.dart';
part 'employee_unit_photos.dart';

/// المسافة بين الصور في شبكة الوحدة. مفيش قيمة مطابقة في AppSpace، فهي ثابت هنا.
const double _photoGap = 10;

/// مفتاح الوحدة: الطلب + صف request_rooms.

/// صفحة الوحدة — وحدة واحدة لوحدها على الشاشة.
class EmployeeUnitScreen extends ConsumerStatefulWidget {
  const EmployeeUnitScreen({
    super.key,
    required this.orderId,
    required this.unitId,
  });

  final String orderId;
  final String unitId;

  @override
  ConsumerState<EmployeeUnitScreen> createState() => _EmployeeUnitScreenState();
}

class _EmployeeUnitScreenState extends ConsumerState<EmployeeUnitScreen> {
  /// عشان ما نرجّعش الشاشة مرتين لو الوحدة اتشالت.
  bool _leftBecauseGone = false;

  UnitRef get _unitRef => (orderId: widget.orderId, unitId: widget.unitId);

  void _handleUnitGone() {
    if (_leftBecauseGone) return;
    _leftBecauseGone = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      staffToast(context, 'الوحدة دي اتشالت', kind: StaffToastKind.error);
      Navigator.of(context).maybePop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(employeeUnitProvider(_unitRef));

    return StaffScaffold(
      body: Column(
        children: [
          _UnitHeader(unit: async.valueOrNull),
          Expanded(
            child: async.when(
              loading: () => const StaffBody(
                children: [StaffLoadingTable(rows: 4)],
              ),
              error: (error, _) {
                if (error is UnitGoneException) {
                  _handleUnitGone();
                  return const SizedBox.shrink();
                }
                return StaffBody(
                  children: [
                    StaffErrorState(
                      message: 'حصل خطأ في تحميل الوحدة',
                      onRetry: () =>
                          ref.invalidate(employeeUnitProvider(_unitRef)),
                    ),
                  ],
                );
              },
              data: (unit) => StaffBody(children: _sections(unit)),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _UnitBottomBar(
        orderId: widget.orderId,
        unitId: widget.unitId,
      ),
    );
  }

  /// الأقسام الخمسة بترتيب التصميم (§11.3).
  List<Widget> _sections(EmployeeUnit unit) {
    return [
      // ١) الصور
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StaffSectionHeader(
            title: 'الصور',
            qualifier: 'صور الوحدة فقط',
            action: 'الدبابيس',
            onAction: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => EmployeePhotoNotesScreen(
                  orderId: widget.orderId,
                  roomId: unit.id.isEmpty ? null : unit.id,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.x2),
          if (unit.photoPaths.isEmpty)
            const StaffEmptyState(
              title: 'مفيش صور للوحدة دي',
              message: 'لما العميل يبعت صور للوحدة دي هتظهر هنا.',
              icon: Icons.photo_library_outlined,
            )
          else
            _UnitPhotoGrid(paths: unit.photoPaths),
        ],
      ),

      // ٢) المواصفات
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const StaffSectionHeader(
            title: 'المواصفات',
            qualifier: 'كما وصلت من العميل',
          ),
          const SizedBox(height: AppSpace.x2),
          StaffCard(
            child: Column(
              children: [
                _SpecRow(label: 'نوع الوحدة', value: unit.name),
                _SpecRow(label: 'المقاس (سم)', value: unit.sizeText, ltr: true),
                _SpecRow(label: 'الخامة', value: unit.materialText),
                _SpecRow(label: 'اللون', value: unit.colorText),
                // §11.4: تفاصيل إضافية وملاحظات العميل من نفس العمود notes_ar.
                _SpecRow(
                  label: 'تفاصيل إضافية',
                  value: unit.customerNote,
                  isLast: true,
                ),
              ],
            ),
          ),
        ],
      ),

      // ٣) الملاحظات
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const StaffSectionHeader(title: 'الملاحظات'),
          const SizedBox(height: AppSpace.x2),
          _NoteBox(
            label: 'ملاحظات العميل',
            rule: true,
            child: unit.customerNote.isEmpty
                ? Text('مفيش ملاحظات', style: StaffText.of(context).cardKey)
                : Text(unit.customerNote, style: StaffText.of(context).cardBody),
          ),
          const SizedBox(height: AppSpace.x3),
          _NoteBox(
            label: 'ملاحظات الموظف',
            child: _ValueOrMissing(value: unit.staffNote),
          ),
        ],
      ),

      // ٤) المالية
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const StaffSectionHeader(title: 'المالية'),
          const SizedBox(height: AppSpace.x2),
          StaffCard(
            child: _SpecRow(
              label: 'سعر الوحدة',
              value: unit.unitTotal == null
                  ? ''
                  : formatEgpAr(unit.unitTotal),
              pill: 'لسه من غير سعر',
              bold: true,
              isLast: true,
            ),
          ),
          const SizedBox(height: AppSpace.x2),
          // المكان الوحيد اللي «(ج.م)» تظهر فيه كوحدة، والمبلغ نفسه شايل «ج.م» مرة واحدة.
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Text(
              'الأسعار بالجنيه المصري (ج.م)',
              style: StaffText.of(context).s(
                10.5,
                FontWeight.w400,
                AppColors.staffQuietText,
              ),
            ),
          ),
        ],
      ),
    ];
  }
}