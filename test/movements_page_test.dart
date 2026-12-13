import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/flaky_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';

import 'helpers/signed_in_auth.dart';

/// Pantalla de prueba alta (como un teléfono) para que la tarjeta de saldo y
/// los siete movimientos estén construidos a la vez, sin desplazar la lista.
void _useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Widget _app(InMemoryWalletRepository repository) => WalletApp(
  firebaseStatus: const FirebaseStatus.notConfigured(),
  authRepository: signedInAuth(),
  walletRepository: repository,
);

void main() {
  group('Pantalla con MovementsBloc', () {
    testWidgets('muestra carga y luego el saldo y la lista', (tester) async {
      _useTallScreen(tester);
      await tester.pumpWidget(
        _app(
          InMemoryWalletRepository(
            latency: const Duration(milliseconds: 600),
          ),
        ),
      );
      // Sesión 4: el primer cuadro es la ruta /splash; unos cuadros más
      // resuelven la sesión y el guardián abre la billetera, aún cargando.
      for (var i = 0; i < 10; i++) {
        if (find.text('Cargando tus movimientos...').evaluate().isNotEmpty) {
          break;
        }
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(find.text('Cargando tus movimientos...'), findsOneWidget);

      await tester.pumpAndSettle();

      expect(find.text('S/ 1,274.60'), findsOneWidget);
      expect(find.text('7 registros'), findsOneWidget);
    });

    testWidgets('el error de carga ofrece Reintentar y recupera el saldo', (
      tester,
    ) async {
      _useTallScreen(tester);
      await tester.pumpWidget(
        WalletApp(
          firebaseStatus: const FirebaseStatus.notConfigured(),
          authRepository: signedInAuth(),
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
      _useTallScreen(tester);
      await tester.pumpWidget(
        _app(InMemoryWalletRepository(latency: Duration.zero)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ingreso'));
      await tester.pumpAndSettle();

      expect(find.text('S/ 1,324.60'), findsOneWidget);
      expect(find.text('8 registros'), findsOneWidget);
    });

    testWidgets('eliminar un movimiento pide confirmación y envía MovementRemoved', (
      tester,
    ) async {
      _useTallScreen(tester);
      await tester.pumpWidget(
        _app(InMemoryWalletRepository(latency: Duration.zero)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Eliminar Sueldo de prácticas'));
      await tester.pumpAndSettle();
      // Sesión 6: primero aparece la confirmación.
      expect(find.text('¿Eliminar movimiento?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm_delete')));
      await tester.pumpAndSettle();

      expect(find.text('Sueldo de prácticas'), findsNothing);
      expect(find.text('S/ 74.60'), findsOneWidget);
    });

    testWidgets('vaciar historial pide confirmación y deja la lista vacía', (
      tester,
    ) async {
      _useTallScreen(tester);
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
