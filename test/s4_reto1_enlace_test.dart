import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';

import 'helpers/fake_auth_repository.dart';

const AuthUser _user = AuthUser(
  uid: 'uid-001',
  email: 'estudiante@unsaac.edu.pe',
);

Future<GoRouter> _pumpApp(
  WidgetTester tester,
  FakeAuthRepository repository,
) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    WalletApp(
      firebaseStatus: const FirebaseStatus.notConfigured(),
      authRepository: repository,
      walletRepository: InMemoryWalletRepository(latency: Duration.zero),
    ),
  );
  await tester.pumpAndSettle();
  return GoRouter.of(tester.element(find.byType(Scaffold).first));
}

String _location(GoRouter router) =>
    router.routerDelegate.currentConfiguration.uri.toString();

void main() {
  group('Sesión 4 · Reto 1 — Enlace profundo', () {
    testWidgets('con sesión, el enlace abre el detalle del movimiento', (
      tester,
    ) async {
      final router = await _pumpApp(
        tester,
        FakeAuthRepository(
          user: _user,
          stream: Stream<AuthUser?>.value(_user),
        ),
      );

      router.go('/movement/tx-001');
      await tester.pumpAndSettle();

      expect(find.text('Detalle del movimiento'), findsOneWidget);
      expect(find.text('Sueldo de prácticas'), findsOneWidget);
    });

    testWidgets('sin sesión pide acceso y, al entrar, vuelve al detalle', (
      tester,
    ) async {
      final router = await _pumpApp(
        tester,
        FakeAuthRepository(
          stream: Stream<AuthUser?>.value(null),
          signInResult: _user,
        ),
      );

      router.go('/movement/tx-001');
      await tester.pumpAndSettle();

      expect(find.text('Inicia sesión'), findsOneWidget);
      final login = Uri.parse(_location(router));
      expect(login.path, '/login');
      expect(login.queryParameters['from'], '/movement/tx-001');

      await tester.enterText(
        find.byKey(const Key('login_email')),
        'estudiante@unsaac.edu.pe',
      );
      await tester.enterText(
        find.byKey(const Key('login_password')),
        'wallet123',
      );
      await tester.tap(find.byKey(const Key('login_submit')));
      await tester.pumpAndSettle();

      expect(find.text('Detalle del movimiento'), findsOneWidget);
      expect(_location(router), '/movement/tx-001');
    });

    testWidgets('un from externo se ignora y lleva a la billetera', (
      tester,
    ) async {
      final router = await _pumpApp(
        tester,
        FakeAuthRepository(
          user: _user,
          stream: Stream<AuthUser?>.value(_user),
        ),
      );

      router.go('/login?from=//sitio-malicioso.com');
      await tester.pumpAndSettle();

      expect(_location(router), '/home');
      expect(find.text('Saldo disponible'), findsOneWidget);
    });
  });
}
