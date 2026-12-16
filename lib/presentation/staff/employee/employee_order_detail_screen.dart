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
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/formatters.dart';
import '../../../data/auth_repository.dart';
import '../../../core/theme/theme.dart';
import '../../../core/theme/theme.dart';
import '../../../core/theme/theme.dart';
import '../staff_controls.dart';
import '../staff_feedback.dart';
import '../staff_journey_v2.dart';
import '../staff_metrics.dart';
import '../staff_overlays.dart';
import '../staff_photo_gallery.dart';
import '../staff_realtime.dart';
import '../staff_scaffold.dart';
import '../staff_toast.dart';
import 'employee_quote_editor_screens.dart';
import 'employee_unit_screen.dart';
import 'employee_repository.dart';
import 'employee_review_screens.dart';
import 'employee_stages_screens.dart';

/// برتقالي الـCTA والشارة من التصميم المعتمد (#C46A34).
/// لما يتضاف `AppColors.staffCta` بنفس القيمة في colors.dart، استبدل
/// الثابت ده بالتوكن وامسحه — مفيش أي لون تاني في الملف.
const Color _cta = Color(0xFFC46A34);

/// «ج.م» مش بنكتبها في أي مكان — formatEgpAr بيرجّعها مع الرقم.

// ---------------------------------------------------------------------------
// البيانات
// ---------------------------------------------------------------------------

/// وحدة واحدة جوه الطلب: اسمها وصورها ومقاسها وخامتها ولونها وملاحظاتها وسعرها.
class OrderUnitData {
  const OrderUnitData({
    required this.id,
    required this.name,
    required this.notes,
    required this.sizeText,
    required this.materialText,
    required this.colorText,
    required this.photoPaths,
    required this.unlinkedPhotoCount,
    required this.price,
  });

  final String id;
  final String name;
  final String notes;
  final String sizeText;
  final String materialText;
  final String colorText;
  final List<String> photoPaths;

  /// صور من غير room_id اتحطت على أول وحدة (§5.5) — بنقول عددها بس.
  final int unlinkedPhotoCount;

  /// مجموع بنود عرض السعر اللي عليها room_id بتاع الوحدة دي.
  final double? price;

  int get photoCount => photoPaths.length;
}

/// كل اللي الشاشة بتحتاجه عن طلب واحد، في قراءة واحدة.
class OrderUnitsData {
  const OrderUnitsData({
    required this.orderNumber,
    required this.status,
    required this.customerName,
    required this.phone,
    required this.area,
    required this.submittedAtIso,
    required this.categoryName,
    required this.areaText,
    required this.budgetBand,
    required this.notes,
    required this.signedAtIso,
    required this.units,
    required this.photoTotal,
    required this.quoteTotal,
    required this.paid,
  });

  final String orderNumber;
  final String status;
  final String customerName;
  final String phone;
  final String area;
  final String? submittedAtIso;
  final String categoryName;
  final String areaText;
  final String? budgetBand;
  final String notes;
  final String? signedAtIso;
  final List<OrderUnitData> units;
  final int photoTotal;
  final double? quoteTotal;
  final double paid;
}

String _nestedString(Map row, List<String> path) {
  Object? current = row;
  for (final key in path) {
    if (current is! Map) return '';
    current = current[key];
  }
  return current is String ? current : '';
}

String _distinctJoin(Iterable<String> values) {
  final out = <String>[];
  for (final value in values) {
    final trimmed = value.trim();
    if (trimmed.isNotEmpty && !out.contains(trimmed)) out.add(trimmed);
  }
  return out.join(' · ');
}

