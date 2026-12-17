// شاشة الطلب بنظام الوحدات — الشاشة ٢ في تطبيق الموظفين.
// الملف في المستودع: lib/presentation/staff/employee/employee_order_detail_screen.dart
// بتعتمد على اللي موجود في المستودع: StaffScaffold · StaffBody · StaffIconButton ·
// StaffLtr · StaffLoadingTable · StaffErrorState · StaffEmptyState · StaffButton ·
// StaffButtonRow · StaffRemotePhotoGrid · StaffPhotoSlot · staffShowSheet ·
// staffToast · staffErrorMessage · StaffMetrics · StaffText · AppColors ·
// AppSpacing · formatNumberAr · formatEgpAr · formatDateAr · formatTimeAr ·
// toArabicDigits · ltrIsolate · journeyBudgetAr · rejectEmployeeRequest.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../staff_controls.dart';
import '../staff_feedback.dart';
import '../staff_journey_v2.dart';
import '../staff_metrics.dart';
import '../staff_overlays.dart';
import '../staff_photo_gallery.dart';
import '../staff_scaffold.dart';
import '../staff_toast.dart';
import 'employee_quote_editor_screens.dart';
import 'employee_unit_screen.dart';
import 'employee_repository.dart';
import 'employee_review_screens.dart';
import 'employee_stages_screens.dart';

part 'employee_order_detail_header.dart';
part 'employee_order_detail_units.dart';
part 'employee_order_detail_bar.dart';
part 'employee_order_detail_reject.dart';

/// برتقالي الـCTA والشارة من التصميم المعتمد (#C46A34).
/// لما يتضاف `AppColors.staffCta` بنفس القيمة في colors.dart، استبدل
/// الثابت ده بالتوكن وامسحه — مفيش أي لون تاني في الملف.
const Color _cta = Color(0xFFC46A34);

/// «ج.م» مش بنكتبها في أي مكان — formatEgpAr بيرجّعها مع الرقم.

// ---------------------------------------------------------------------------
// البيانات
// ---------------------------------------------------------------------------

/// وحدة واحدة جوه الطلب: اسمها وصورها ومقاسها وخامتها ولونها وملاحظاتها وسعرها.

// ---------------------------------------------------------------------------
// الحالات
// ---------------------------------------------------------------------------

/// enum الحالة → شارة الهيدر. الحالات المالية في §4 وحركة كل حالة في §10.5.
String _badgeLabel(String status) => switch (status) {
      'submitted' || 'in_review' => 'جديد',
      'awaiting_customer' ||
      'quoted' ||
      'negotiating' ||
      'verification_requested' =>
        'عرض سعر',
      'awaiting_contract' || 'contracted' => 'متوافق',
      'in_production' => 'في التصنيع',
      'ready_for_delivery' => 'جاهز للتسليم',
      'delivered' => 'متسلم',
      'closed' || 'cancelled' || 'rejected' => 'خلصت',
      _ => '—',
    };

enum _MoneyPhase { budget, quote, agreed }

/// المرحلة المالية بتتحدد من requests.status لوحده (§4).
_MoneyPhase _phaseOf(OrderUnitsData data) => switch (data.status) {
      'submitted' || 'in_review' || 'awaiting_customer' => _MoneyPhase.budget,
      'quoted' || 'negotiating' || 'verification_requested' =>
        _MoneyPhase.quote,
      'cancelled' || 'rejected' =>
        data.paid > 0 ? _MoneyPhase.agreed : _MoneyPhase.budget,
      _ => _MoneyPhase.agreed,
    };

/// اسم الزرار الأساسي لكل حالة (§10.5). null = مفيش زرار أساسي.
String? _primaryLabel(String status) => switch (status) {
      'submitted' => 'ابدأ المعاينة',
      'in_review' => 'كمّل المراجعة',
      'awaiting_customer' ||
      'quoted' ||
      'negotiating' ||
      'verification_requested' =>
        'كمّل عرض السعر',
      'awaiting_contract' || 'contracted' || 'in_production' =>
        'افتح مراحل التصنيع',
      'ready_for_delivery' => 'حدّد موعد التسليم',
      _ => null,
    };

Widget? _primaryTarget(String status, String orderId) => switch (status) {
      'submitted' || 'in_review' => EmployeePreviewScreen(orderId: orderId),
      'awaiting_customer' ||
      'quoted' ||
      'negotiating' ||
      'verification_requested' =>
        EmployeeQuoteEditorScreen(orderId: orderId),
      'awaiting_contract' || 'contracted' || 'in_production' =>
        EmployeeStagesScreen(orderId: orderId),
      'ready_for_delivery' => EmployeeDeliveryScreen(orderId: orderId),
      _ => null,
    };

// ---------------------------------------------------------------------------
// الشاشة
// ---------------------------------------------------------------------------

/// الشاشة ٢: طلب واحد بكل وحداته، وحالتين ماليين (ميزانية / عرض سعر معتمد)
/// من نفس الكود حسب requests.status.
class EmployeeOrderDetailScreen extends ConsumerWidget {
  const EmployeeOrderDetailScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(employeeOrderUnitsProvider(orderId));
    final data = async.valueOrNull;

    return StaffScaffold(
      body: Column(
        children: [
          _OrderHeader(
            data: data,
            onClose: () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: async.when(
              loading: () => const StaffBody(
                children: [StaffLoadingTable(rows: 5)],
              ),
              error: (error, stack) => StaffBody(
                children: [
                  StaffErrorState(
                    message: 'حصل خطأ في تحميل الطلب',
                    onRetry: () => ref.invalidate(
                      employeeOrderUnitsProvider(orderId),
                    ),
                  ),
                ],
              ),
              data: (value) => _OrderBody(data: value, orderId: orderId),
            ),
          ),
        ],
      ),
      bottomNavigationBar: data == null
          ? null
          : _OrderBottomBar(
              orderId: orderId,
              data: data,
              onReject: () => _openRejectSheet(context, orderId),
            ),
    );
  }
}

class _OrderBody extends StatelessWidget {
  const _OrderBody({required this.data, required this.orderId});

  final OrderUnitsData data;
  final String orderId;

  @override
  Widget build(BuildContext context) {
    if (data.units.isEmpty) {
      return const StaffBody(
        children: [
          StaffEmptyState(
            title: 'مفيش وحدات على الطلب ده',
            message: 'الوحدات بتظهر هنا أول ما الطلب يكون فيه نوع أثاث أو أوضة.',
            icon: Icons.chair_outlined,
          ),
        ],
      );
    }
    return StaffBody(
      children: [
        _OrderDataCard(data: data),
        _UnitsSection(data: data, orderId: orderId),
      ],
    );
  }
}