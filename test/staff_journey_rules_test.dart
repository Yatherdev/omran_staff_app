import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/core/formatters.dart';
import 'package:omran_staff/presentation/staff/employee/employee_stages_screens.dart';
import 'package:omran_staff/presentation/staff/staff_offline_queue.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('طابور الأوفلاين', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('نفس العملية بنفس المدخلات مش بتتكرر', () async {
      await StaffOfflineQueue.enqueue(
        rpc: 'create_order_stage',
        params: {'p_request_id': 'r1', 'p_stage_key': 'cutting'},
        label: 'مرحلة',
      );
      await StaffOfflineQueue.enqueue(
        rpc: 'create_order_stage',
        params: {'p_request_id': 'r1', 'p_stage_key': 'cutting'},
        label: 'مرحلة',
      );
      expect((await StaffOfflineQueue.pending()).length, 1);
    });

    test('نفس العملية بمدخلات مختلفة بتتسجل لوحدها', () async {
      await StaffOfflineQueue.enqueue(
        rpc: 'create_order_stage',
        params: {'p_request_id': 'r1', 'p_stage_key': 'cutting'},
        label: 'مرحلة',
      );
      await StaffOfflineQueue.enqueue(
        rpc: 'create_order_stage',
        params: {'p_request_id': 'r1', 'p_stage_key': 'assembly'},
        label: 'مرحلة',
      );
      expect((await StaffOfflineQueue.pending()).length, 2);
    });

    test('عمليات مختلفة على نفس المدخلات بتفضل الاتنين', () async {
      await StaffOfflineQueue.enqueue(
        rpc: 'staff_request_delivery_review',
        params: {'p_delivery_id': 'd1'},
        label: 'مراجعة',
      );
      await StaffOfflineQueue.enqueue(
        rpc: 'staff_decide_unpaid_delivery',
        params: {'p_delivery_id': 'd1'},
        label: 'قرار',
      );
      expect((await StaffOfflineQueue.pending()).length, 2);
    });

    test('الحذف من الطابور بيمشي على الترتيب', () async {
      for (final k in ['a', 'b']) {
        await StaffOfflineQueue.enqueue(
          rpc: 'create_order_stage',
          params: {'p_stage_key': k},
          label: k,
        );
      }
      await StaffOfflineQueue.removeAt(0);
      final left = await StaffOfflineQueue.pending();
      expect(left.length, 1);
      expect((left.first['params'] as Map)['p_stage_key'], 'b');
    });
  });

  group('الباقي عند التسليم', () {
    test('المسجّل على التسليم بيكسب لو موجود', () {
      expect(deliveryOutstanding(recorded: 2500, remaining: 9999), 2500);
    });

    test('من غير مسجّل بيحسب من الدفعات', () {
      expect(deliveryOutstanding(recorded: 0, remaining: 3000), 3000);
    });

    test('مفيش باقي ولا مسجّل بيرجع صفر مش سالب', () {
      expect(deliveryOutstanding(recorded: 0, remaining: -500), 0);
      expect(deliveryOutstanding(recorded: 0, remaining: 0), 0);
    });
  });

  group('التواريخ', () {
    test('تاريخ عادي بالعربي', () {
      expect(formatDateArOr('2026-12-19'), '١٩ ديسمبر ٢٠٢٦');
    });

    test('مفيش تاريخ بيرجع شرطة', () {
      expect(formatDateArOr(null), '—');
      expect(formatDateArOr('مش تاريخ'), '—');
    });

    test('تاريخ ووقت كامل بيتقري كتاريخ', () {
      expect(formatDateArOr('2026-12-19T21:05:00Z').contains('ديسمبر'), isTrue);
    });
  });
}
