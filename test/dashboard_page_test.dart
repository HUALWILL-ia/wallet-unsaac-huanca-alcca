import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/flaky_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';

Future<void> _pumpDashboard(
  WidgetTester tester, {
  WalletRepository? repository,
}) async {
  final repo = repository ?? InMemoryWalletRepository(latency: Duration.zero);
  await tester.pumpWidget(
    MaterialApp(
      home: BlocProvider<MovementsBloc>(
        create: (_) =>
            MovementsBloc(repository: repo)..add(const MovementsStarted()),
        child: const DashboardPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('Sesión 8 — DashboardPage', () {
    testWidgets('el panel muestra indicadores y las dos gráficas', (
      tester,
    ) async {
      await _pumpDashboard(tester);

      expect(find.text('Panel'), findsOneWidget);
      expect(find.text('Distribución por categoría'), findsOneWidget);
      expect(
        find.text('Ingresos y egresos por mes', skipOffstage: false),
        findsOneWidget,
      );
      expect(find.text('S/ 1,274.60'), findsOneWidget);
      expect(
        find.text('7 movimientos en el período seleccionado'),
        findsOneWidget,
      );
    });

    testWidgets('los filtros de tipo actualizan el panel', (tester) async {
      await _pumpDashboard(tester);

      await tester.tap(find.byKey(const Key('dashboard_filter_expense')));
      await tester.pumpAndSettle();

      expect(
        find.text('4 movimientos en el período seleccionado'),
        findsOneWidget,
      );
      // Con solo egresos, el indicador de ingresos queda en cero.
      expect(find.text('S/ 0.00'), findsOneWidget);
    });

    testWidgets('sin movimientos muestra el estado vacío, no un error', (
      tester,
    ) async {
      // Pantalla alta: las tres gráficas entran sin desplazarse.
      tester.view.physicalSize = const Size(1080, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _pumpDashboard(
        tester,
        repository: InMemoryWalletRepository(
          latency: Duration.zero,
          movements: const [],
        ),
      );

      expect(
        find.text('0 movimientos en el período seleccionado'),
        findsOneWidget,
      );
      expect(
        find.text('No hay datos para estos filtros.', skipOffstage: false),
        findsNWidgets(3), // S8 · Reto 1: también la línea del saldo
      );
      expect(find.byKey(const Key('dashboard_error')), findsNothing);
    });

    testWidgets('un fallo de carga muestra el error y «Reintentar» recupera', (
      tester,
    ) async {
      await _pumpDashboard(
        tester,
        repository: FlakyWalletRepository(
          InMemoryWalletRepository(latency: Duration.zero),
        ),
      );

      expect(find.byKey(const Key('dashboard_error')), findsOneWidget);
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('dashboard_error')), findsNothing);
      expect(
        find.text('7 movimientos en el período seleccionado'),
        findsOneWidget,
      );
    });
  });
}
