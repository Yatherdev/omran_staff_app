/// قواعد الفلوس المشتركة بين شاشات الموظف والمدير.
///
/// الطلب ممكن يكون فيه عرض لكل أوضة، والعميل بيدفع على مجموعهم. أي مكان
/// بيجمع فلوس لازم يعدّي من هنا بدل ما يحسب بنفسه.

/// إجمالي الطلب: مجموع إجماليات النسخ الحالية لكل عروض الطلب.
double sumCurrentVersionTotals(List quotes, List versions) {
  final totalById = <String, double>{
    for (final v in versions)
      if (v is Map) (v['id']?.toString() ?? ''): (v['total'] as num?)?.toDouble() ?? 0,
  };
  var sum = 0.0;
  for (final q in quotes) {
    if (q is! Map) continue;
    final id = q['current_version_id']?.toString();
    if (id == null) continue;
    sum += totalById[id] ?? 0;
  }
  return sum;
}

/// المطلوب دفعه: الدفعات اللي لسه ما اتدفعتش ولا اتلغت.
double unpaidTotal(List payments) {
  var sum = 0.0;
  for (final p in payments) {
    if (p is! Map) continue;
    final state = p['state']?.toString();
    if (state == 'paid' || state == 'cancelled') continue;
    sum += (p['amount_egp'] as num?)?.toDouble() ?? 0;
  }
  return sum;
}

/// المقدمة: دفعة العربون الفعلية، وإلا المقدم المسجّل على العقد، وإلا حساب
/// النسبة على الإجمالي (احتياطي لطلب لسه من غير دفعات).
double depositAmount({
  required List payments,
  Map? contract,
  double? percent,
  double total = 0,
  double? payFirstEgp,
}) {
  for (final p in payments) {
    if (p is! Map) continue;
    if (p['kind']?.toString() != 'deposit') continue;
    if (p['state']?.toString() == 'cancelled') continue;
    final amount = (p['amount_egp'] as num?)?.toDouble();
    if (amount != null) return amount;
  }
  final fromContract = (contract?['deposit_egp'] as num?)?.toDouble();
  if (fromContract != null) return fromContract;
  // المقدم المسجّل على نسخة العرض (نفس اللي العميل بيشوفه).
  if (payFirstEgp != null) return payFirstEgp;
  if (percent != null) return total * percent / 100;
  return 0;
}

/// إجمالي الطلب: العقد لو اتكتب، وإلا مجموع نسخ العروض.
double orderTotal({Map? contract, required double quotesTotal}) {
  final contracted = (contract?['total_egp'] as num?)?.toDouble();
  return contracted ?? quotesTotal;
}

/// إجمالي بند عرض — نفس معادلة `_quote_line_total` في القاعدة:
/// round(qty × unit_price × storeys, 2).
double quoteLineTotal({
  required double qty,
  required double unitPrice,
  int storeys = 1,
}) {
  final s = storeys < 1 ? 1 : storeys;
  return double.parse((qty * unitPrice * s).toStringAsFixed(2));
}
