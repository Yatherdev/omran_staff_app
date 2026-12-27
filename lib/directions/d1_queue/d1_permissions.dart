// بوابات الأزرار اللي مالهاش مفتاح مستقل في المصفوفة.
//
// القاعدة اللي المالك قررها: المالك بياخد كل حاجة دايمًا (هو بيقدر يلعب أي
// دور)، وبعده المفتاح الموجود في role_permissions:
//   العقود       → manage_contracts (خبير + مالك) أو view_financials (إدارة + مالك)
//   تسجيل التسليم → manage_production (نجار) + المالك
//   إغلاق مهمة    → manage_production (نجار) + المالك
//   تأكيد الرد    → review_order (نجار + خبير) + المالك
//   تسجيل مرحلة   → publish_stage_photos (نجار) + المالك
//   تعديل التأخير → manage_production أو view_all_orders + المالك
//                    (نفس شرط staff_set_stage_schedule في القاعدة)
// مفيش مفتاح جديد ومفيش تعديل قاعدة.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../presentation/staff/auth/staff_session.dart';

/// المفتاح هو الحكم الوحيد. المالك مالوش استثناء هنا: هو بيشوف بس،
/// ولو عايز يعمل حاجة بيدخل الدور من «تبديل الدور» وساعتها بتيجي
/// صلاحيات الدور ده من القاعدة.
bool _ownerOr(WidgetRef ref, String permission) {
  final session = staffSessionNow(ref);
  if (session == null) return false;
  return session.can(permission);
}

/// العقود: خبير + إدارة + مالك.
bool canViewContracts(WidgetRef ref) {
  final session = staffSessionNow(ref);
  if (session == null) return false;
  return session.can('manage_contracts') ||
      session.can('view_financials');
}

/// تسجيل التسليم: النجار + المالك. الخبير بيشوف البيانات بس.
bool canRecordDelivery(WidgetRef ref) => _ownerOr(ref, 'manage_production');

/// إغلاق مهمة الورشة: النجار + المالك.
bool canCloseTask(WidgetRef ref) => _ownerOr(ref, 'manage_production');

/// تأكيد الرد على العميل: النجار + الخبير + المالك.
bool canAckReviewReply(WidgetRef ref) => _ownerOr(ref, 'review_order');

/// تسجيل مرحلة في الورشة: النجار + المالك.
bool canRecordStage(WidgetRef ref) => _ownerOr(ref, 'publish_stage_photos');

/// تعديل موعد/سبب تأخير المرحلة: نفس شرط دالة القاعدة بالظبط.
bool canEditStageSchedule(WidgetRef ref) {
  final session = staffSessionNow(ref);
  if (session == null) return false;
  // تعديل موعد المرحلة شغل ورشة: النجار بس (أو اللي بيمثّل النجار).
  return session.can('manage_production') ||
      session.can('transition_order_stage');
}