/// نفس قراءة employeeOrderDetailProvider لكن بنظام الوحدات: كل وحدة لوحدها.
/// المكان الطبيعي للـprovider ده في employee_repository.dart — موجود هنا
/// لأن التسليم ملف واحد، وبيقرأ نفس الجداول بنفس الأسماء.
///
/// الأعمدة الجديدة اللي بتيجي مع migration 20261216000001 (ملف A):
/// request_rooms.notes_ar · request_photos.room_id ·
/// request_material_choices.room_id · quote_items.room_id.
final employeeOrderUnitsProvider =
    FutureProvider.family<OrderUnitsData, String>((ref, orderId) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);
  final client = Supabase.instance.client;

  final rows = await Future.wait<dynamic>([
    client
        .from('requests')
        .select('id, order_number, status, category_id, area_text, notes, '
            'budget_band, submitted_at, created_at, '
            'profiles!requests_customer_id_fkey(full_name, phone, area)')
        .eq('id', orderId)
        .single()
        .timeout(const Duration(seconds: 20)),
    client
        .from('request_rooms')
        .select('id, sort, category_id, notes_ar, categories(name_ar)')
        .eq('request_id', orderId)
        .order('sort')
        .timeout(const Duration(seconds: 20)),
    client
        .from('request_photos')
        .select('id, storage_path, sort, created_at, room_id')
        .eq('request_id', orderId)
        .order('sort')
        .order('created_at')
        .timeout(const Duration(seconds: 20)),
    client
        .from('request_field_values')
        .select('field_key, label_ar, value_cm, source, sort')
        .eq('request_id', orderId)
        .order('sort')
        .timeout(const Duration(seconds: 20)),
    client
        .from('request_material_choices')
        .select('room_id, material_colors(code, name_ar, manufacturers(name))')
        .eq('request_id', orderId)
        .timeout(const Duration(seconds: 20)),
    client
        .from('order_payments')
        .select('amount_egp, state')
        .eq('request_id', orderId)
        .timeout(const Duration(seconds: 20)),
    client
        .from('order_contracts')
        .select('signed_at')
        .eq('request_id', orderId)
        .maybeSingle()
        .timeout(const Duration(seconds: 20)),
  ]);

  final request = rows[0] as Map<String, dynamic>;
  final profile = request['profiles'] as Map<String, dynamic>?;
  final roomRows = [
    for (final r in rows[1] as List) Map<String, dynamic>.from(r as Map),
  ];
  final photoRows = [
    for (final r in rows[2] as List) Map<String, dynamic>.from(r as Map),
  ];
  final fieldRows = [
    for (final r in rows[3] as List) Map<String, dynamic>.from(r as Map),
  ];
  final choiceRows = [
    for (final r in rows[4] as List) Map<String, dynamic>.from(r as Map),
  ];

  var paid = 0.0;
  for (final row in rows[5] as List) {
    final payment = row as Map;
    if (payment['state'] == 'paid') {
      paid += (payment['amount_egp'] as num?)?.toDouble() ?? 0;
    }
  }
  final contract = rows[6] as Map<String, dynamic>?;

  // عرض السعر الحالي: الإجمالي + بنود كل وحدة.
  final quote = await client
      .from('quotes')
      .select('current_version_id')
      .eq('request_id', orderId)
      .maybeSingle()
      .timeout(const Duration(seconds: 20));
  double? quoteTotal;
  final priceByRoom = <String, double>{};
  final versionId = quote?['current_version_id'] as String?;
  if (versionId != null) {
    final version = await client
        .from('quote_versions')
        .select('total')
        .eq('id', versionId)
        .maybeSingle()
        .timeout(const Duration(seconds: 20));
    quoteTotal = (version?['total'] as num?)?.toDouble();
    final items = await client
        .from('quote_items')
        .select('room_id, line_total')
        .eq('version_id', versionId)
        .timeout(const Duration(seconds: 20));
    for (final item in items as List) {
      final line = item as Map;
      final roomId = line['room_id'] as String?;
      final amount = (line['line_total'] as num?)?.toDouble();
      if (roomId == null || amount == null) continue;
      priceByRoom[roomId] = (priceByRoom[roomId] ?? 0) + amount;
    }
  }

  List<Map<String, dynamic>> valuesOfUnit(String categoryId, bool whole) {
    if (whole) return fieldRows;
    final prefix = '$categoryId:';
    return [
      for (final value in fieldRows)
        if ('${value['field_key']}'.startsWith(prefix)) value,
    ];
  }

  String sizeTextOf(List<Map<String, dynamic>> values) {
    final parts = <String>[];
    for (final value in values) {
      final cm = (value['value_cm'] as num?)?.toDouble();
      if (cm != null) parts.add(formatNumberAr(cm));
    }
    return parts.join(' × ');
  }

  List<Map<String, dynamic>> choicesOfUnit(String roomId, bool whole) {
    if (whole) return choiceRows;
    return [
      for (final choice in choiceRows)
        if (choice['room_id'] == roomId) choice,
    ];
  }

  OrderUnitData buildUnit({
    required String id,
    required String name,
    required String notes,
    required String categoryId,
    required bool whole,
    required bool isFirst,
  }) {
    final ownPhotos = whole
        ? photoRows
        : [
            for (final photo in photoRows)
              if (photo['room_id'] == id) photo,
          ];
    final unlinked = (isFirst && !whole)
        ? [
            for (final photo in photoRows)
              if (photo['room_id'] == null) photo,
          ]
        : const <Map<String, dynamic>>[];
    final paths = <String>[];
    for (final photo in [...ownPhotos, ...unlinked]) {
      final path = photo['storage_path'] as String? ?? '';
      if (path.isNotEmpty) paths.add(path);
    }
    final choices = choicesOfUnit(id, whole);
    return OrderUnitData(
      id: id,
      name: name,
      notes: notes,
      sizeText: sizeTextOf(valuesOfUnit(categoryId, whole)),
      materialText: _distinctJoin([
        for (final choice in choices)
          _nestedString(choice, ['material_colors', 'manufacturers', 'name']),
      ]),
      colorText: _distinctJoin([
        for (final choice in choices)
          _nestedString(choice, ['material_colors', 'name_ar']),
      ]),
      photoPaths: paths,
      unlinkedPhotoCount: unlinked.length,
      price: whole ? quoteTotal : priceByRoom[id],
    );
  }

  // نوع الطلب العام: categories.name_ar بتاع requests.category_id.
  final requestCategoryId = request['category_id'] as String?;
  var requestCategoryName = '';
  if (requestCategoryId != null) {
    final category = await client
        .from('categories')
        .select('name_ar')
        .eq('id', requestCategoryId)
        .maybeSingle()
        .timeout(const Duration(seconds: 20));
    requestCategoryName = category?['name_ar'] as String? ?? '';
  }

  final units = <OrderUnitData>[];
  if (roomRows.isEmpty) {
    // طلب من غير وحدات: الوحدة الواحدة هي نوع الطلب نفسه (§5.3).
    if (requestCategoryName.isNotEmpty) {
      units.add(buildUnit(
        id: '',
        name: requestCategoryName,
        notes: '',
        categoryId: requestCategoryId ?? '',
        whole: true,
        isFirst: true,
      ));
    }
  } else {
    for (var i = 0; i < roomRows.length; i++) {
      final room = roomRows[i];
      units.add(buildUnit(
        id: '${room['id']}',
        name: _nestedString(room, ['categories', 'name_ar']),
        notes: '${room['notes_ar'] ?? ''}',
        categoryId: '${room['category_id'] ?? ''}',
        whole: false,
        isFirst: i == 0,
      ));
    }
  }

  return OrderUnitsData(
    orderNumber: '${request['order_number'] ?? ''}',
    status: '${request['status'] ?? ''}',
    customerName: '${profile?['full_name'] ?? ''}',
    phone: '${profile?['phone'] ?? ''}',
    area: '${profile?['area'] ?? ''}',
    submittedAtIso: request['submitted_at']?.toString() ??
        request['created_at']?.toString(),
    categoryName: requestCategoryName,
    areaText: '${request['area_text'] ?? ''}',
    budgetBand: request['budget_band'] as String?,
    notes: '${request['notes'] ?? ''}',
    signedAtIso: contract?['signed_at']?.toString(),
    units: units,
    photoTotal: photoRows.length,
    quoteTotal: quoteTotal,
    paid: paid,
  );
});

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

