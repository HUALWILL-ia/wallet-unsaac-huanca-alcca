import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

Movement _expense(String id, double amount) => Movement(
  id: id,
  title: id,
  category: 'Alimentación',
  amount: amount,
  type: MovementType.expense,
  date: DateTime(2026, 12, 10),
);

void main() {
  group('Sesión 9 — casos límite del panel', () {
    test('un filtro sin coincidencias devuelve ceros y series vacías', () {
      final data = DashboardCalculator.build(
        WalletSummary(movements: [_expense('a', 28)]),
        type: MovementType.income,
      );

      expect(data.isEmpty, isTrue);
      expect(data.income, 0);
      expect(data.expenses, 0);
      expect(data.byCategory, isEmpty);
      expect(data.byMonth, isEmpty);
    });

    test('solo egresos produce un saldo negativo', () {
      final data = DashboardCalculator.build(
        WalletSummary(movements: [_expense('a', 28), _expense('b', 12.5)]),
      );

      expect(data.balance, -40.5);
      expect(data.balance.isNegative, isTrue);
    });
  });
}
