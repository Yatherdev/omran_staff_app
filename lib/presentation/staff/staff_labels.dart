import '../../../core/formatters.dart';

import 'staff_feedback.dart';

/// Shared Arabic label maps — single source for enum → Arabic text
/// and enum → chip tone across all four staff roles.
///
/// Naming: `<domain><Field>Ar` — e.g. [requestStatusAr], [staffRoleAr].

/// request_status enum → Arabic.
String requestStatusAr(String? s) => switch (s) {
      'draft' => 'مسودة',
      'submitted' => 'متقدم',
      'in_review' => 'قيد المراجعة',
      'awaiting_customer' => 'مستني العميل',
      'quoted' => 'معروض',
      'negotiating' => 'تفاوض',
      'verification_requested' => 'طلب توثيق',
      'awaiting_contract' => 'مستني العقد',
      'contracted' => 'متعاقد',
      'in_production' => 'في التصنيع',
      'ready_for_delivery' => 'جاهز للتسليم',
      'delivered' => 'تم التسليم',
      'closed' => 'مغلق',
      'cancelled' => 'ملغي',
      _ => s ?? '—',
    };

/// Legacy alias kept for manager screens that used the short map.
String statusLabelAr(String? s) => requestStatusAr(s);

/// staff_roles.role → Arabic.
String staffRoleAr(String? r) => switch (r) {
      'owner' => 'مالك',
      'management' => 'إدارة',
      'expert' => 'خبير',
      'customer_service' => 'خدمة عملاء',
      'carpenter' => 'نجار',
      'workshop_worker' => 'عامل ورشة',
      'resources' => 'موارد',
      'manager' => 'مدير',
      'admin' => 'مدير النظام',
      'employee' => 'موظف',
      'production' => 'إنتاج',
      _ => r ?? '—',
    };

/// manufacturers.kind → Arabic.
String manufacturerKindAr(String? k) => switch (k) {
      'mdf' => 'MDF',
      'countertop' => 'كونتر',
      'veneer' => 'قشرة',
      'acrylic' => 'أكريليك',
      'marble' => 'رخام',
      'other' => 'أخرى',
      _ => k ?? '—',
    };

/// bookings.kind → Arabic.
String bookingKindAr(String? k) => switch (k) {
      'workshop_visit' => 'معاينة',
      'inspection' => 'معاينة',
      'measurement' => 'قياس',
      'delivery' => 'تسليم',
      'installation' => 'تركيب',
      'visit' => 'زيارة',
      _ => k ?? '—',
    };

/// bookings.status → Arabic.
String bookingStatusAr(String? s) => switch (s) {
      'requested' => 'محتاج تأكيد',
      'confirmed' => 'مؤكد',
      'done' => 'تم',
      'cancelled' => 'ملغي',
      _ => '—',
    };

/// order_payments.state → Arabic.
String paymentStateAr(String? s) => switch (s) {
      'due' => 'مستحق',
      'under_review' => 'مراجعة',
      'paid' => 'محصّل',
      'rejected' => 'مرفوض',
      'cancelled' => 'ملغي',
      _ => '—',
    };

/// order_change_requests.state → Arabic (بسبب الرفض لو العميل كتبه).
String changeDecisionAr(String? state, String? note) {
  final n = (note ?? '').trim();
  return switch (state) {
    'accepted' => 'مقبول',
    'declined' => n.isEmpty ? 'مرفوض' : 'مرفوض · $n',
    _ => 'في انتظار الرد',
  };
}

/// order_payments.method → Arabic.
String paymentMethodAr(String? s) => switch (s) {
      'vodafone_cash' => 'فودافون كاش',
      'instapay' => 'إنستاباي',
      'cash_at_workshop' => 'كاش الشركة',
      _ => '—',
    };

/// order_payments.state → chip tone.
StaffChipTone paymentTone(String? s) => switch (s) {
      'paid' => StaffChipTone.green,
      'under_review' => StaffChipTone.amber,
      'due' => StaffChipTone.blue,
      'rejected' => StaffChipTone.red,
      _ => StaffChipTone.neutral,
    };

/// request_status → chip tone.
StaffChipTone requestStatusTone(String? s) => switch (s) {
      'delivered' || 'closed' => StaffChipTone.green,
      'cancelled' || 'rejected' => StaffChipTone.red,
      'in_production' || 'contracted' || 'ready_for_delivery' =>
        StaffChipTone.blue,
      'quoted' || 'negotiating' || 'awaiting_contract' => StaffChipTone.amber,
      _ => StaffChipTone.neutral,
    };

