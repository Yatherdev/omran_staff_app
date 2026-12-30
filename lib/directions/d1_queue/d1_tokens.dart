// اتجاه ١ — «الطابور»: كل شاشة بتجاوب «إيه اللي المفروض أعمله دلوقتي؟».
//
// المنطق مختلف، مش الألوان: نفس هوية الرئيسية (جوزي + رمادي دافي + كروت
// بيضا)، بس الترتيب والتنقل مبنيين على أولوية الشغل مش على قوائم.
//
// الملف ده فيه المقاسات الخاصة بالاتجاه بس. الألوان والخط من
// core/theme/app_colors.dart و app_typography.dart زي باقي التطبيق.

import '../../core/formatters.dart';


abstract final class D1 {
  /// مسافة الشاشة الجانبية (نفس قاعدة الرئيسية).
  static const double gutter = 16;

  /// ارتفاع سطر «الخطوة الجاية» اللي بيفضل ثابت تحت.
  static const double nextActionHeight = 64;

  /// نصف قطر الكروت في الاتجاه (نفس كارت الرئيسية).
  static const double radius = 10;

  /// أقصى عرض للمحتوى — نفس قاعدة الرئيسية عشان الشاشة ماتفرش.
  static const double contentMax = 1100;

  /// مسافة بين أقسام الشاشة.
  static const double gap = 12;
}

/// خطوة واحدة في مسار الطلب — بتتعلّم (تمّت/حالية/جاية).
enum D1StepState { done, current, next }

class D1Step {
  const D1Step(this.label, this.state);
  final String label;
  final D1StepState state;
}

/// أولوية صف في الطابور — الرقم الأصغر بيظهر الأول.
class D1Priority {
  const D1Priority({
    required this.score,
    required this.label,
    required this.reason,
    required this.action,
  });

  /// ٠ = مستني مني دلوقتي، وكل ما يكبر بيقلّ الاستعجال.
  final int score;
  final String label;
  final String reason;
  final String action;
}

/// أعلى أولوية: متأخر > مستني رد مني > محتاج تسعير > شغال > مفيش إجراء.
D1Priority d1PriorityOf({
  required bool isLate,
  required int daysLate,
  required String status,
  required double total,
  required double paid,
  required DateTime? lastMessageAt,
  required DateTime? staffFirstActionAt,
}) {
  if (isLate) {
    return D1Priority(
      score: 0,
      label: 'متأخر',
      reason: daysLate > 0 ? 'فات الموعد ${formatNumberAr(daysLate)} يوم' : 'فات الموعد',
      action: 'كلّم العميل وحدّد موعد جديد',
    );
  }
  switch (status) {
    case 'new':
    case 'submitted':
      return const D1Priority(
        score: 1,
        label: 'جديد',
        reason: 'محدش رد على العميل لسه',
        action: 'راجع الطلب وابعت له رد',
      );
    case 'awaiting_customer':
      return const D1Priority(
        score: 3,
        label: 'مستني العميل',
        reason: 'مستني رد العميل — مش مستني منك حاجة',
        action: 'ابعت تذكير',
      );
    case 'quoted':
      return D1Priority(
        score: 2,
        label: 'عرض سعر',
        reason: total > 0 ? 'العرض اتبعت، مستني موافقة' : 'محتاج تسعير',
        action: total > 0 ? 'تابع مع العميل' : 'افتح عرض السعر',
      );
    case 'contracted':
    case 'in_production':
      return D1Priority(
        score: paid > 0 ? 4 : 2,
        label: 'شغال',
        reason: paid > 0 ? 'الدفعة وصلت' : 'محتاج تحصيل ٤٠٪',
        action: paid > 0 ? 'تابع المرحلة' : 'سجّل الدفعة',
      );
    case 'ready_for_delivery':
      return const D1Priority(
        score: 2,
        label: 'جاهز للتسليم',
        reason: 'العميل مستني التسليم',
        action: 'رتّب التسليم',
      );
    case 'delivered':
      return const D1Priority(
        score: 9,
        label: 'اتسلّم',
        reason: 'خلص',
        action: 'مفيش إجراء',
      );
    default:
      return D1Priority(
        score: 5,
        label: status.isEmpty ? 'غير معروف' : d1StatusAr(status),
        reason: 'راجع الطلب',
        action: 'افتح الطلب',
      );
  }
}

/// الطلب «خلص»: اتسلّم أو اتقفل أو اتلغى أو اترفض.
/// الطلبات دي مابتقعدش في قايمة الشغل.
bool d1OrderIsDone(String status) =>
    const {'delivered', 'closed', 'cancelled', 'rejected'}.contains(status);

