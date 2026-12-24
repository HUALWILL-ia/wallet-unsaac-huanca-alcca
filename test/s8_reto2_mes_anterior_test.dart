import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/month_comparison.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';

Movement _m(String id, double amount, MovementType type, DateTime date) =>
    Movement(
      id: id,
      title: id,
      category: 'General',
      amount: amount,
      type: type,
      date: date,
    );

WalletSummary _summary(List<Movement> movements) =>
    WalletSummary(movements: movements);

void main() {
  group('Reto 2 — MonthComparisonCalculator', () {
    test('sube 25 % cuando se gasta más que el mes anterior', () {
      final comparison = MonthComparisonCalculator.expenses(
        _summary([
          _m('a', 200, MovementType.expense, DateTime(2026, 10, 5)),
          _m('b', 250, MovementType.expense, DateTime(2026, 11, 8)),
          // Los ingresos no cuentan.
          _m('c', 900, MovementType.income, DateTime(2026, 11, 2)),
        ]),
        reference: DateTime(2026, 11, 20),
      );

      expect(comparison.current, 250);
      expect(comparison.previous, 200);
      expect(comparison.changePercent, 25);
      expect(comparison.trend, ComparisonTrend.up);
    });

    test('baja cuando se gasta menos', () {
      final comparison = MonthComparisonCalculator.expenses(
        _summary([
          _m('a', 400, MovementType.expense, DateTime(2026, 10, 5)),
          _m('b', 100, MovementType.expense, DateTime(2026, 11, 8)),
        ]),
        reference: DateTime(2026, 11, 1),
      );

      expect(comparison.changePercent, -75);
      expect(comparison.trend, ComparisonTrend.down);
    });

    test('división por cero: sin egresos el mes anterior no hay porcentaje', () {
      final comparison = MonthComparisonCalculator.expenses(
        _summary([_m('b', 80, MovementType.expense, DateTime(2026, 11, 8))]),
        reference: DateTime(2026, 11, 30),
      );

      expect(comparison.previous, 0);
      expect(comparison.changePercent, isNull);
      expect(comparison.trend, ComparisonTrend.noBase);
    });

    test('dos meses sin egresos es 0 % y sin cambio', () {
      final comparison = MonthComparisonCalculator.expenses(
        _summary(const []),
        reference: DateTime(2026, 11, 30),
      );

      expect(comparison.changePercent, 0);
      expect(comparison.trend, ComparisonTrend.flat);
    });

    test('enero se compara con diciembre del año anterior', () {
      final comparison = MonthComparisonCalculator.expenses(
        _summary([
          _m('a', 100, MovementType.expense, DateTime(2026, 12, 15)),
          _m('b', 150, MovementType.expense, DateTime(2027, 1, 3)),
          // Enero del año anterior no es el mes anterior.
          _m('c', 999, MovementType.expense, DateTime(2026, 1, 3)),
        ]),
        reference: DateTime(2027, 1, 10),
      );

      expect(comparison.previousLabel, 'dic 26');
      expect(comparison.previous, 100);
      expect(comparison.changePercent, 50);
    });
  });

  group('Reto 2 — tarjeta en el panel', () {
    testWidgets('muestra la flecha y el porcentaje', (tester) async {
      final repository = InMemoryWalletRepository(
        latency: Duration.zero,
        movements: [
          _m('a', 200, MovementType.expense, DateTime(2026, 10, 5)),
          _m('b', 250, MovementType.expense, DateTime(2026, 11, 8)),
        ],
      );
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<MovementsBloc>(
            create: (_) =>
                MovementsBloc(repository: repository)
                  ..add(const MovementsStarted()),
            child: DashboardPage(clock: () => DateTime(2026, 11, 20)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Egresos vs mes anterior'), findsOneWidget);
      expect(find.text('+25.0 %'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_upward_rounded), findsOneWidget);
      expect(
        find.text('S/ 250.00 en nov 26 vs S/ 200.00 en oct 26.'),
        findsOneWidget,
      );
    });
  });
}
