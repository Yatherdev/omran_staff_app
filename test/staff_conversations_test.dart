import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/presentation/staff/employee/employee_comm_screens.dart';

void main() {
  group('وقت المحادثة في قايمة الطلبات', () {
    test('النهاردة بيظهر بالساعة', () {
      final now = DateTime.now();
      final iso = DateTime(now.year, now.month, now.day, 10, 42).toIso8601String();
      expect(conversationTimeLabel(iso), '١٠:٤٢ ص');
    });

    test('أمس بكلمة أمس', () {
      final iso = DateTime.now()
          .subtract(const Duration(days: 1))
          .toIso8601String();
      expect(conversationTimeLabel(iso), 'أمس');
    });

    test('أقدم من كده بيظهر باليوم والشهر بأرقام عربي', () {
      final old = DateTime.now().subtract(const Duration(days: 12));
      final label = conversationTimeLabel(old.toIso8601String());
      expect(label.contains('ديسمبر') || label.contains('نوفمبر'), isTrue);
      expect(label.contains(RegExp('[0-9]')), isFalse);
    });

    test('من غير وقت بيرجع فاضي', () {
      expect(conversationTimeLabel(null), '');
      expect(conversationTimeLabel('مش تاريخ'), '');
    });
  });
}
