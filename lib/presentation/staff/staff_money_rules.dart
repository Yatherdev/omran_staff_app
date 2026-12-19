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
