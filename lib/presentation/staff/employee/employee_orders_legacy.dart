part of 'employee_orders_screen.dart';


// ---------------------------------------------------------------------------
// نصوص صغيرة
// ---------------------------------------------------------------------------

/// «النوع · رقم الطلب ١٤٢» — الناقص بيظهر «—».
String _typeLine(EmployeeOrderRow order) {
  final category = order.categoryName.trim().isEmpty
      ? '—'
      : order.categoryName.trim();
  final number = order.orderNumber.trim().isEmpty
      ? '—'
      : toArabicDigits(order.orderNumber.trim());
  return '$category · رقم الطلب $number';
}

/// «آخر حركة: عرض السعر · أمس ١٢:١٤ م»
String _lastMoveLine(EmployeeOrderRow order) {
  final at = order.lastMoveAt;
  if (at == null) {
    final submitted = order.submittedAt;
    final when =
        submitted == null ? '—' : formatDateAr(submitted.toIso8601String());
    return 'آخر حركة: استلام الطلب · $when';
  }
  return 'آخر حركة: ${requestStatusAr(order.lastMoveStatus)} · ${_whenAr(at)}';
}

/// اليوم / أمس بالساعة، وأي يوم تاني بالتاريخ.
String _whenAr(DateTime at) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(at.year, at.month, at.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'اليوم ${formatTimeAr(at.toIso8601String())}';
  if (diff == 1) return 'أمس ${formatTimeAr(at.toIso8601String())}';
  return formatDateAr(at.toIso8601String());
}

// ---------------------------------------------------------------------------
// الكارت القديم — لسه مستخدم في employee_order_screens.dart، فبنحافظ عليه
// زي ما هو. التعديل الوحيد: «ج.م» كانت متكررة مرتين على الإجمالي،
// و formatEgpAr بترجّعها مرة واحدة.
// ---------------------------------------------------------------------------

class EmployeeOrderCard extends StatelessWidget {
  const EmployeeOrderCard({
    super.key,
    required this.order,
    this.actionLabel,
    this.onTap,
  });

  final String? actionLabel;
  final VoidCallback? onTap;
  final EmployeeOrder order;

  @override
  Widget build(BuildContext context) {
    return StaffCard(
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StaffLtr(
                  child: Text(order.orderNumber, style: StaffText.of(context).tableCode),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    order.customerName,
                    style: StaffText.of(context).tableName,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                StaffStatusChip(
                  label: order.isLate ? 'متأخر' : order.status,
                  tone: order.isLate
                      ? StaffChipTone.red
                      : order.status == 'delivered'
                          ? StaffChipTone.green
                          : StaffChipTone.neutral,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${order.categoryName} · ${order.areaText} · ${formatEgpAr(order.total)}',
              style: StaffText.of(context).cardBody,
            ),
            const SizedBox(height: 4),
            Text(
              'مدفوع ${formatEgpAr(order.paid)} · باقي ${formatEgpAr(order.remaining)}',
              style: StaffText.of(context).cardKey,
            ),
            if (order.isLate)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: StaffNote(
                  text: 'باقي متأخر ${formatNumberAr(order.daysLate)} يوم',
                  kind: StaffNoteKind.amber,
                ),
              ),
            if (actionLabel != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: StaffButton(
                  label: actionLabel!,
                  kind: StaffButtonKind.secondary,
                  onPressed: onTap,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