// ---------------------------------------------------------------------------
// الهيدر الداكن
// ---------------------------------------------------------------------------

class _OrderHeader extends StatelessWidget {
  const _OrderHeader({required this.data, required this.onClose});

  final OrderUnitsData? data;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final name = data?.customerName.trim() ?? '';
    final phone = data?.phone.trim() ?? '';
    final area = data?.area.trim() ?? '';
    final orderNumber = data?.orderNumber.trim() ?? '';

    return Container(
      color: AppColors.cameraSurface,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpace.x4,
            AppSpace.x2,
            AppSpace.x4,
            AppSpace.x3,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Text('الطلبات', style: StaffText.of(context).appBarTitle),
                  const SizedBox(width: AppSpace.x2),
                  _HeaderBadge(
                    label: data == null ? '—' : _badgeLabel(data!.status),
                  ),
                  const SizedBox(width: AppSpace.x2),
                  Container(
                    width: 1,
                    height: 14,
                    color: const Color(0x40F6EEE0),
                  ),
                  const SizedBox(width: AppSpace.x2),
                  Flexible(
                    child: Text(
                      'رقم الطلب ${orderNumber.isEmpty ? '—' : ltrIsolate(orderNumber)}',
                      style: StaffText.of(context).appBarSubtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const Spacer(),
                  StaffIconButton(
                    icon: Icons.close,
                    onTap: onClose,
                    fill: const Color(0x1AF6EEE0),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.x3),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CustomerAvatar(name: name),
                  const SizedBox(width: AppSpace.x3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name.isEmpty ? '—' : name,
                          style: StaffText.of(context).s(
                            17,
                            FontWeight.w700,
                            AppColors.staffOnAccent,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(
                              Icons.call_outlined,
                              size: 13,
                              color: AppColors.staffAppBarSubtitle,
                            ),
                            const SizedBox(width: 4),
                            StaffLtr(
                              child: Text(
                                phone.isEmpty ? '—' : toArabicDigits(phone),
                                style: StaffText.of(context).appBarSubtitle,
                                maxLines: 1,
                              ),
                            ),
                            const SizedBox(width: AppSpace.x3),
                            const Icon(
                              Icons.place_outlined,
                              size: 13,
                              color: AppColors.staffAppBarSubtitle,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                area.isEmpty ? 'العنوان —' : area,
                                style: StaffText.of(context).appBarSubtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (area.isEmpty) ...[
                              const SizedBox(width: 6),
                              const _NadaPill(),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpace.x3),
                  _ArrivalBox(submittedAtIso: data?.submittedAtIso),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderBadge extends StatelessWidget {
  const _HeaderBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: _cta,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: StaffText.of(context).s(11, FontWeight.w600, AppColors.staffOnAccent),
        maxLines: 1,
      ),
    );
  }
}

class _CustomerAvatar extends StatelessWidget {
  const _CustomerAvatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(StaffMetrics.radiusCard),
      ),
      child: Text(
        name.isEmpty ? '؟' : name.substring(0, 1),
        style: StaffText.of(context).s(17, FontWeight.w700, AppColors.staffOnAccent),
      ),
    );
  }
}

class _ArrivalBox extends StatelessWidget {
  const _ArrivalBox({required this.submittedAtIso});

