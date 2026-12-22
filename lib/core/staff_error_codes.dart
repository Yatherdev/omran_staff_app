/// أكواد الأخطاء اللي الخادم بيرفعها، ورسالتها بالعربي.
///
/// نفس خريطة تطبيق العميل بالحرف (`kProjectCodes`) — عشان الموظف والعميل
/// يقراوا نفس الكلام لنفس الخطأ، وأي كود جديد يتضاف في الاتنين مع بعض.
library;

const Map<String, String> kStaffErrorCodes = <String, String>{
  // تعديل مواصفات الوحدة (staff_update_unit)
  'bad_specs': 'المواصفات مش مظبوطة — راجع الحقول وجرّب تاني.',
  'bad_measurement': 'المقاس لازم يكون رقم أكبر من صفر وأقل من ١٠ متر.',
  'unknown_field': 'في حقل مش معروف في المواصفات — حدّث الصفحة وجرّب تاني.',
  'bad_needs': 'قايمة الاحتياجات مش مظبوطة.',
  'bad_kitchen': 'بيانات المطبخ مش مظبوطة.',
  'notes_too_long': 'الملاحظات طويلة — أقصى ٢٠٠٠ حرف.',
  'unit_not_found': 'الوحدة دي مش موجودة في الطلب — ارجع للطلب وحدّث.',
  'pay_split_missing': 'العرض محتاج نسب الدفعات قبل الاعتماد. كلّم الفريق.',
  'pay_split_not_100': 'نسب الدفعات مش مظبوطة على العرض. كلّم الفريق.',
  'pay_split_zero_stage': 'فيه دفعة نسبتها صفر. كلّم الفريق قبل ما تعتمد.',
  'deposit_missing': 'مفيش دفعة مقدمة محددة على العرض. كلّم الفريق.',
  'payment_not_payable': 'الدفعة دي مش قابلة للدفع في حالتها الحالية. افتح صفحة دفعات الطلب.',
  'no_outstanding': 'مفيش مبلغ مستحق عليك دلوقتي.',
  'not_cash_payment': 'الدفعة دي مش دفع كاش في الورشة.',
  'slot_full': 'الميعاد ده اتملى. اختار ميعاد تاني.',
  'slot_not_free': 'الميعاد ده مش متاح. اختار ميعاد تاني.',
  'slot_taken': 'الميعاد ده اتحجز. اختار ميعاد تاني.',
  'slot_in_past': 'الميعاد ده فات. اختار ميعاد جديد.',
  'visit_in_past': 'ميعاد الزيارة فات. اختار ميعاد جديد.',
  'booking_exists': 'فيه حجز قايم بالفعل على الطلب ده.',
  'visit_not_cancellable': 'مش بنقدر نلغي الزيارة دي دلوقتي. كلّم الفريق.',
  'bad_date': 'التاريخ مش مقبول. اختار تاريخ تاني.',
  'offer_expired': 'العرض ده انتهت صلاحيته.',
  'offer_not_open': 'العرض ده مش مفتوح للاعتماد دلوقتي.',
  'not_current_offer': 'العرض ده مش آخر نسخة. افتح أحدث عرض.',
  'quote_locked': 'العرض مقفول بعد الاعتماد. أي تعديل يبقى طلب تغيير.',
  'quote_already_sent': 'العرض اتبعت خلاص للعميل.',
  'quote_not_found': 'مش لاقيين العرض ده.',
  'quote_required': 'محتاج عرض سعر معتمد الأول.',
  'quote_has_no_items': 'العرض مفيهوش بنود. كلّم الفريق.',
  'quote_total_is_zero': 'إجمالي العرض صفر. كلّم الفريق.',
  'quote_not_accepted': 'العرض مش معتمد لسه.',
  'quote_not_cancellable': 'مش بنقدر نلغي العرض ده دلوقتي.',
  'version_not_found': 'نسخة العرض دي مش موجودة.',
  'version_not_open': 'نسخة العرض دي مش مفتوحة.',
  'terms_required': 'لازم توافق على الشروط الأول.',
  'request_not_found': 'مش لاقيين الطلب ده.',
  'request_already_submitted': 'الطلب ده اتبعت خلاص.',
  'category_required': 'اختار نوع الطلب الأول.',
  'required_photos_missing': 'فيه صور مطلوبة ناقصة.',
  'work_type_required': 'اختار نوع الشغل الأول.',
  'photo_not_found': 'الصورة دي مش موجودة.',
  'draft_exists': 'فيه مسودة قايمة بالفعل للطلب ده.',
  'not_draft': 'الطلب ده مش مسودة.',
  'media_required': 'لازم صورة أو مرفق مع الرسالة دي.',
  'bad_storage_path': 'مش قادرين نرفع الملف ده. جرّب صورة تانية.',
  'change_pending': 'فيه طلب تغيير مفتوح بالفعل.',
  'change_already_pending': 'فيه طلب تغيير مفتوح بالفعل.',
  'not_waiting_for_customer': 'الطلب مش مستني ردك دلوقتي.',
  'not_under_review': 'الطلب مش تحت المراجعة دلوقتي.',
  'not_pending_review': 'الطلب مش في انتظار المراجعة دلوقتي.',
  'already_decided': 'القرار ده اتاخد قبل كده.',
  'already_resolved': 'الحالة دي اتحلت قبل كده.',
  'already_recorded': 'اتسجل قبل كده.',
  'already_rated': 'قيّمت المحادثة دي قبل كده.',
  'verification_already_pending': 'فيه طلب تحقق مفتوح بالفعل.',
  'cannot_cancel_at_this_stage': 'مش بنقدر نلغي الطلب في المرحلة دي. كلّم الفريق.',
  'cannot_reject_at_this_stage': 'مش بنقدر نرفض في المرحلة دي.',
  'contract_not_open': 'العقد مش مفتوح للتوقيع دلوقتي.',
  'contract_not_found': 'مش لاقيين العقد.',
  'err_no_contract': 'مفيش عقد على الطلب ده لسه.',
  'err_stage_limit': 'مش بنقدر ننقل للمرحلة دي دلوقتي.',
  'forbidden': 'مش مسموح لك بالإجراء ده.',
  'not_allowed': 'مش مسموح لك بالإجراء ده.',
  'not_owner': 'الطلب ده مش بتاعك.',
  'not_request_owner': 'الطلب ده مش بتاعك.',
  'not_your_request': 'الطلب ده مش بتاعك.',
  'not_staff': 'الإجراء ده للفريق بس.',
  'not_authenticated': 'لازم تسجل دخول تاني.',
  'forbidden_columns': 'مش مسموح لك بالإجراء ده.',
  'not_found': 'الحاجة دي مش موجودة.',
  'bad_status': 'الحالة اتغيرت. افتح الصفحة تاني.',
  'bad_transition': 'الخطوة دي مش متاحة في الحالة الحالية.',
  'bad_state': 'الحالة اتغيرت. افتح الصفحة تاني.',
  'bad_action': 'الإجراء ده مش متاح دلوقتي.',
  'bad_kind': 'نوع غير معروف. كلّم الفريق.',
  'bad_method': 'طريقة الدفع دي مش متاحة.',
  'bad_stage': 'المرحلة دي مش معروفة.',
  'bad_path': 'المسار ده مش صحيح.',
  'bad_position': 'الموضع ده مش صحيح.',
  'bad_rating': 'التقييم لازم يكون من ١ لـ ٥.',
  'bad_topic': 'الموضوع ده مش متاح.',
  'bad_decision': 'القرار ده مش متاح.',
  'bad_deposit_percent': 'نسبة المقدم مش مظبوطة.',
  'one_room_per_request': 'الطلب الواحد بياخد أوضة واحدة. ابدأ طلب جديد للأوضة التانية.',
  'warranty_months_out_of_range': 'مدة الضمان لازم تكون من ٦ شهور لـ٥ سنين.',
  'note_required': 'لازم تكتب ملاحظة.',
  'body_required': 'لازم تكتب رسالة.',
  'empty_reply': 'لازم تكتب رد.',
  'authoriser_and_reason_required': 'لازم سبب وموافقة.',
  'reason_required': 'رفض إثبات الدفع محتاج سبب مكتوب — العميل بيشوفه.',
  'cannot_deactivate_self': 'مش من حقك توقف حسابك إنت.',
  'last_owner': 'ده آخر مالك نشط — إيقافه بيقفل النظام على الكل.',
  'password_too_short': 'كلمة السر قصيرة. خليها ٨ حروف على الأقل.',
  'open_orders': 'فيه طلبات مفتوحة على الحساب ده.',
  'no_offer': 'مفيش عرض على الطلب ده لسه.',
  'no_manager_review': 'مفيش مراجعة مدير مطلوبة.',
  'not_closed': 'الحاجة دي لسه مفتوحة.',
  'contract is frozen': 'العقد مقفول بعد التوقيع. أي تعديل يبقى طلب تغيير.',
  'payment not found or already paid': 'الدفعة دي مش موجودة أو اتدفعت بالفعل.',
  'email already registered': 'الإيميل ده مسجل عندنا بالفعل. سجّل دخول أو استخدم إيميل تاني.',
  'invalid role': 'الدور ده مش معروف.',
  'invalid method': 'طريقة الدفع دي مش متاحة.',
  'staff member not found': 'مش لاقيين عضو الفريق ده.',
  'notifications are read-only except read_at': 'الإشعارات للقراءة بس. المسموح تعليمها كمقروءة.',
  'request status changes only through submit-request or staff functions': 'حالة الطلب بتتغير من مسار الإرسال أو من الفريق بس.',
  'approving colors requires approve_catalog': 'مش مسموح لك بالموافقة على الألوان. الإجراء ده لمسؤول الكتالوج.',
  'changing approval_status requires approve_catalog': 'مش مسموح لك بتغيير حالة الاعتماد. الإجراء ده لمسؤول الكتالوج.',
  'password must be at least 8 characters': 'كلمة السر قصيرة. خليها ٨ حروف على الأقل.',
  'email, password (min 8) and valid role required': 'لازم إيميل وكلمة سر ٨ حروف على الأقل ودور صحيح.',
  'forbidden: owner only': 'الإجراء ده لصاحب الطلب بس.',
};

/// خطأ صلاحية من القاعدة (RLS / permission denied). ده مش عطل: الشاشة
/// بتكمّل من غير البيانات المحمية، زي الأول بالحرف.
bool staffErrorIsPermission(Object error) {
  if (error.runtimeType.toString() == 'PostgrestException') {
    final dyn = error as dynamic;
    if ((dyn.code ?? '').toString() == '42501') return true;
  }
  final text = error.toString();
  return text.contains('42501') ||
      text.contains('row-level security') ||
      text.contains('permission denied');
}

/// جدول/عمود مش موجود في القاعدة (ميجريشن لسه ما اشتغلتش). ده كمان مش عطل
/// بيمنع الشغل — بنكمّل بالبيانات اللي عندنا.
bool staffErrorIsMissingSchema(Object error) {
  if (error.runtimeType.toString() == 'PostgrestException') {
    final dyn = error as dynamic;
    final code = (dyn.code ?? '').toString();
    if (code == '42P01' || code == 'PGRST205') return true;
  }
  final text = error.toString();
  return text.contains('42P01') ||
      text.contains('PGRST205') ||
      text.contains('does not exist');
}