/// Money with «ج.م» suffix — single helper replacing per-file _money copies.
/// القيمة المش معروفة بتظهر «—» مش صفر.
String staffMoneyAr(num? v) => v == null ? '—' : formatEgpAr(v.toDouble());

/// Warranty months → Arabic label (٦ شهور / سنة / سنتين / ...).
String warrantyMonthsAr(int? m) => switch (m) {
      6 => '٦ شهور',
      12 => 'سنة',
      24 => 'سنتين',
      36 => '٣ سنوات',
      48 => '٤ سنوات',
      60 => '٥ سنوات',
      _ => m == null ? '—' : '$m شهر',
    };
/// complaints.status → Arabic.
String complaintStatusAr(String? s) => switch (s) {
      'open' => 'مفتوحة',
      'in_progress' => 'قيد المعالجة',
      'resolved' => 'اتحلّت',
      'closed' => 'مقفولة',
      _ => '—',
    };

/// complaints.kind → Arabic.
///
/// تطبيق العميل بيبعت النوع نص عربي جاهز («الطلب متأخر»…)، فالنص العربي
/// بيتعرض زي ما هو. أي قيمة لاتينية مش معروفة بتظهر «أخرى» عشان ما يتعرضش
/// enum خام لصاحب الشركة.
String complaintKindAr(String? k) {
  final v = (k ?? '').trim();
  return switch (v) {
    'quality' => 'جودة',
    'delay' => 'تأخير',
    'price' => 'سعر',
    'delivery' => 'تسليم',
    'installation' => 'تركيب',
    'other' => 'أخرى',
    '' => '—',
    _ => RegExp(r'^[A-Za-z0-9 _-]+$').hasMatch(v) ? 'أخرى' : v,
  };
}

/// اسم الدفعة زي ما العميل بيشوفه بالظبط (نفس أسماء تطبيق العميل).
String paymentKindAr(String? kind) => switch (kind) {
      'deposit' => 'الدفعة الأولى',
      'making' => 'دفعة التصنيع',
      'delivery' => 'دفعة التسليم',
      'balance' => 'الباقي',
      _ => 'دفعة',
    };

/// إمتى بتتستحق — نفس كلام تطبيق العميل.
String paymentKindWhenAr(String? kind) => switch (kind) {
      'deposit' => 'عند الاعتماد',
      'making' => 'وقت التصنيع',
      'delivery' => 'عند التسليم',
      _ => '',
    };


/// اسم المرحلة بالعربي. القاعدة فيها أسماء المراحل في `production_stage_defs`،
/// لكن لو صف ناقص أو الاسم مش متحمّل مينفعش الشاشة تعرض مفتاح إنجليزي
/// زي `finishing` للمستخدم — دي خريطة احتياطية للمراحل الخمسة.
/// ترتيب المراحل الثابت. عمود `position` في القاعدة مش موثوق (اتلاقى
/// معكوس على الديف)، والمفاتيح هي الحقيقة: ورشة → تصنيع → تشطيب → تجميع → تسليم.
const stageOrderKeys = [
  'manufacturing',
  'finishing',
  'handover',
];

/// رتبة المرحلة: ٠ للأولى … ٤ للأخيرة، و٩٩ لأي مفتاح مش معروف.
int stageRankAr(String? key) {
  final i = stageOrderKeys.indexOf(key ?? '');
  return i < 0 ? 99 : i;
}

String stageNameAr(String? key) => switch (key) {
      'manufacturing' => 'تصنيع',
      'finishing' => 'تشطيب',
      'handover' => 'تسليم',
      _ => key ?? '—',
    };