  final String? submittedAtIso;

  @override
  Widget build(BuildContext context) {
    final time = formatTimeAr(submittedAtIso);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: AppSpace.x2,
      ),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0x33F6EEE0)),
        borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'وقت وصول الطلب',
            style: StaffText.of(context).s(10.5, FontWeight.w400, AppColors.staffAppBarSubtitle),
          ),
          const SizedBox(height: 2),
          Text(
            time.isEmpty ? '—' : time,
            style: StaffText.of(context).s(15, FontWeight.w700, AppColors.staffOnAccent),
          ),
          const SizedBox(height: 2),
          Text(
            'من تطبيق العميل',
            style: StaffText.of(context).s(10.5, FontWeight.w400, AppColors.staffQuietText),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// «بيانات الطلب»
// ---------------------------------------------------------------------------

class _OrderDataCard extends StatelessWidget {
  const _OrderDataCard({required this.data});

  final OrderUnitsData data;

  @override
  Widget build(BuildContext context) {
    final type = data.categoryName.trim();
    final area = data.areaText.trim();
    final generalType = [
      if (type.isNotEmpty) type,
      if (area.isNotEmpty) area,
    ].join(' · ');
    final budget = journeyBudgetAr(data.budgetBand);
    final signed = formatDateAr(data.signedAtIso);

    return Container(
      padding: const EdgeInsets.all(AppSpace.x4),
      decoration: BoxDecoration(
        color: AppColors.staffCard,
        border: Border.all(color: AppColors.staffBorder),
        borderRadius: BorderRadius.circular(StaffMetrics.radiusCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: _cta,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text('بيانات الطلب', style: StaffText.of(context).cardTitle),
            ],
          ),
          const SizedBox(height: AppSpace.x1),
          _KeyValueRow(
            label: 'النوع العام',
            value: generalType.isEmpty ? null : generalType,
            withPill: false,
          ),
          _KeyValueRow(label: 'الميزانية', value: budget),
          _KeyValueRow(
            label: 'حالة العقد',
            value: signed.isEmpty ? 'لسه من غير عقد' : 'اتعقد $signed',
            isLast: true,
          ),
          const SizedBox(height: AppSpace.x3),
          _CustomerNotesBox(notes: data.notes),
        ],
      ),
    );
  }
}

class _KeyValueRow extends StatelessWidget {
  const _KeyValueRow({
    required this.label,
    required this.value,
    this.withPill = true,
    this.isLast = false,
  });

  final String label;

  /// null = القيمة مش موجودة → «—» وجنبها «ناقص».
  final String? value;
  final bool withPill;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final text = value;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(
        border: Border(
          bottom: isLast
              ? BorderSide.none
              : const BorderSide(color: AppColors.staffHairline),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: StaffText.of(context).cardKey),
          const SizedBox(width: AppSpace.x5),
          Flexible(
            child: text == null
                ? _MissingValue(withPill: withPill)
                : Text(
                    text,
                    style: StaffText.of(context).cardValueBold,
                    textAlign: TextAlign.start,
                  ),
          ),
        ],
      ),
    );
  }
}

