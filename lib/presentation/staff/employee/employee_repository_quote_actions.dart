part of 'employee_repository.dart';

// ---------------------------------------------------------------------------
// Quote builder actions.
// ---------------------------------------------------------------------------

/// ينشئ عرض سعر جديد لطلب («staff_create_quote») ويرجّع id بتاعه.
Future<String> staffCreateQuote({
  required String requestId,
  String? roomName,
  String? requestRoomId,
}) async {
  final id = await Supabase.instance.client
      .rpc<dynamic>('staff_create_quote', params: {
        'p_request_id': requestId,
        'p_room_name': roomName,
        'p_request_room_id': requestRoomId,
      })
      .timeout(const Duration(seconds: 10));
  return id as String;
}

/// يحفظ عرض سعر كامل ويرجّع version id («staff_save_quote»).
Future<String> staffSaveQuote({
  required String requestId,
  required String quoteId,
  String? roomName,
  required List<Map<String, dynamic>> items,
  required List<Map<String, dynamic>> materials,
  required String executionPeriod,
  required String warrantyTerms,
  required String paymentTerms,
  required String exclusions,
  String? pricingConfidence,
  int? depositPercent,
  String? validUntil,
  int? leadDays,
  int? warrantyMonths,
  int? replacementDays,
}) async {
  // القاعدة بترفض الاعتماد لو النسب التلاتة مش متحددة، فبنبعتها دايمًا.
  final split = paymentSplitFor(depositPercent);
  final versionId = await Supabase.instance.client
      .rpc<dynamic>('staff_save_quote', params: {
        'p_request_id': requestId,
        'p_quote_id': quoteId,
        'p_room_name': roomName,
        'p_items': items,
        'p_materials': materials,
        'p_execution_period': executionPeriod,
        'p_warranty_terms': warrantyTerms,
        'p_payment_terms': paymentTerms,
        'p_exclusions': exclusions,
        'p_pricing_confidence': pricingConfidence,
        'p_deposit_percent': depositPercent ?? split.first,
        'p_valid_until': validUntil,
        'p_pay_first_percent': split.first,
        'p_pay_making_percent': split.making,
        'p_pay_delivery_percent': split.delivery,
        // أرقام العقد: مدة التسليم والضمان والاستبدال. بتتحفظ في نفس نسخة
        // العرض، وبعد الإرسال بتتقفل زي باقي أرقامها.
        'p_lead_days': leadDays,
        'p_warranty_months': warrantyMonths,
        'p_replacement_days': replacementDays,
      })
      .timeout(const Duration(seconds: 25));
  return versionId as String;
}

/// يبعت نسخة العرض للعميل («staff_send_quote»).
Future<void> staffSendQuote(String versionId) {
  return Supabase.instance.client
      .rpc<void>('staff_send_quote', params: {'p_version_id': versionId})
      .timeout(const Duration(seconds: 25));
}

/// يفتح نسخة جديدة من العرض («staff_new_quote_version»).
Future<void> staffNewQuoteVersion(String quoteId) {
  return Supabase.instance.client
      .rpc<dynamic>('staff_new_quote_version', params: {'p_quote_id': quoteId})
      .timeout(const Duration(seconds: 10));
}

class QuoteRoomOption {
  const QuoteRoomOption({required this.name, this.requestRoomId});

  final String name;
  final String? requestRoomId;
}

class QuoteSummary {
  const QuoteSummary({
    required this.quoteId,
    required this.roomName,
    required this.status,
    required this.offerNumber,
    required this.total,
    required this.versionId,
  });

  final String quoteId;
  final String roomName;
  final String status;
  final String offerNumber;
  final double total;
  final String? versionId;

  bool get isDraft => status == 'draft';
  String get statusAr => switch (status) {
        'draft' => 'مسودة',
        'sent' => 'مرسل',
        'accepted' => 'معتمد',
        'rejected' => 'مرفوض',
        'expired' => 'منتهي',
        'superseded' => 'مستبدل',
        'cancelled' => 'ملغي',
        _ => '—',
      };
}

/// يعلّم بند في العرض («staff_set_item_check»).
Future<void> staffSetItemCheck({
  required String itemId,
  required String kind,
  required String status,
}) {
  return Supabase.instance.client.rpc('staff_set_item_check', params: {
    'p_quote_item_id': itemId,
    'p_kind': kind,
    'p_status': status,
  }).timeout(const Duration(seconds: 10));
}

/// يصدر عقد الطلب من العرض المقبول («issue_order_contract»).
Future<void> staffIssueOrderContract(String orderId) {
  return Supabase.instance.client
      .rpc('issue_order_contract', params: {'p_request_id': orderId})
      .timeout(const Duration(seconds: 10));
}

/// يبعت تذكير توقيع العقد للعميل في محادثة الطلب.
Future<void> staffSendContractReminder(String orderId) async {
  final client = Supabase.instance.client;
  const wait = Duration(seconds: 20);
  final conv = await client
      .rpc('ensure_request_conversation', params: {'p_request_id': orderId})
      .timeout(wait);
  await client.rpc('send_chat_message', params: {
    'p_conversation_id': conv,
    'p_body':
        'تذكير: العقد مستني توقيعك — افتح التطبيق وكمّل الخطوات عشان نبدأ التنفيذ.',
  }).timeout(wait);
}

/// يعتمد أو يرفض إثبات دفع («staff_review_payment_proof»).
Future<void> staffReviewPaymentProof({
  required String proofId,
  required bool approve,
  String? reason,
}) {
  return Supabase.instance.client.rpc('staff_review_payment_proof', params: {
    'p_proof_id': proofId,
    'p_approve': approve,
    'p_reason': approve ? null : reason,
  }).timeout(const Duration(seconds: 10));
}

/// يسجّل تقييم العميل على الطلب («submit_order_review»).
Future<void> staffSubmitOrderReview({
  required String requestId,
  required List<String> notesAr,
  Map<String, dynamic>? change,
}) {
  return Supabase.instance.client.rpc('submit_order_review', params: {
    'p_request_id': requestId,
    'p_notes_ar': notesAr,
    'p_change': change,
  });
}

/// يسجّل تسليم الطلب للعميل («staff_record_delivery»).
/// بيرجّع رقم التسليم اللي اتسجل (الدالة بترجّعه uuid) — لازم لطلب مراجعة
/// المدير بعد كده لو فيه رصيد ناقص.
Future<String?> staffRecordDelivery(String requestId, {int? warrantyMonths}) async {
  final res = await Supabase.instance.client.rpc<dynamic>('staff_record_delivery', params: {
    'p_request_id': requestId,
    'p_warranty_months': warrantyMonths,
  });
  return res?.toString();
}

/// يسجّل المقبوض على دفعة («staff_mark_payment_paid»). [amount] هو اللي
/// اتقبض فعلًا؛ من غيرها بتتسجل الدفعة كلها.
Future<void> staffMarkPaymentPaid({
  required String paymentId,
  required String method,
  num? amount,
}) {
  return Supabase.instance.client.rpc('staff_mark_payment_paid', params: {
    'p_payment_id': paymentId,
    'p_method': method,
    if (amount != null) 'p_amount': amount,
  }).timeout(const Duration(seconds: 10));
}
