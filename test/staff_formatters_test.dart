// المقاسات بأرقام عربية: ٢٤٠ مش 240، والكسر بفاصلة عربية.

import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/core/formatters.dart';

void main() {
  test('المقاس بأرقام عربية', () {
    expect(dimensionAr(240), '٢٤٠');
    expect(dimensionAr(60), '٦٠');
    expect(dimensionAr(240.5), '٢٤٠.٥');
    expect(dimensionAr(null), '');
  });

  test('مفيش أرقام لاتينية في المقاس', () {
    for (final v in [1.0, 12.0, 120.5, 1200.0]) {
      expect(RegExp(r'[0-9]').hasMatch(dimensionAr(v)), isFalse,
          reason: 'المقاس $v فيه رقم لاتيني');
    }
  });

  test('joinParts بيتجاهل الفاضي', () {
    expect(joinParts(['طلب', null]), 'طلب');
    expect(joinParts(['', null]), '');
    expect(joinParts(['أ', 'ب']), 'أ · ب');
    expect(joinParts(['أ', 'ب'], sep: ' → '), 'أ → ب');
  });
}