class _CustomerNotesBox extends StatelessWidget {
  const _CustomerNotesBox({required this.notes});

  final String notes;

  @override
  Widget build(BuildContext context) {
    final text = notes.trim();
    return Container(
      padding: const EdgeInsets.all(AppSpace.x3),
      decoration: BoxDecoration(
        color: AppColors.staffQuiet,
        border: Border.all(color: AppColors.staffHairline),
        borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.subject, size: 15, color: AppColors.staffLabel),
              const SizedBox(width: 6),
              Text(
                'ملاحظات العميل',
                style: StaffText.of(context).s(11, FontWeight.w600, AppColors.staffLabel),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            text.isEmpty ? 'مفيش ملاحظات' : text,
            style: StaffText.of(context).s(
              12.5,
              FontWeight.w400,
              AppColors.staffBodyStrong,
              height: 1.7,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// «الوحدات»
// ---------------------------------------------------------------------------

class _UnitsSection extends StatelessWidget {
  const _UnitsSection({required this.data, required this.orderId});

  final OrderUnitsData data;
  final String orderId;

  @override
  Widget build(BuildContext context) {
    final phase = _phaseOf(data);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text('الوحدات', style: StaffText.of(context).sectionTitle),
            const SizedBox(width: AppSpace.x2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.staffQuiet,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${formatNumberAr(data.units.length)} وحدات · '
                '${formatNumberAr(data.photoTotal)} صور',
                style: StaffText.of(context).sectionQualifier,
                maxLines: 1,
              ),
            ),
            const SizedBox(width: AppSpace.x3),
            Expanded(
              child: Container(height: 1, color: AppColors.staffBorder),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.x3),
        for (var i = 0; i < data.units.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpace.x3),
          _UnitCard(
            number: i + 1,
            unit: data.units[i],
            showPrice: phase == _MoneyPhase.agreed,
            orderId: orderId,
          ),
        ],
      ],
    );
  }
}

class _UnitCard extends StatelessWidget {
  const _UnitCard({
    required this.number,
    required this.unit,
    required this.showPrice,
    required this.orderId,
  });

  final int number;
  final OrderUnitData unit;
  final bool showPrice;
  final String orderId;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              EmployeeUnitScreen(orderId: orderId, unitId: unit.id),
        ),
      ),
      child: _buildCard(context),
    );
  }

  Widget _buildCard(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.staffCard,
        borderRadius: BorderRadius.circular(StaffMetrics.radiusCard),
        border: Border.all(color: AppColors.staffBorder),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _UnitHeaderBand(
                  number: number,
                  unit: unit,
                  showPrice: showPrice,
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpace.x3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _UnitPhotos(unit: unit),
                      const SizedBox(height: AppSpace.x3),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _UnitSpecBox(
                                label: 'المقاس (سم)',
                                value: unit.sizeText,
                                ltr: true,
                              ),
                            ),
                            const SizedBox(width: AppSpace.x2),
                            Expanded(
                              child: _UnitSpecBox(
                                label: 'الخامة',
                                value: unit.materialText,
                              ),
                            ),
                            const SizedBox(width: AppSpace.x2),
                            Expanded(
                              child: _UnitSpecBox(
                                label: 'اللون',
                                value: unit.colorText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpace.x3),
                      const _DashedDivider(),
                      const SizedBox(height: AppSpace.x2),
                      _UnitNotes(notes: unit.notes),
                    ],
                  ),
                ),
              ],
            ),
          ),
          PositionedDirectional(
            start: 0,
            top: 0,
            bottom: 0,
            width: 3,
            child: const ColoredBox(color: _cta),
          ),
        ],
      ),
    );
  }
}

class _UnitHeaderBand extends StatelessWidget {
  const _UnitHeaderBand({
    required this.number,
    required this.unit,
    required this.showPrice,
  });

  final int number;
  final OrderUnitData unit;
  final bool showPrice;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.staffQuiet,
      padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 14, 12),
      child: Row(
        children: [
          _UnitNumberBadge(number: number),
          const SizedBox(width: 10),
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    unit.name.trim().isEmpty ? '—' : unit.name,
                    style: StaffText.of(context).cardTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpace.x2),
                _PhotoCountChip(count: unit.photoCount),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.x2),
          _UnitPriceLine(unit: unit, showPrice: showPrice),
        ],
      ),
    );
  }
}

