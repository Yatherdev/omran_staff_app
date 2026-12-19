import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/core/formatters.dart';
import 'package:omran_staff/presentation/staff/employee/employee_stages_screens.dart';
import 'package:omran_staff/presentation/staff/staff_money_rules.dart';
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

  group('المقدمة وإجمالي الطلب من مصدرهم', () {
    test('دفعة العربون الفعلية هي المقدمة', () {
      expect(
        depositAmount(payments: [
          {'kind': 'deposit', 'amount_egp': 3500, 'state': 'paid'},
          {'kind': 'balance', 'amount_egp': 9000, 'state': 'due'},
        ], percent: 40, total: 12000),
        3500,
      );
    });

    test('من غير دفعات: مقدم العقد', () {
      expect(
        depositAmount(
            payments: const [], contract: {'deposit_egp': 4800}, percent: 40, total: 12000),
        4800,
      );
    });

    test('من غير دفعات ولا عقد: النسبة احتياطي', () {
      expect(depositAmount(payments: const [], percent: 40, total: 10000), 4000);
    });

    test('العربون الملغي مش بيتحسب', () {
      expect(
        depositAmount(payments: [
          {'kind': 'deposit', 'amount_egp': 3500, 'state': 'cancelled'},
        ], percent: 40, total: 10000),
        4000,
      );
    });

    test('الإجمالي من العقد لو موجود', () {
      expect(
        orderTotal(contract: {'total_egp': 21000}, quotesTotal: 19000),
        21000,
      );
      expect(orderTotal(quotesTotal: 19000), 19000);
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

  group('فتحات اليوم', () {
    test('عدد الفتحات من مواعيد العمل', () {
      expect(slotsPerDay('09:00:00', '18:00:00', 45), '١٢');
      expect(slotsPerDay('09:00', '10:00', 30), '٢');
      expect(slotsPerDay('09:00', '09:30', 45), '—');
    });

    test('يوم مقفول من غير مواعيد', () {
      expect(slotsPerDay(null, null, null), '—');
      expect(slotsPerDay('09:00', null, 45), '—');
      expect(slotsPerDay('09:00', '18:00', 0), '—');
    });
  });
}
