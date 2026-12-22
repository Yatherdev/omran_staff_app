import '../../core/num_parse.dart';
// اتجاه ١ — حسابات الفلوس في مكان واحد.
//
// حالات دفعة الطلب في الداتابيز: due / under_review / paid / rejected / cancelled.
// كل صف بيتحسب في عدّاد واحد بس، عشان مجموع العدادات يساوي مجموع الصفوف دايمًا،
// والتوزيع (الفلوس جت إزاي) يساوي اللي اتحصّل بالظبط.

/// الحالات اللي بقت فلوس في الخزنة.
const d1PaidStates = ['paid'];

/// الحالات اللي مستنية مراجعة الموظف.
const d1ReviewStates = ['under_review'];

/// الحالات اللي اترفضت.
const d1RejectedStates = ['rejected'];

/// الحالات اللي لسه مستحقة (أو اتلغت) — مش فلوس اتحصّلت.
const d1DueStates = ['due', 'cancelled'];

double d1AmountOf(Map<String, dynamic> row) {
  final pay = row['payment'];
  final v = row['amount_egp'] ??
      row['amount'] ??
      (pay is Map ? pay['amount_egp'] : null);
  return numOrNull(v) ?? 0;
}

double d1SumOf(List<Map<String, dynamic>> rows, List<String> states) {
  var total = 0.0;
  for (final r in rows) {
    if (!states.contains('${r['state'] ?? ''}')) continue;
    total += d1AmountOf(r);
  }
  return total;
}

/// مجموع كل الصفوف، أيًا كانت حالتها.
double d1SumAll(List<Map<String, dynamic>> rows) {
  var total = 0.0;
  for (final r in rows) {
    total += d1AmountOf(r);
  }
  return total;
}

/// مجموع اللي اتحصّل لكل طريقة دفع.
Map<String, double> d1ByMethod(
  List<Map<String, dynamic>> rows,
  String Function(String) methodAr,
) {
  final out = <String, double>{};
  for (final r in rows) {
    if (!d1PaidStates.contains('${r['state'] ?? ''}')) continue;
    final raw = '${r['method'] ?? ''}';
    final label = methodAr(raw);
    final key = label.isEmpty || label == '—' ? 'غير محدد' : label;
    out[key] = (out[key] ?? 0) + d1AmountOf(r);
  }
  return out;
}

bool _close(double a, double b) => (a - b).abs() < 0.5;

/// بيتأكد إن أرقام الشاشة متسقة. بيرجع رسالة الخطأ، أو null لو كل حاجة سليمة.
String? d1MoneyInvariant(
  List<Map<String, dynamic>> rows,
  Map<String, double> byMethod,
) {
  final paid = d1SumOf(rows, d1PaidStates);
  final review = d1SumOf(rows, d1ReviewStates);
  final rejected = d1SumOf(rows, d1RejectedStates);
  final due = d1SumOf(rows, d1DueStates);
  final all = d1SumAll(rows);
  if (!_close(paid + review + rejected + due, all)) {
    return 'مجموع العدادات (${paid + review + rejected + due}) '
        'مش مساوي لمجموع الصفوف ($all)';
  }
  final dist = byMethod.values.fold<double>(0, (a, b) => a + b);
  if (!_close(dist, paid)) {
    return 'التوزيع ($dist) مش مساوي اللي اتحصّل ($paid)';
  }
  return null;
}