class _UnitNumberBadge extends StatelessWidget {
  const _UnitNumberBadge({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: _cta, shape: BoxShape.circle),
      child: Text(
        formatNumberAr(number),
        style: StaffText.of(context).s(12, FontWeight.w700, AppColors.staffOnAccent),
      ),
    );
  }
}

class _PhotoCountChip extends StatelessWidget {
  const _PhotoCountChip({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.staffHairline,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '${formatNumberAr(count)} صور',
        style: StaffText.of(context).s(11, FontWeight.w600, AppColors.staffLabel),
        maxLines: 1,
      ),
    );
  }
}

class _UnitPriceLine extends StatelessWidget {
  const _UnitPriceLine({required this.unit, required this.showPrice});

  final OrderUnitData unit;

  /// سعر الوحدة بيظهر بس في المرحلة المتفق عليها (§5.6).
  final bool showPrice;

  @override
  Widget build(BuildContext context) {
    final price = showPrice ? unit.price : null;
    final hasPrice = price != null && price > 0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'سعر الوحدة',
          style: StaffText.of(context).s(11.5, FontWeight.w400, AppColors.staffQuietText),
        ),
        const SizedBox(width: 6),
        if (hasPrice)
          Text(
            formatEgpAr(price),
            style: StaffText.of(context).s(12.5, FontWeight.w700, AppColors.heading),
          )
        else ...[
          Text('—', style: StaffText.of(context).cardValueBold),
          const SizedBox(width: 6),
          const _NoPricePill(),
        ],
      ],
    );
  }
}

class _UnitPhotos extends StatelessWidget {
  const _UnitPhotos({required this.unit});

  final OrderUnitData unit;

  @override
  Widget build(BuildContext context) {
    if (unit.photoPaths.isEmpty) {
      return SizedBox(
        height: 96,
        child: StaffPhotoSlot(
          dashed: true,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.photo_camera_outlined,
                  size: 22,
                  color: AppColors.staffPlaceholderIcon,
                ),
                const SizedBox(height: 6),
                Text(
                  'مفيش صور للوحدة دي',
                  style: StaffText.of(context).s(
                    10.5,
                    FontWeight.w400,
                    AppColors.staffQuietText,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StaffRemotePhotoGrid(
          paths: unit.photoPaths,
          bucket: 'request-media',
          crossAxisCount: 4,
          gap: AppSpace.x2,
        ),
        if (unit.unlinkedPhotoCount > 0) ...[
          const SizedBox(height: 6),
          Text(
            '${formatNumberAr(unit.unlinkedPhotoCount)} صورة بدون وحدة',
            style: StaffText.of(context).s(10.5, FontWeight.w400, AppColors.staffQuietText),
          ),
        ],
      ],
    );
  }
}

class _UnitSpecBox extends StatelessWidget {
  const _UnitSpecBox({
    required this.label,
    required this.value,
    this.ltr = false,
  });

  final String label;
  final String value;

  /// المقاس بيتعرض LTR عشان الـ× ما يقلبش الترتيب.
  final bool ltr;

  @override
  Widget build(BuildContext context) {
    final text = value.trim();
    final style = StaffText.of(context).s(12.5, FontWeight.w700, AppColors.staffBodyStrong);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: AppSpace.x2,
      ),
      decoration: BoxDecoration(
        color: AppColors.staffQuiet,
        border: Border.all(color: AppColors.staffHairline),
        borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: StaffText.of(context).s(10.5, FontWeight.w400, AppColors.staffLabel),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          if (text.isEmpty)
            const _MissingValue()
          else if (ltr)
            StaffLtr(child: Text(text, style: style, maxLines: 2))
          else
            Text(
              text,
              style: style,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
    );
  }
}

class _UnitNotes extends StatelessWidget {
  const _UnitNotes({required this.notes});

  final String notes;

  @override
  Widget build(BuildContext context) {
    final text = notes.trim();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ملاحظات الوحدة',
          style: StaffText.of(context).s(11, FontWeight.w600, AppColors.staffLabel),
        ),
        const SizedBox(width: AppSpace.x3),
        Expanded(
          child: Text(
            text.isEmpty ? '—' : text,
            style: StaffText.of(context).s(
              11.5,
              FontWeight.w400,
              AppColors.staffBodyStrong,
              height: 1.6,
            ),
          ),
        ),
      ],
    );
  }
}

