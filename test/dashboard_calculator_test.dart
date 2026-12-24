import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

Movement _m(
  String id,
  String category,
  double amount,
  MovementType type,
  DateTime date,
) => Movement(
  id: id,
  title: id,
  category: category,
  amount: amount,
  type: type,
  date: date,
);

final _summary = WalletSummary(
  movements: [
    _m('a', 'Trabajo', 1200, MovementType.income, DateTime(2026, 11, 2)),
    _m('b', 'Educación', 350, MovementType.expense, DateTime(2026, 11, 4)),
    _m('c', 'Transporte', 48, MovementType.expense, DateTime(2026, 11, 6)),
    _m('d', 'Transporte', 12, MovementType.expense, DateTime(2026, 10, 20)),
    _m('e', 'Beca', 450, MovementType.income, DateTime(2026, 10, 3)),
    _m('f', 'Alimentación', 30, MovementType.expense, DateTime(2027, 1, 5)),
  ],
);

void main() {
  group('Sesión 8 — DashboardCalculator', () {
    test('calcula ingresos, egresos, saldo y conteo', () {
      final data = DashboardCalculator.build(_summary);

      expect(data.income, 1650);
      expect(data.expenses, 440);
      expect(data.balance, 1210);
      expect(data.movementCount, 6);
    });

    test('agrupa por categoría y ordena de mayor a menor', () {
      final data = DashboardCalculator.build(_summary);

      expect(data.byCategory.first, const CategoryTotal(
        category: 'Trabajo',
        total: 1200,
        count: 1,
      ));
      expect(
        data.byCategory.map((item) => item.category),
        ['Trabajo', 'Beca', 'Educación', 'Transporte', 'Alimentación'],
      );
      final transporte = data.byCategory.firstWhere(
        (item) => item.category == 'Transporte',
      );
      expect(transporte.total, 60);
      expect(transporte.count, 2);
    });

    test('agrupa por mes en orden cronológico, también entre años', () {
      final data = DashboardCalculator.build(_summary);

      expect(data.byMonth.map((item) => item.label), [
        'oct 26',
        'nov 26',
        'ene 27',
      ]);
      expect(data.byMonth[0].income, 450);
      expect(data.byMonth[0].expenses, 12);
      expect(data.byMonth[1].income, 1200);
      expect(data.byMonth[1].expenses, 398);
    });

    test('el filtro por tipo se aplica antes de agregar', () {
      final data = DashboardCalculator.build(
        _summary,
        type: MovementType.expense,
      );

      expect(data.income, 0);
      expect(data.expenses, 440);
      expect(data.movementCount, 4);
      expect(data.byCategory.map((item) => item.category), isNot(contains('Trabajo')));
    });

    test('el filtro por rango incluye los extremos', () {
      final data = DashboardCalculator.build(
        _summary,
        from: DateTime(2026, 11, 2),
        to: DateTime(2026, 11, 6, 23, 59, 59),
      );

      expect(data.movementCount, 3);
      expect(data.income, 1200);
      expect(data.expenses, 398);
      expect(data.byMonth.single.label, 'nov 26');
    });

    test('un resumen vacío devuelve ceros y series vacías', () {
      final data = DashboardCalculator.build(
        const WalletSummary(movements: []),
      );

      expect(data.isEmpty, isTrue);
      expect(data.balance, 0);
      expect(data.byCategory, isEmpty);
      expect(data.byMonth, isEmpty);
    });
  });
}
