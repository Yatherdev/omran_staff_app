part of 'manager_repository.dart';

// ---------------------------------------------------------------------------
// Manager actions — RPCs and small writes the manager screens trigger.
// ---------------------------------------------------------------------------

/// ينشئ حساب موظف («admin_create_staff» — owner-only).
Future<void> adminCreateStaff({
  required String email,
  required String password,
  required String fullName,
  required String role,
  String? employeeCode,
  String? username,
}) {
  return Supabase.instance.client
      .rpc('admin_create_staff', params: {
        'p_username': username,
        'p_email': email,
        'p_password': password,
        'p_full_name': fullName,
        'p_role': role,
        'p_employee_code': employeeCode,
      })
      .timeout(const Duration(seconds: 10));
}

/// يحدّث حساب موظف («admin_update_staff»).
Future<void> adminUpdateStaff({
  required String profileId,
  required String fullName,
  String? email,
  String? password,
  required String employeeCode,
  String? phone,
  List<String>? roles,
  String? username,
}) {
  return Supabase.instance.client
      .rpc('admin_update_staff', params: {
        'p_profile_id': profileId,
        'p_username': username,
        'p_full_name': fullName,
        'p_email': email,
        'p_password': password,
        'p_employee_code': employeeCode,
        'p_phone': phone,
        'p_roles': roles,
      })
      .timeout(const Duration(seconds: 10));
}

/// يفعّل/يعطّل حساب موظف.
Future<void> staffSetMemberActive(String profileId, bool active) {
  return Supabase.instance.client
      .from('staff_members')
      .update({'is_active': active})
      .eq('profile_id', profileId)
      .timeout(const Duration(seconds: 10));
}

/// يلاقي طلب برقم الطلب.
Future<Map<String, dynamic>?> managerFindRequestByOrderNumber(
    String orderNumber) async {
  final req = await Supabase.instance.client
      .from('requests')
      .select('id, order_number')
      .eq('order_number', orderNumber)
      .maybeSingle()
      .timeout(const Duration(seconds: 10));
  return req == null ? null : Map<String, dynamic>.from(req);
}

/// الدفعات المدفوعة لطلب («order_payments» بـ state = paid).
Future<List<Map<String, dynamic>>> managerPaidPaymentsForRequest(
    String requestId) async {
  final rows = await Supabase.instance.client
      .from('order_payments')
      .select('id, kind, amount_egp, state')
      .eq('request_id', requestId)
      .eq('state', 'paid')
      .timeout(const Duration(seconds: 10));
  return [
    for (final r in rows as List) Map<String, dynamic>.from(r as Map),
  ];
}

/// يسجّل استرداد على دفعة مدفوعة.
Future<void> managerInsertRefund({
  required String paymentId,
  required double amount,
  required String reason,
  required String createdBy,
}) {
  return Supabase.instance.client.from('order_refunds').insert({
        'payment_id': paymentId,
        'amount_egp': amount,
        'reason': reason,
        'created_by': createdBy,
      }).timeout(const Duration(seconds: 10));
}

/// يأكّد أو يلغي حجز («staff_confirm_booking»).
Future<void> staffConfirmBooking({
  required String bookingId,
  required bool confirm,
}) {
  return Supabase.instance.client.rpc('staff_confirm_booking', params: {
    'p_booking_id': bookingId,
    'p_confirm': confirm,
  });
}

/// يقفل أي حجز غير المعاينة («staff_complete_booking»).
///
/// المعاينة ليها `staff_complete_inspection` لأنها بتصفّر `needs_inspection`
/// وبتفتح باب التسعير. الأنواع التانية (زيارة · قياس · تسليم · تركيب)
/// بتتقفل من هنا، عشان متفضلش «مؤكد» للأبد بعد ما تتنفذ.
Future<void> staffCompleteBooking({
  required String bookingId,
  String? notes,
}) {
  final trimmed = (notes ?? '').trim();
  return Supabase.instance.client
      .rpc('staff_complete_booking', params: {
        'p_booking_id': bookingId,
        'p_notes': trimmed.isEmpty ? null : trimmed,
      })
      .timeout(const Duration(seconds: 10));
}

/// يقترح ميعاد معاينة للعميل («staff_propose_inspection_time»).
///
/// الدالة في القاعدة: staff_propose_inspection_time(p_booking_id uuid,
/// p_date date, p_time time). الاقتراح بيظهر للعميل كسؤال موافقة،
/// والموظف بيشوفه على الحجز لحد ما العميل يرد.
Future<void> staffProposeInspectionTime({
  required String bookingId,
  required DateTime date,
  required int hour,
  required int minute,
}) {
  String two(int v) => v.toString().padLeft(2, '0');
  return Supabase.instance.client
      .rpc('staff_propose_inspection_time', params: {
        'p_booking_id': bookingId,
        'p_date': '${date.year}-${two(date.month)}-${two(date.day)}',
        'p_time': '${two(hour)}:${two(minute)}:00',
      })
      .timeout(const Duration(seconds: 10));
}

/// يسجّل نتيجة المعاينة («staff_complete_inspection»).
///
/// الدالة في القاعدة: staff_complete_inspection(p_booking_id uuid,
/// p_notes text). مش بتاخد قيمة نتيجة، وبترجّع الطلب من
/// «مستني تحقق» لـ«تحت المراجعة» (أو «معروض» لو فيه عرض متبعت)، وبتصفّر
/// needs_inspection. أي نص فاضي بيتبعت null زي ما الدالة بتعمل btrim.
Future<void> staffCompleteInspection({
  required String bookingId,
  String? notes,
}) {
  final trimmed = (notes ?? '').trim();
  return Supabase.instance.client
      .rpc('staff_complete_inspection', params: {
        'p_booking_id': bookingId,
        'p_notes': trimmed.isEmpty ? null : trimmed,
      })
      .timeout(const Duration(seconds: 10));
}

/// يقول للعميل إن الطلب محتاج معاينة («staff_request_inspection»).
///
/// الدالة: staff_request_inspection(p_request_id uuid, p_note text).
/// بتعلّم needs_inspection وتكتب السبب، وبتنقل الطلب لـ
/// «verification_requested» لو كان لسه في المراجعة.
Future<void> staffRequestInspection({
  required String requestId,
  String? note,
}) {
  final trimmed = (note ?? '').trim();
  return Supabase.instance.client
      .rpc('staff_request_inspection', params: {
        'p_request_id': requestId,
        'p_note': trimmed.isEmpty ? null : trimmed,
      })
      .timeout(const Duration(seconds: 10));
}

/// يراجع تسليم غير مدفوع («staff_review_unpaid_delivery»).
Future<void> staffReviewUnpaidDelivery({
  required String deliveryId,
  required String notes,
}) {
  return Supabase.instance.client.rpc('staff_review_unpaid_delivery', params: {
    'p_delivery_id': deliveryId,
    'p_notes': notes,
  });
}

/// ينقل حالة الطلب («transition_request_status»).
Future<void> staffTransitionRequestStatus({
  required String requestId,
  required String to,
  String? reason,
}) {
  return Supabase.instance.client.rpc('transition_request_status', params: {
    'p_request_id': requestId,
    'p_to': to,
    'p_reason': reason,
  });
}

/// يقفل طلب استرجاع كلمة سر («resolve_password_reset»).
Future<void> resolvePasswordReset({
  required String requestId,
  required String newPassword,
}) {
  return Supabase.instance.client
      .rpc<dynamic>('resolve_password_reset', params: {
        'p_request_id': requestId,
        'p_new_password': newPassword,
      })
      .timeout(const Duration(seconds: 10));
}
