import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/core/formatters.dart';
import 'package:omran_staff/presentation/staff/staff_labels.dart';

void main() {
  group('المبالغ', () {
    test('العملة بتتكتب مرة واحدة', () {
      expect(formatEgpAr(65400), '٦٥,٤٠٠\u00A0ج.م');
      expect(staffMoneyAr(65400), '٦٥,٤٠٠\u00A0ج.م');
      expect(staffMoneyAr(0), '٠\u00A0ج.م');
      expect(staffMoneyAr(null), '—');
    });

    test('من غير مبلغ بيرجع فاضي', () {
      expect(formatEgpAr(null), '');
    });
  });

  group('مسميات الحالات', () {
    test('حالة الطلب بالعربي', () {
      expect(requestStatusAr('in_production'), 'في التصنيع');
      expect(requestStatusAr('delivered'), 'تم التسليم');
      expect(requestStatusAr('غير معروف'), 'غير معروف');
    });

    test('حالة الشكوى بالعربي', () {
      expect(complaintStatusAr('open'), 'مفتوحة');
      expect(complaintStatusAr('in_progress'), 'قيد المعالجة');
      expect(complaintStatusAr(null), '—');
    });

    test('طريقة الدفع بالعربي', () {
      expect(paymentMethodAr('vodafone_cash'), 'فودافون كاش');
      expect(paymentMethodAr('instapay'), 'إنستاباي');
    });

    test('مدة الضمان بالعربي', () {
      expect(warrantyMonthsAr(6), '٦ شهور');
      expect(warrantyMonthsAr(12), 'سنة');
      expect(warrantyMonthsAr(null), '—');
    });

    test('قرار العميل على طلب التعديل', () {
      expect(changeDecisionAr('pending', null), 'في انتظار الرد');
      expect(changeDecisionAr('accepted', null), 'مقبول');
      expect(changeDecisionAr('declined', null), 'مرفوض');
      expect(changeDecisionAr('declined', '  '), 'مرفوض');
      expect(changeDecisionAr('declined', 'غالي علينا'), 'مرفوض · غالي علينا');
      expect(changeDecisionAr(null, null), 'في انتظار الرد');
    });
  });
}
