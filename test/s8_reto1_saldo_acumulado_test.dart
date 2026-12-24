import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/balance_series.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/widgets/balance_line_chart.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

Movement _m(String id, double amount, MovementType type, DateTime date) =>
    Movement(
      id: id,
      title: id,
      category: 'General',
      amount: amount,
      type: type,
      date: date,
    );

final _movements = [
  _m('c', 350, MovementType.expense, DateTime(2026, 11, 4, 18, 30)),
  _m('a', 1200, MovementType.income, DateTime(2026, 11, 2, 9)),
  _m('b', 450, MovementType.income, DateTime(2026, 11, 3)),
  _m('d', 48, MovementType.expense, DateTime(2026, 11, 6, 8)),
  _m('e', 7.5, MovementType.expense, DateTime(2026, 11, 6, 13)),
];

void main() {
  group('Reto 1 — BalanceSeriesCalculator', () {
    test('acumula el saldo por día en orden cronológico', () {
      final series = BalanceSeriesCalculator.build(_movements);

      expect(series.map((point) => point.day), [
        DateTime(2026, 11, 2),
        DateTime(2026, 11, 3),
        DateTime(2026, 11, 4),
        DateTime(2026, 11, 6),
      ]);
      expect(series.map((point) => point.balance), [1200, 1650, 1300, 1244.5]);
    });

    test('los movimientos del mismo día forman un solo punto', () {
      final series = BalanceSeriesCalculator.build(_movements);
      final day6 = series.last;

      expect(day6.net, -55.5);
      expect(series, hasLength(4));
    });

    test('respeta el filtro del panel (solo egresos)', () {
      final filtered = DashboardCalculator.applyFilter(
        WalletSummary(movements: _movements),
        type: MovementType.expense,
      );
      final series = BalanceSeriesCalculator.build(filtered);

      expect(series.first.balance, -350);
      expect(series.last.balance, -405.5);
    });

    test('sin movimientos la serie está vacía', () {
      expect(BalanceSeriesCalculator.build(const []), isEmpty);
    });
  });

  group('Reto 1 — BalanceLineChart', () {
    Widget host(List<DailyBalance> series) => MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(child: BalanceLineChart(series: series)),
      ),
    );

    testWidgets('dibuja la línea y muestra el saldo de cierre', (tester) async {
      await tester.pumpWidget(host(BalanceSeriesCalculator.build(_movements)));
      await tester.pumpAndSettle();

      expect(find.text('Saldo acumulado por día'), findsOneWidget);
      expect(find.byType(LineChart), findsOneWidget);
      expect(find.text('Cierre del período: S/ 1,244.50'), findsOneWidget);
    });

    testWidgets('sin datos muestra el estado vacío', (tester) async {
      await tester.pumpWidget(host(const []));

      expect(find.byType(LineChart), findsNothing);
      expect(find.text('No hay datos para estos filtros.'), findsOneWidget);
    });
  });
}
