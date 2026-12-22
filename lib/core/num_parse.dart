// قراءة الأرقام اللي بتيجي من القاعدة أو من JSON.
//
// PostgREST بيرجّع `numeric` و`bigint` أحيانًا كـ String (عشان الدقة)، والكود
// اللي بيعمل `as num` بيرمي `type 'String' is not a subtype of type 'num'`
// ويكسر الشاشة. كل قراءة رقم في التطبيق بتعدّي من هنا: num أو String أو null،
// مع قص المسافات والفاصلات، وقيمة افتراضية واضحة.

/// رقم من أي شكل (num / String / null) — أو null لو مش رقم.
double? numOrNull(Object? value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) {
    final clean = value.trim().replaceAll(',', '').replaceAll('٬', '');
    if (clean.isEmpty) return null;
    return double.tryParse(clean);
  }
  return null;
}

/// رقم من أي شكل، وبيرجع [fallback] لو القيمة مش رقم.
double numOr(Object? value, [double fallback = 0]) =>
    numOrNull(value) ?? fallback;

/// عدد صحيح من أي شكل (بيقرّب للأقرب) — أو null لو مش رقم.
int? intOrNull(Object? value) {
  final n = numOrNull(value);
  return n == null ? null : n.round();
}

/// عدد صحيح من أي شكل، وبيرجع [fallback] لو القيمة مش رقم.
int intOr(Object? value, [int fallback = 0]) => intOrNull(value) ?? fallback;

/// منطقي من أي شكل (bool أو 'true'/'false' أو 1/0).
bool boolOr(Object? value, [bool fallback = false]) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final v = value.trim().toLowerCase();
    if (v == 'true' || v == 't' || v == '1') return true;
    if (v == 'false' || v == 'f' || v == '0') return false;
  }
  return fallback;
}
