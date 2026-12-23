// المسجلين: قراءة واحدة من `profiles` — نفس الجدول اللي تطبيق العميل بيكتب
// فيه وقت التسجيل. مفيش جدول جديد ومفيش عمود جديد ومفيش أي جمع بيانات.
//
// السياسة على السيرفر (`profiles_select_staff`) بتسمح لكل موظف نشط يقرا
// profiles، فالمدير والخبير بيقروا نفس الصفوف من غير أي مفتاح خدمة.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/theme.dart';
import '../../data/auth_repository.dart';
import 'auth/staff_session.dart';

/// عميل مسجّل واحد زي ما هو في `profiles`.
class StaffRegisteredCustomer {
  const StaffRegisteredCustomer({
    required this.id,
    required this.name,
    required this.phone,
    required this.createdAt,
  });

  final String id;

  /// `profiles.full_name` — ممكن يبقى فاضي لو العميل مكمّلش بياناته.
  final String name;

  /// `profiles.phone` — بيتعرض زي ما اتسجل، من غير أي تحويل.
  final String phone;

  /// `profiles.created_at` — يوم التسجيل.
  final DateTime? createdAt;
}

/// نتيجة قراءة الشاشة: الإجمالي الحقيقي، وعدد نتايج البحث، والصفوف المعروضة.
class StaffRegistrations {
  const StaffRegistrations({
    required this.total,
    required this.matched,
    required this.rows,
    required this.truncated,
  });

  /// إجمالي العملاء المسجلين في التطبيق — من السيرفر، مش طول القايمة.
  final int total;

  /// عدد اللي طابقوا البحث الحالي. من غير بحث بيساوي [total].
  final int matched;

  final List<StaffRegisteredCustomer> rows;

  /// في مسجلين أكتر من المعروض — الشاشة بتقول كده بدل ما توهّم إن دي القايمة كلها.
  final bool truncated;
}

/// أقصى عدد صفوف بتتعرض مرة واحدة. الإجمالي بيتقرا لوحده، فالرقم الكبير
/// بيفضل صح مهما كان عدد المسجلين.
const int staffRegistrationsPage = 60;

/// العملاء بس — `profiles.kind` مقيّد في القاعدة بـ customer / staff.
const String _customerKind = 'customer';

/// الأدوار اللي بتشوف الشاشة دي: المدير (مالك أو إدارة) والموظف الخبير.
/// أي دور تاني الشاشة مش بتظهرله خالص.
const Set<String> kStaffRegistrationRoles = {'owner', 'management', 'expert'};

/// هل الجلسة دي ليها حق تشوف المسجلين؟ جلسة لسه بتحمّل (null) مابتتحسبش
/// رفض — الحراسة الحقيقية على الأدوار وقت ما الجلسة تكون معروفة.
bool staffCanSeeRegistrations(StaffSession? session) =>
    session == null ||
    session.roles.any(kStaffRegistrationRoles.contains);

/// بينضّف نص البحث قبل ما يتحوّل لفلتر على السيرفر: أي حرف من دول بيغيّر
/// معنى الفلتر (فاصلة، قوس، نسبة، نجمة) بيتشال، فالفلتر يفضل فلتر بحث عادي
/// ومش ممكن يقرا صفوف تانية.
String staffRegistrationSearchTerm(String raw) =>
    raw.replaceAll(RegExp(r'[,()%*\\]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

/// قايمة المسجلين، مفلترة بنص البحث لو موجود.
final staffRegistrationsProvider =
    FutureProvider.family<StaffRegistrations, String>((ref, query) async {
  ref.watch(authStateProvider);
  final client = Supabase.instance.client;
  final term = staffRegistrationSearchTerm(query);

  // الإجمالي: عدّاد من السيرفر على نفس الفلتر بدون بحث.
  final totalRows = await client
      .from('profiles')
      .select('id')
      .eq('kind', _customerKind)
      .limit(1)
      .count(CountOption.exact)
      .timeout(AppTimeout.short);
  final total = totalRows.count;

  // الصفوف: الأحدث تسجيلًا الأول، وبحث بالاسم أو الموبايل على السيرفر
  // عشان البحث يلاقي كل المسجلين مش أول صفحة بس.
  var rowsQuery = client
      .from('profiles')
      .select('id, full_name, phone, created_at')
      .eq('kind', _customerKind);
  if (term.isNotEmpty) {
    final pattern = '%$term%';
    rowsQuery = rowsQuery
        .or('full_name.ilike.$pattern,phone.ilike.$pattern');
  }
  final rawRows = await rowsQuery
      .order('created_at', ascending: false)
      .limit(staffRegistrationsPage + 1)
      .timeout(AppTimeout.short);

  final rows = <StaffRegisteredCustomer>[
    for (final row in rawRows.take(staffRegistrationsPage))
      StaffRegisteredCustomer(
        id: (row['id'] ?? '').toString(),
        name: (row['full_name'] as String?) ?? '',
        phone: (row['phone'] as String?) ?? '',
        createdAt: DateTime.tryParse((row['created_at'] ?? '').toString()),
      ),
  ];
  final truncated = rawRows.length > staffRegistrationsPage;

  // عدد نتايج البحث: من غير بحث هو الإجمالي نفسه، فمفيش قراءة زيادة.
  var matched = total;
  if (term.isNotEmpty) {
    final pattern = '%$term%';
    final matchRows = await client
        .from('profiles')
        .select('id')
        .eq('kind', _customerKind)
        .or('full_name.ilike.$pattern,phone.ilike.$pattern')
        .limit(1)
        .count(CountOption.exact)
        .timeout(AppTimeout.short);
    matched = matchRows.count;
  }

  return StaffRegistrations(
    total: total,
    matched: matched,
    rows: rows,
    truncated: truncated,
  );
});
