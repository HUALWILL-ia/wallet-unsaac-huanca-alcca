import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';

import '../benchmark/movement_generator.dart';

void main() {
  group('Reto 2 — datos del benchmark', () {
    test('el generador es reproducible y crea la cantidad pedida', () {
      final a = generateSummary(1000);
      final b = generateSummary(1000);

      expect(a.movements, hasLength(1000));
      expect(a, b); // misma semilla, mismos movimientos
    });

    test('con 10 000 movimientos el cálculo cuadra con la suma directa', () {
      final summary = generateSummary(10000);
      final data = DashboardCalculator.build(summary);

      final income = summary.movements
          .where((m) => m.isIncome)
          .fold<double>(0, (sum, m) => sum + m.amount);
      final expenses = summary.movements
          .where((m) => !m.isIncome)
          .fold<double>(0, (sum, m) => sum + m.amount);

      expect(data.movementCount, 10000);
      expect(data.income, closeTo(income, 0.001));
      expect(data.expenses, closeTo(expenses, 0.001));
      expect(data.byCategory, hasLength(8));
      expect(data.byMonth, hasLength(24));
    });
  });
}
