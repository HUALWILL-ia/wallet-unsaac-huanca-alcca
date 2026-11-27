import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/flaky_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';

Widget _app(InMemoryWalletRepository repository) => WalletApp(
  firebaseStatus: const FirebaseStatus.notConfigured(),
  walletRepository: repository,
);

void main() {
  group('Pantalla con MovementsBloc', () {
    testWidgets('muestra carga y luego el saldo y la lista', (tester) async {
      await tester.pumpWidget(
        _app(
          InMemoryWalletRepository(latency: const Duration(milliseconds: 100)),
        ),
      );
      expect(find.text('Cargando tus movimientos...'), findsOneWidget);

      await tester.pumpAndSettle();

      expect(find.text('S/ 1,274.60'), findsOneWidget);
      expect(find.text('7 registros'), findsOneWidget);
    });

    testWidgets('el error de carga ofrece Reintentar y recupera el saldo', (
      tester,
    ) async {
      await tester.pumpWidget(
        WalletApp(
          firebaseStatus: const FirebaseStatus.notConfigured(),
          walletRepository: FlakyWalletRepository(
            InMemoryWalletRepository(latency: Duration.zero),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('No se pudieron cargar los movimientos.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      expect(find.text('S/ 1,274.60'), findsOneWidget);
    });

    testWidgets('el botón Ingreso envía MovementAdded y el saldo sube', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(InMemoryWalletRepository(latency: Duration.zero)),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Ingreso'));
      await tester.tap(find.text('Ingreso'));
      await tester.pumpAndSettle();

      expect(find.text('S/ 1,324.60'), findsOneWidget);
      expect(find.text('8 registros'), findsOneWidget);
    });

    testWidgets('eliminar un movimiento envía MovementRemoved', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(InMemoryWalletRepository(latency: Duration.zero)),
      );
      await tester.pumpAndSettle();

      final delete = find.byTooltip('Eliminar Sueldo de prácticas');
      await tester.ensureVisible(delete);
      await tester.pumpAndSettle();
      await tester.tap(delete);
      await tester.pumpAndSettle();

      expect(find.text('Sueldo de prácticas'), findsNothing);
      expect(find.text('S/ 74.60'), findsOneWidget);
    });

    testWidgets('vaciar historial pide confirmación y deja la lista vacía', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(InMemoryWalletRepository(latency: Duration.zero)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Más opciones'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vaciar historial'));
      await tester.pumpAndSettle();
      expect(find.text('¿Vaciar historial?'), findsOneWidget);

      await tester.tap(find.text('Vaciar'));
      await tester.pumpAndSettle();

      expect(find.text('Todavía no registraste movimientos.'), findsOneWidget);
      expect(find.text('0 registros'), findsOneWidget);
    });
  });
}
