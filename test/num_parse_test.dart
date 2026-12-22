// الأرقام اللي بتيجي من القاعدة كـ String.
//
// PostgREST بيرجّع `numeric`/`bigint` أحيانًا نص، والكاست القديم
// `as num`/`as int` كان بيرمي
// «type 'String' is not a subtype of type 'num'» ويكسر الشاشة.
// الفحص ده بيدي الشكل النصي لكل حقل ويتأكد إن القراءة بتنجح بنفس الرقم.

import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/core/num_parse.dart';
import 'package:omran_staff/presentation/staff/staff_journey_v2.dart';

void main() {
  group('قراءة الأرقام من أي شكل', () {
    test('نص رقمي بيتقرا زي الرقم', () {
      expect(numOrNull('84000'), 84000);
      expect(numOrNull(' 84000.50 '), 84000.5);
      expect(numOrNull('84,000'), 84000);
      expect(numOrNull('-1500'), -1500);
      expect(intOrNull('40'), 40);
      expect(intOrNull('40.6'), 41);
    });

    test('رقم حقيقي زي ما هو', () {
      expect(numOrNull(84000), 84000);
      expect(numOrNull(40.5), 40.5);
      expect(intOrNull(7), 7);
    });

    test('الفاضي وnull بيرجعوا القيمة الافتراضية بدل ما يكسروا', () {
      expect(numOrNull(null), isNull);
      expect(numOrNull(''), isNull);
      expect(numOrNull('   '), isNull);
      expect(numOrNull('مش رقم'), isNull);
      expect(numOr(null), 0);
      expect(numOr('مش رقم', 12), 12);
      expect(intOr(null), 0);
      expect(intOr('', 3), 3);
    });

    test('المنطقي من نص أو رقم', () {
      expect(boolOr('true'), isTrue);
      expect(boolOr('false'), isFalse);
      expect(boolOr(1), isTrue);
      expect(boolOr(0), isFalse);
      expect(boolOr(null, true), isTrue);
    });
  });

  group('مسار حقيقي: قياسات الطلب', () {
    test('value_cm نص بيتحول لرقم في مجموعات القياسات', () {
      final groups = buildRequestFieldGroups(
        [
          {'field_key': 'العرض', 'label_ar': 'العرض', 'value_cm': '240', 'source': 'measured'},
          {'field_key': 'العمق', 'label_ar': 'العمق', 'value_cm': '60.5', 'source': 'estimated'},
          {'field_key': 'الارتفاع', 'label_ar': 'الارتفاع', 'value_cm': null, 'source': 'unknown'},
        ],
        const [],
      );
      final rows = groups.single.rows;
      expect(rows[0].valueCm, 240);
      expect(rows[1].valueCm, 60.5);
      // مش معروف تفضل null — مش صفر.
      expect(rows[2].valueCm, isNull);
    });
  });
}