/// فاصل منقّط بين المواصفات وملاحظات الوحدة (زي التصميم).
class _DashedDivider extends StatelessWidget {
  const _DashedDivider();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = (constraints.maxWidth / 8).floor();
        return Row(
          children: [
            for (var i = 0; i < count; i++) ...[
              if (i > 0) const SizedBox(width: AppSpace.x1),
              Container(width: 4, height: 1, color: AppColors.staffDashBorder),
            ],
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// شريط الفلوس + الأزرار الثابتة تحت
// ---------------------------------------------------------------------------

class _OrderBottomBar extends StatelessWidget {
  const _OrderBottomBar({
    required this.orderId,
    required this.data,
    required this.onReject,
  });

  final String orderId;
  final OrderUnitsData data;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final label = _primaryLabel(data.status);
    final target = _primaryTarget(data.status, orderId);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          color: AppColors.page,
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpace.x4,
            AppSpace.x3,
            AppSpace.x4,
            AppSpace.x3,
          ),
          child: _MoneyBar(data: data, phase: _phaseOf(data)),
        ),
        if (label != null && target != null)
          Container(
            decoration: const BoxDecoration(
              color: AppColors.staffCard,
              border: Border(top: BorderSide(color: AppColors.staffBorder)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(AppSpace.x4),
                child: StaffButtonRow(
                  children: [
                    StaffButton(
                      label: 'رجع للمراجعة بسبب',
                      kind: StaffButtonKind.secondary,
                      onPressed: onReject,
                    ),
                    _AccentButton(
                      label: label,
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => target),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _MoneyBar extends StatelessWidget {
  const _MoneyBar({required this.data, required this.phase});

  final OrderUnitsData data;
  final _MoneyPhase phase;

  @override
  Widget build(BuildContext context) {
    final wide = StaffBreakpoints.of(context) != StaffBreakpoint.compact;
    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _title(),
          style: StaffText.of(context).s(13, FontWeight.w700, AppColors.staffOnAccent),
        ),
        const SizedBox(height: 2),
        Text(
          _caption(),
          style: StaffText.of(context).s(
            10.5,
            FontWeight.w400,
            AppColors.staffAppBarSubtitle,
          ),
        ),
      ],
    );

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.x4,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: AppColors.cameraSurface,
        borderRadius: BorderRadius.circular(StaffMetrics.radiusCard),
      ),
      child: wide
          ? Row(
              children: [
                Expanded(child: titleBlock),
                const SizedBox(width: AppSpace.x4),
                _value(context),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                titleBlock,
                const SizedBox(height: AppSpace.x3),
                Align(alignment: AlignmentDirectional.centerStart, child: _value(context)),
              ],
            ),
    );
  }

  String _title() => switch (phase) {
        _MoneyPhase.budget =>
          data.budgetBand == null ? 'إجمالي الطلب' : 'ميزانية العميل',
        _MoneyPhase.quote => 'عرض السعر',
        _MoneyPhase.agreed => 'عرض السعر المعتمد',
      };

  String _caption() {
    if (phase == _MoneyPhase.agreed) {
      return data.signedAtIso == null
          ? 'المدفوع والباقي بيظهروا بعد توقيع العقد'
          : 'العقد موقّع — الأسعار مقفولة';
    }
    if (phase == _MoneyPhase.budget && data.budgetBand != null) {
      return 'الطلب لسه في مرحلة المراجعة، مفيش أي مبالغ';
    }
    return 'المدفوع والباقي بيظهروا بعد توقيع العقد';
  }

  Widget _value(BuildContext context) {
    if (phase == _MoneyPhase.agreed) {
      final total = data.quoteTotal;
      final paid = data.paid;
      final hasTotal = total != null && total > 0;
      final remaining = (total ?? 0) - paid;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _MoneyColumn(
            label: 'الإجمالي',
            value: hasTotal ? formatEgpAr(total) : '—',
          ),
          const _MoneyDivider(),
          _MoneyColumn(
            label: 'اتدفع',
            value: paid > 0 ? formatEgpAr(paid) : '—',
          ),
          const _MoneyDivider(),
          _MoneyColumn(
            label: 'الباقي',
            value: !hasTotal
                ? '—'
                : remaining <= 0
                    ? '·'
                    : formatEgpAr(remaining),
            tint: hasTotal && remaining > 0,
          ),
        ],
      );
    }

    if (phase == _MoneyPhase.budget && data.budgetBand != null) {
      return Text(
        journeyBudgetAr(data.budgetBand) ?? '—',
        style: StaffText.of(context).s(15, FontWeight.w700, AppColors.staffOnAccent),
      );
    }

    final total = data.quoteTotal;
    final hasTotal = total != null && total > 0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          hasTotal ? formatEgpAr(total) : '—',
          style: StaffText.of(context).s(15, FontWeight.w700, AppColors.staffOnAccent),
        ),
        if (!hasTotal) ...[
          const SizedBox(width: AppSpace.x2),
          const _NoPricePill(),
        ],
      ],
    );
  }
}