/// اسم الإجراء في سجل الإجراءات بالعربي.
///
/// السجل بيخزن اسم الدالة أو العملية (`staff_record_delivery`)، والمدير
/// مينفعش يقرا اسم إنجليزي في شاشة عربية. أي إجراء مش في الخريطة بيتعرض
/// زي ما هو — عشان مايتخفيش عن المدير إجراء جديد.
String auditActionAr(String? action) {
  const map = <String, String>{
    'staff_update_unit': 'تعديل مواصفات وحدة',
    'staff_record_delivery': 'تسجيل تسليم',
    'staff_request_delivery_review': 'طلب مراجعة تسليم فيه باقي',
    'staff_review_unpaid_delivery': 'مراجعة تسليم فيه باقي',
    'staff_decide_unpaid_delivery': 'قرار تسليم فيه باقي',
    'staff_create_quote': 'إنشاء عرض سعر',
    'staff_save_quote': 'حفظ عرض سعر',
    'staff_send_quote': 'إرسال عرض سعر',
    'staff_new_quote_version': 'نسخة عرض جديدة',
    'staff_set_item_check': 'فحص إتاحة بند',
    'staff_review_payment_proof': 'مراجعة إثبات دفع',
    'staff_mark_payment_paid': 'تسجيل دفعة محصّلة',
    'staff_confirm_booking': 'تأكيد حجز',
    'staff_record_stage': 'تسجيل مرحلة',
    'staff_set_warranty': 'تحديد الضمان',
    'staff_close_task': 'إغلاق مهمة',
    'staff_ack_review_reply': 'تأكيد رد العميل',
    'staff_update_complaint': 'تحديث شكوى',
    'admin_create_staff': 'إنشاء حساب موظف',
    'admin_update_staff': 'تعديل حساب موظف',
    'submit_order_review': 'حفظ مراجعة فنية',
    'issue_order_contract': 'إصدار عقد',
    'transition_request_status': 'تغيير حالة طلب',
    'reject_request': 'إرجاع طلب للعميل',
    'create_order_stage': 'تسجيل مرحلة',
    'request_password_reset': 'طلب إعادة تعيين كلمة السر',
    'resolve_password_reset': 'تنفيذ إعادة تعيين كلمة السر',
  };
  final key = (action ?? '').trim();
  if (key.isEmpty) return '—';
  return map[key] ?? key;
}


/// مفاتيح الأدوار بترتيب العرض. الاسم العربي بيجي من [staffRoleAr] —
/// نسخة واحدة، ومفيش شاشة بتكتب الأسماء لوحدها.
const List<String> kStaffRoleKeys = [
  'owner',
  'management',
  'expert',
  'customer_service',
  'carpenter',
  'workshop_worker',
  'resources',
];


/// اسم الجدول في سجل الإجراءات بالعربي — المدير مينفعش يقرا `requests`.
String auditTableAr(String? table) {
  const map = <String, String>{
    'requests': 'الطلبات',
    'request_rooms': 'وحدات الطلب',
    'quotes': 'العروض',
    'quote_versions': 'نسخ العروض',
    'quote_items': 'بنود العرض',
    'order_contracts': 'العقود',
    'order_payments': 'الدفعات',
    'order_stages': 'مراحل التصنيع',
    'deliveries': 'التسليمات',
    'order_warranties': 'الضمانات',
    'order_refunds': 'الاستردادات',
    'staff_members': 'الموظفين',
    'staff_roles': 'أدوار الموظفين',
    'complaints': 'الشكاوى',
    'conversations': 'المحادثات',
    'messages': 'الرسائل',
    'bookings': 'الحجوزات',
    'material_colors': 'الخامات',
    'manufacturers': 'المصنّعين',
    'app_config': 'إعدادات التطبيق',
    'profiles': 'العملاء',
  };
  final key = (table ?? '').trim();
  if (key.isEmpty) return '—';
  return map[key] ?? key;
}


/// اسم الصلاحية بالعربي. أي مفتاح مش معروف بيرجع زي ما هو عشان يبان.
String permissionAr(String permission) {
  const map = {
    'view_purchase_price': 'يشوف سعر الشراء',
    'view_margin': 'يشوف الهامش',
    'manage_catalog': 'يدير الكتالوج',
    'approve_catalog': 'يعتمد الكتالوج',
    'manage_pricing_policies': 'يدير سياسات التسعير',
    'issue_quote': 'يصدر عرض سعر',
    'approve_discount': 'يعتمد الخصم',
    'record_payment': 'يسجّل دفعة',
    'manage_contracts': 'يدير العقود',
    'view_financials': 'يشوف المالية',
    'view_all_customers': 'يشوف كل العملاء',
    'manage_staff': 'يدير الموظفين',
    'publish_stage_photos': 'ينشر مراحل وصور',
    'handle_complaints': 'يتعامل مع الشكاوى',
    'grant_compensation': 'يمنح تعويض',
    'manage_feature_flags': 'يدير مفاتيح الميزات',
    'close_order': 'يقفل الطلب',
  };
  final key = permission.trim();
  return map[key] ?? (key.isEmpty ? '—' : key);
}