/// ترجمة الحالات الخام اللي بتيجي من القاعدة لعربي مفهوم.
/// أي حالة مش معروفة بترجع زي ما هي — عشان تبان ونصلحها.
String d1StatusAr(String raw) {
  const map = {
    'open': 'مفتوح',
    'closed': 'مقفول',
    'pending': 'مستني',
    'approved': 'مقبول',
    'rejected': 'مرفوض',
    'paid': 'مدفوع',
    'unpaid': 'غير مدفوع',
    'new': 'جديد',
    'done': 'خلص',
    'sent': 'متبعت',
    'accepted': 'مقبول',
    'draft': 'مسودة',
    'expired': 'منتهي',
    'cancelled': 'ملغي',
    'under_review': 'تحت المراجعة',
    'awaiting_customer': 'مستني العميل',
    'in_production': 'في التصنيع',
    'ready_for_delivery': 'جاهز للتسليم',
    'delivered': 'اتسلّم',
    'contracted': 'متعاقد عليه',
    'quoted': 'عرض سعر',
    'partial': 'جزئي',
    'pending_review': 'مستني المراجعة',
    'ready': 'جاهز',
    'confirmed': 'مؤكد',
    'completed': 'خلص',
    'in_progress': 'شغال',
    'in_review': 'تحت المراجعة',
    'manufacturing': 'تصنيع',
    'finishing': 'تشطيب',
    'handover': 'تسليم',
    'scheduled': 'محدد',
    'no_show': 'محدش جه',
    'delayed': 'متأخر',
    'overdue': 'فات موعده',
    'submitted': 'متبعت',
    'requested': 'مطلوب',
    'resolved': 'اتحل',
    'uploaded': 'مرفوع',
    'active': 'شغّال',
    'inactive': 'موقوف',
    'retired': 'مسحوب',
    'discontinued': 'مش بينتج',
    'superseded': 'اتبدل',
    'verification_requested': 'مستني تحقق',
    'awaiting_contract': 'مستني العقد',
    'pending_quote': 'مستني عرض سعر',
    'payment_verified': 'الدفع اتأكد',
    'waiting_customer': 'مستني العميل',
    'waiting_staff': 'مستني الموظف',
    'negotiating': 'تفاوض',
    'parsed': 'اتقرأ',
    'failed': 'فشل',
    'due': 'مستحق',
    'upcoming': 'جاي',
  };
  final key = raw.trim().toLowerCase();
  final hit = map[key];
  if (hit != null) return hit;
  // ممنوع تطلع قيمة إنجليزية للعرض — اللي مش معروف بيتكتب «—».
  final latin = RegExp(r'[A-Za-z]');
  return latin.hasMatch(key) ? '—' : raw;
}

/// نوع الموعد/الحجز بالعربي.
String d1BookingKindAr(String raw) => switch (raw.trim().toLowerCase()) {
      'measurement' || 'visit' || 'inspection' => 'معاينة',
      'delivery' => 'تسليم',
      'installation' => 'تركيب',
      'pickup' => 'استلام',
      'consultation' => 'استشارة',
      _ => d1StatusAr(raw),
    };

/// طريقة الدفع بالعربي.
String d1MethodAr(String raw) => switch (raw.trim().toLowerCase()) {
      'instapay' => 'إنستاباي',
      'cash' => 'كاش',
      'transfer' || 'bank_transfer' || 'bank' => 'تحويل بنكي',
      'wallet' || 'vodafone_cash' => 'محفظة',
      'cash_at_workshop' => 'كاش في الورشة',
      'card' => 'بطاقة',
      _ => d1StatusAr(raw),
    };

/// أنواع المهام الحقيقية (tasks.type) بالعربي — العمود اسمه type مش kind.
String d1TaskTypeAr(String raw) {
  const map = {
    'new_request': 'طلب جديد',
    'payment_proof': 'إثبات دفع للمراجعة',
    'payment_due': 'دفعة مستحقة',
    'chat_message': 'رسالة عميل',
    'complaint_opened': 'شكوى جديدة',
    'booking_requested': 'طلب حجز',
    'inspection_requested': 'طلب معاينة',
    'inspection_cancelled': 'معاينة اتلغت',
    'quote_after_inspection': 'عرض سعر بعد المعاينة',
    'inspection_proposed': 'ميعاد معاينة مقترح',
    'inspection_done': 'معاينة خلصت',
    'contract_signed': 'عقد متوقع',
    'contract_issue': 'عقد مستني إصدار',
    'delivery_done': 'تسليم تم',
    'delivery_rated': 'تقييم تسليم',
    'change_answered': 'رد على تعديل',
    'quote_accepted': 'عرض سعر مقبول',
    'quote_rejected': 'عرض سعر مرفوض',
    'review_reply': 'رد على مراجعة',
    'final_payment_record_delivery': 'سجّل التسليم',
    'final_payment_start_production': 'ابدأ التصنيع',
    'final_payment_move_to_delivery': 'حرّك الطلب للتسليم',
  };
  final key = raw.trim().toLowerCase();
  final hit = map[key];
  if (hit != null) return hit;
  return RegExp(r'[A-Za-z]').hasMatch(key) ? 'مهمة' : raw;
}