class _MoneyColumn extends StatelessWidget {
  const _MoneyColumn({
    required this.label,
    required this.value,
    this.tint = false,
  });

  final String label;
  final String value;
  final bool tint;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: StaffText.of(context).s(
            10.5,
            FontWeight.w400,
            AppColors.staffAppBarSubtitle,
          ),
          maxLines: 1,
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: StaffText.of(context).s(
            15,
            FontWeight.w700,
            tint ? _cta : AppColors.staffOnAccent,
          ),
          maxLines: 1,
        ),
      ],
    );
  }
}

class _MoneyDivider extends StatelessWidget {
  const _MoneyDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 28,
      margin: const EdgeInsets.symmetric(horizontal: AppSpace.x3),
      color: const Color(0x33F6EEE0),
    );
  }
}

// ---------------------------------------------------------------------------
// قطع صغيرة مشتركة
// ---------------------------------------------------------------------------

class _NadaPill extends StatelessWidget {
  const _NadaPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.staffAmberFill,
        border: Border.all(color: AppColors.staffAmberBorder),
        borderRadius: BorderRadius.circular(StaffMetrics.radiusChip),
      ),
      child: Text(
        'ناقص',
        style: StaffText.of(context).s(10, FontWeight.w600, AppColors.staffAmberText),
        maxLines: 1,
      ),
    );
  }
}

class _NoPricePill extends StatelessWidget {
  const _NoPricePill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.staffAmberFill,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        'لسه من غير سعر',
        style: StaffText.of(context).s(10.5, FontWeight.w600, AppColors.staffAmberText),
        maxLines: 1,
      ),
    );
  }
}

/// القيمة الناقصة: «—» وجنبها «ناقص» — مفيش صفر ومفيش تخمين.
class _MissingValue extends StatelessWidget {
  const _MissingValue({this.withPill = true});

  final bool withPill;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('—', style: StaffText.of(context).cardValueBold),
        if (withPill) ...[
          const SizedBox(width: 6),
          const _NadaPill(),
        ],
      ],
    );
  }
}

/// زرار أساسي برتقالي بنفس مقاسات StaffButton.
/// لما يتضاف StaffButtonKind.accent في staff_controls.dart امسحه واستخدمه.
class _AccentButton extends StatelessWidget {
  const _AccentButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return SizedBox(
      height: StaffMetrics.buttonHeight,
      child: Material(
        color: enabled ? _cta : AppColors.staffQuiet,
        borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.x4),
            child: Center(
              child: Text(
                label,
                style: StaffText.of(context).s(
                  14,
                  FontWeight.w700,
                  enabled
                      ? AppColors.staffOnAccent
                      : AppColors.staffPlaceholderIcon,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// «رجع للمراجعة بسبب»
// ---------------------------------------------------------------------------

Future<void> _openRejectSheet(BuildContext context, String orderId) async {
  final reason = await staffShowSheet<String>(
    context,
    title: 'رجع للمراجعة بسبب',
    onClose: () => Navigator.of(context).pop(),
    child: const _RejectReasonSheet(),
  );
  final text = reason?.trim() ?? '';
  if (text.isEmpty) return;
  if (!context.mounted) return;
  try {
    await rejectEmployeeRequest(orderId, text);
    if (!context.mounted) return;
    staffToast(context, 'الطلب رجع للعميل', kind: StaffToastKind.ok);
  } catch (error) {
    if (!context.mounted) return;
    staffToast(context, staffErrorMessage(error), kind: StaffToastKind.error);
  }
}

class _RejectReasonSheet extends StatefulWidget {
  const _RejectReasonSheet();

  @override
  State<_RejectReasonSheet> createState() => _RejectReasonSheetState();
}

class _RejectReasonSheetState extends State<_RejectReasonSheet> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canSend = _controller.text.trim().isNotEmpty;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _controller,
          maxLines: 4,
          style: StaffText.of(context).cardBody,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'اكتب السبب اللي هيوصل للعميل',
          ),
        ),
        const SizedBox(height: AppSpace.x3),
        _AccentButton(
          label: 'ابعت السبب',
          onPressed: canSend
              ? () => Navigator.of(context).pop(_controller.text.trim())
              : null,
        ),
      ],
    );
  }
}
