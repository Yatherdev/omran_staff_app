// Copied from omran/lib/core/formatters.dart on 2026-12-08. Keep in sync by hand — see SHARED_CODE.md.
/// Shared formatters for the order journey. Money stays Western digits;
/// dates, times and counts use Arabic-Indic numerals (spec 3h).
library;

import 'num_parse.dart';

/// Western -> Arabic-Indic digits. Convert at the edge only (auth spec 3h):
/// never inside a widget twice, never on an email, phone or password.
String toArabicDigits(String s) => s.replaceAllMapped(
      RegExp('[0-9]'),
      (m) => String.fromCharCode(m.group(0)!.codeUnitAt(0) - 0x30 + 0x0660),
    );

String _arDigits(String s) => toArabicDigits(s);

/// 2026-12-07 -> «٧ ديسمبر ٢٠٢٦»
String formatDateAr(String? iso) {
  if (iso == null || iso.isEmpty) return '';
  final d = DateTime.tryParse(iso);
  if (d == null) return '';
  const months = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];
  return _arDigits('${d.day} ${months[d.month - 1]} ${d.year}');
}

/// ISO -> «١٨ ديسمبر» لو نفس السنة الحالية، و«١٨ ديسمبر ٢٠٢٥» لو سنة تانية.
/// بيستخدم في سطور مختصرة عشان السنة ماتاكلش مساحة السطر.
String formatDateArShort(String? iso) {
  final full = formatDateAr(iso);
  if (full.isEmpty) return '';
  final d = DateTime.tryParse(iso!);
  if (d == null) return full;
  if (d.year == DateTime.now().year) {
    const months = [
      'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
      'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
    ];
    return _arDigits('${d.day} ${months[d.month - 1]}');
  }
  return full;
}

/// ISO -> «٥ ديسمبر ٢٠٢٦» أو شرطة لو مفيش تاريخ.
String formatDateArOr(String? iso, [String fallback = '—']) {
  final d = formatDateAr(iso);
  return d.isEmpty ? fallback : d;
}

/// ISO -> «٣:٤٠ م»
String formatTimeAr(String? iso) {
  if (iso == null || iso.isEmpty) return '';
  final d = DateTime.tryParse(iso);
  if (d == null) return '';
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return _arDigits('$h:$m ${d.hour < 12 ? 'ص' : 'م'}');
}

String formatCountAr(num? n) => n == null ? '' : _arDigits('$n');

/// عدّاد على مقاس العرض الكبير. «٠» في الخط العربي نقطة و«١» شرطة، فالاتنين
/// دول بيتكتبوا كلام («مفيش» و«واحد») والباقي بيفضل أرقام عربية زي ما هو.
/// النصوص الصغيرة والمبالغ مش بتستعمل الدالة دي — بيفضلوا عربيّ زي ما هم.
String formatBigCountAr(num? n) {
  final v = n ?? 0;
  if (v == 0) return 'مفيش';
  if (v == 1) return 'واحد';
  return _arDigits('$v');
}

/// عدد الفتحات في يوم عمل من `workshop_working_hours`:
/// من `opens_at` لـ`closes_at` كل `slot_minutes` دقيقة. «—» لو اليوم مقفول.
String slotsPerDay(Object? opensAt, Object? closesAt, Object? slotMinutes) {
  int? mins(Object? t) {
    final parts = (t?.toString() ?? '').split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return h * 60 + m;
  }

  final from = mins(opensAt);
  final to = mins(closesAt);
  final len = intOrNull(slotMinutes);
  if (from == null || to == null || len == null || len <= 0) return '—';
  final count = (to - from) ~/ len;
  return count <= 0 ? '—' : formatCountAr(count);
}

/// تاريخ من غير وقت بصيغة الداتابيز `yyyy-mm-dd`.
String isoDateOnly(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// Western digits + thousands separator + ج.م
String formatEgp(num? amount) {
  if (amount == null) return '';
  return '${_groupWithComma(amount.round().toString())} ج.م';
}

/// LTR isolate marks so dimension strings like 300x260x60 never reverse.
String ltrIsolate(String text) => '\u2066$text\u2069';

// ---------------------------------------------------------------------------
// Staff app: all UI numbers are Arabic-Indic, thousands separator «٬» and
// decimal separator «٫» (staff spec GLOBAL COPY RULES).
// ---------------------------------------------------------------------------

const String _arabicDecimal = '٫';

/// تجميع الآلاف بفاصلة عادية: 156000 → «156,000».
String _groupWithComma(String intPart) {
  final buf = StringBuffer();
  for (var i = 0; i < intPart.length; i++) {
    if (i > 0 && (intPart.length - i) % 3 == 0) buf.write(',');
    buf.write(intPart[i]);
  }
  return buf.toString();
}

/// 65400 -> «٦٥,٤٠٠»; 1234.5 -> «١,٢٣٤٫٥» (Arabic-Indic digits, comma grouping).
/// بيلزق أجزاء بفاصل بينهم، وبيتجاهل أي جزء فاضي أو null.
/// الفايدة: ما نطبعش كلمة «null» على الشاشة لما حقل يبقى ناقص.
String joinParts(List<Object?> parts, {String sep = ' · '}) {
  final clean = parts
      .map((p) => p == null ? '' : p.toString().trim())
      .where((s) => s.isNotEmpty);
  return clean.join(sep);
}

/// مقاس بالسنتيمتر بأرقام عربية: ٢٤٠ أو ٢٤٠٫٥ (من غير فواصل آلاف).
String dimensionAr(num? v) {
  if (v == null) return '';
  final d = v.toDouble();
  final text = d == d.roundToDouble() ? d.toInt().toString() : d.toString();
  return toArabicDigits(text);
}

/// «٢٤٠ × ٦٠ × ٢٢٠» — بيتجاهل أي مقاس ناقص.
String sizeAr(num? width, num? depth, num? height) => [width, depth, height]
    .where((v) => v != null)
    .map((v) => dimensionAr(v))
    .join(' × ');

String formatNumberAr(num? n, {int decimals = 0}) {
  if (n == null) return '';
  var s = n.toStringAsFixed(decimals);
  final dot = s.indexOf('.');
  final intPart = dot < 0 ? s : s.substring(0, dot);
  final fracPart = dot < 0 ? '' : s.substring(dot + 1);
  // فاصل الآلاف فاصلة عادية «,» زي ١٥٦,٠٠٠ (قرار أحمد).
  var out = _groupWithComma(intPart);
  if (fracPart.isNotEmpty) {
    out += _arabicDecimal + toArabicDigits(fracPart);
  }
  return toArabicDigits(out);
}

/// Money for staff screens: «٦٥,٤٠٠ ج.م» with Arabic-Indic digits.
///
/// المسافة قبل «ج.م» غير قابلة للكسر (U+00A0) زي تطبيق العميل بالحرف
/// (`cust_main/lib/core/formatters.dart:114`): من غيرها الوحدة بتنزل لوحدها
/// سطر تاني، وبتتقري كأن الرقم ناقص.
String formatEgpAr(num? amount) {
  if (amount == null) return '';
  return '${formatNumberAr(amount)}\u00A0ج.م';
}

/// Percent for staff screens: «٪٤٠», «٪٣٫٥».
String formatPercentAr(num? n, {int decimals = 0}) {
  if (n == null) return '';
  return '٪${formatNumberAr(n, decimals: decimals)}';
}
