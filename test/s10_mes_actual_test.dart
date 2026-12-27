import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/core/utils/money.dart';

void main() {
  group('Sesión 10 — H6: mes del resumen', () {
    test('diciembre de 2026', () {
      expect(formatMonthYear(DateTime(2026, 12, 27)), 'diciembre de 2026');
    });

    test('enero y septiembre se escriben completos', () {
      expect(formatMonthYear(DateTime(2027, 1, 1)), 'enero de 2027');
      expect(formatMonthYear(DateTime(2026, 9, 30)), 'septiembre de 2026');
    });
  });
}
