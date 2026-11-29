import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';

import 'helpers/signed_in_auth.dart';

Future<GoRouter> _pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    WalletApp(
      firebaseStatus: const FirebaseStatus.notConfigured(),
      authRepository: signedInAuth(),
      walletRepository: InMemoryWalletRepository(latency: Duration.zero),
    ),
  );
  await tester.pumpAndSettle();
  return GoRouter.of(tester.element(find.byType(Scaffold).first));
}

String _path(GoRouter router) =>
    router.routerDelegate.currentConfiguration.uri.path;

void main() {
  group('Sesión 4 · Reto 3 — Ruta de ajustes con parámetro', () {
    testWidgets('navega a /settings/privacidad y conserva la rama', (
      tester,
    ) async {
      final router = await _pumpApp(tester);

      await tester.tap(find.text('Ajustes'));
      await tester.pumpAndSettle();
      expect(_path(router), '/settings');

      await tester.tap(find.byKey(const Key('settings_privacidad')));
      await tester.pumpAndSettle();
      expect(_path(router), '/settings/privacidad');
      expect(find.text('Ocultar importes'), findsOneWidget);

      // Cambiar de pestaña y volver: la rama recuerda la subruta.
      await tester.tap(find.text('Billetera'));
      await tester.pumpAndSettle();
      expect(_path(router), '/home');

      await tester.tap(find.text('Ajustes'));
      await tester.pumpAndSettle();
      expect(_path(router), '/settings/privacidad');
      expect(find.text('Ocultar importes'), findsOneWidget);
    });

    testWidgets('un parámetro inválido muestra «Sección no válida»', (
      tester,
    ) async {
      final router = await _pumpApp(tester);

      router.go('/settings/colores');
      await tester.pumpAndSettle();

      expect(find.text('Sección no válida'), findsOneWidget);
      expect(
        find.text('«colores» no es una sección de ajustes.'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('settings_invalid_back')));
      await tester.pumpAndSettle();
      expect(_path(router), '/settings');
    });
  });
}
