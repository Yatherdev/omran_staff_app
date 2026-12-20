import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/presentation/staff/manager/manager_followup_repository.dart';

/// ضمانات الوحدات (`order_warranties`) + ضمان التسليم القديم.
/// القاعدة: الوحدة بتغلب الطلب، والمنتهي بيتشال، والترتيب بالأقرب انتهاءً.
void main() {
  final now = DateTime(2026, 12, 20);

  test('ضمان وحدة سارية بيظهر باسم بنده', () {
    final out = mergeWarrantiesAr(
      units: [
        {
          'request_id': 'r1',
          'order_number': 'OM-1',
          'customer_name': 'منى',
          'title_ar': 'دولاب ٣ ضلفة',
          'months': 24,
          'ends_on': '2028-12-16',
          'source': 'delivery',
        }
      ],
      deliveries: const [],
      now: now,
    );
    expect(out, hasLength(1));
    expect(out.first['title'], 'دولاب ٣ ضلفة');
    expect(out.first['warranty_months'], 24);
    expect(out.first['order_number'], 'OM-1');
  });

  test('نفس الطلب: ضمان الوحدة بيشيل صف التسليم القديم', () {
    final out = mergeWarrantiesAr(
      units: [
        {
          'request_id': 'r1',
          'order_number': 'OM-1',
          'title_ar': 'مطبخ',
          'months': 12,
          'ends_on': '2027-12-16',
        }
      ],
      deliveries: [
        {
          'request_id': 'r1',
          'order_number': 'OM-1',
          'customer_name': 'منى',
          'warranty_months': 24,
          'warranty_end': '2028-12-16',
        }
      ],
      now: now,
    );
    expect(out, hasLength(1));
    expect(out.first['title'], 'مطبخ');
  });

  test('طلب من غير ضمانات وحدات بياخد ضمان التسليم باسم «الطلب كله»', () {
    final out = mergeWarrantiesAr(
      units: const [],
      deliveries: [
        {
          'request_id': 'r2',
          'order_number': 'OM-2',
          'customer_name': 'كريم',
          'warranty_months': 6,
          'warranty_end': '2027-06-20',
        }
      ],
      now: now,
    );
    expect(out, hasLength(1));
    expect(out.first['title'], 'الطلب كله');
  });

  test('الضمان المنتهي والتاريخ غير المفهوم بيتشالوا', () {
    final out = mergeWarrantiesAr(
      units: [
        {'request_id': 'r1', 'title_ar': 'قديم', 'months': 6, 'ends_on': '2026-12-19'},
        {'request_id': 'r2', 'title_ar': 'مجهول', 'months': 6, 'ends_on': 'مش تاريخ'},
      ],
      deliveries: [
        {
          'request_id': 'r3',
          'warranty_months': 6,
          'warranty_end': '2025-01-01',
        }
      ],
      now: now,
    );
    expect(out, isEmpty);
  });

  test('الترتيب بالأقرب انتهاءً', () {
    final out = mergeWarrantiesAr(
      units: [
        {'request_id': 'r1', 'title_ar': 'بعيد', 'months': 36, 'ends_on': '2029-01-01'},
        {'request_id': 'r2', 'title_ar': 'قريب', 'months': 6, 'ends_on': '2027-01-01'},
      ],
      deliveries: const [],
      now: now,
    );
    expect(out.map((e) => e['title']).toList(), ['قريب', 'بعيد']);
  });

  test('الضمان اللي بينتهي النهاردة لسه ساري', () {
    final out = mergeWarrantiesAr(
      units: [
        {'request_id': 'r1', 'title_ar': 'النهاردة', 'months': 12, 'ends_on': '2026-12-20'},
      ],
      deliveries: const [],
      now: now,
    );
    expect(out, hasLength(1));
  });
}
