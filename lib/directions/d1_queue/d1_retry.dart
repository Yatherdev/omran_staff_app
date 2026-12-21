// اتجاه ١ — إعادة المحاولة لكتابة فشلت.
//
// مش دعم أوفلاين كامل: آخر كتابة فشلت بتتخزن (اسمها + الدالة نفسها)، وشاشة
// «مفيش نت» بتعيد نفس النداء بنفس البيانات من غير ما الموظف يعيد الكتابة.
//
// كل دوال الكتابة في القاعدة محمية من التكرار (state guards / upsert)، فإعادة
// المحاولة بعد نجاح متأخر بترجع خطأ زي already_paid ومش بتكتب مرتين.

import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef PendingWrite = ({String label, Future<void> Function() run});

class PendingWriteNotifier extends Notifier<PendingWrite?> {
  @override
  PendingWrite? build() => null;

  void set(PendingWrite? write) => state = write;

  void clear() => state = null;
}

/// آخر كتابة فشلت — null يعني مفيش حاجة مستنية.
final pendingWriteProvider =
    NotifierProvider<PendingWriteNotifier, PendingWrite?>(PendingWriteNotifier.new);
