import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';

import 'helpers/signed_in_auth.dart';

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
  group('Sesión 6 — Formulario y estados de interfaz', () {
    testWidgets('estado vacío con acción y alta desde el formulario', (
      tester,
    ) async {
      _useTallScreen(tester);
      await tester.pumpWidget(
        _app(InMemoryWalletRepository(latency: Duration.zero, movements: const [])),
      );
      await tester.pumpAndSettle();

      expect(find.text('Todavía no registraste movimientos.'), findsOneWidget);
      expect(find.byKey(const Key('empty_add')), findsOneWidget);

      await tester.tap(find.byKey(const Key('empty_add')));
      await tester.pumpAndSettle();
      expect(find.text('Nuevo movimiento'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('movement_form_title')),
        'Fotocopias',
      );
      await tester.enterText(
        find.byKey(const Key('movement_form_category')),
        'Educación',
      );
      await tester.enterText(find.byKey(const Key('movement_form_amount')), '5,50');
      await tester.tap(find.byKey(const Key('movement_form_save')));
      await tester.pumpAndSettle();

      expect(find.text('Nuevo movimiento'), findsNothing);
      expect(find.text('Fotocopias'), findsOneWidget);
      expect(find.text('1 registros'), findsOneWidget);
      expect(find.text('Todavía no registraste movimientos.'), findsNothing);
    });

    testWidgets('el formulario no se cierra con datos inválidos', (
      tester,
    ) async {
      _useTallScreen(tester);
      await tester.pumpWidget(
        _app(InMemoryWalletRepository(latency: Duration.zero)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('new_movement_fab')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('movement_form_save')));
      await tester.pumpAndSettle();

      expect(find.text('Escribe un título.'), findsOneWidget);
      expect(find.text('Escribe una categoría.'), findsOneWidget);
      expect(find.text('Ingresa un monto mayor que cero.'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('movement_form_amount')), '-3');
      await tester.tap(find.byKey(const Key('movement_form_save')));
      await tester.pumpAndSettle();

      expect(find.text('Ingresa un monto mayor que cero.'), findsOneWidget);
      expect(find.text('Nuevo movimiento'), findsOneWidget);
      expect(find.text('7 registros'), findsOneWidget);
    });

    testWidgets('cancelar la eliminación conserva el movimiento', (
      tester,
    ) async {
      _useTallScreen(tester);
      await tester.pumpWidget(
        _app(InMemoryWalletRepository(latency: Duration.zero)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Eliminar Sueldo de prácticas'));
      await tester.pumpAndSettle();
      expect(find.text('¿Eliminar movimiento?'), findsOneWidget);

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(find.text('¿Eliminar movimiento?'), findsNothing);
      expect(find.text('Sueldo de prácticas'), findsOneWidget);
      expect(find.text('7 registros'), findsOneWidget);
    });

    testWidgets('editar desde la fila abre el formulario con los datos', (
      tester,
    ) async {
      _useTallScreen(tester);
      await tester.pumpWidget(
        _app(InMemoryWalletRepository(latency: Duration.zero)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Editar Pasajes al campus'));
      await tester.pumpAndSettle();
      expect(find.text('Editar movimiento'), findsOneWidget);
      expect(
        find.widgetWithText(TextFormField, 'Pasajes al campus'),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const Key('movement_form_category')),
        'Movilidad',
      );
      await tester.tap(find.byKey(const Key('movement_form_save')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Movilidad'), findsOneWidget);
      expect(find.text('7 registros'), findsOneWidget);
    });
  });
}
