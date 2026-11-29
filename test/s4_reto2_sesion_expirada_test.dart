import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/in_memory_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';

Future<GoRouter> _pumpOnProfile(
  WidgetTester tester,
  InMemoryAuthRepository auth,
) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    WalletApp(
      firebaseStatus: const FirebaseStatus.notConfigured(),
      authRepository: auth,
      walletRepository: InMemoryWalletRepository(latency: Duration.zero),
    ),
  );
  await tester.pumpAndSettle();
  final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
  router.go('/profile');
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('profile_logout')), findsOneWidget);
  return router;
}

String _path(GoRouter router) =>
    router.routerDelegate.currentConfiguration.uri.path;

void main() {
  group('Sesión 4 · Reto 2 — Sesión expirada en /profile', () {
    testWidgets('si la sesión expira en /profile, el guardián va a /login', (
      tester,
    ) async {
      final auth = InMemoryAuthRepository(
        latency: Duration.zero,
        startSignedIn: true,
      );
      final router = await _pumpOnProfile(tester, auth);

      // Simula que authStateChanges emite null sin que el usuario lo pida.
      auth.expireSession();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(_path(router), '/login');
      expect(find.text('Inicia sesión'), findsOneWidget);
      expect(find.text(AuthMessages.sessionExpired), findsOneWidget);
      expect(
        find.widgetWithText(SnackBarAction, 'Volver a iniciar sesión'),
        findsOneWidget,
      );
    });

    testWidgets('el cierre voluntario desde /profile muestra otro mensaje', (
      tester,
    ) async {
      final auth = InMemoryAuthRepository(
        latency: Duration.zero,
        startSignedIn: true,
      );
      final router = await _pumpOnProfile(tester, auth);

      await tester.tap(find.byKey(const Key('profile_logout')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(_path(router), '/login');
      expect(find.text(AuthMessages.signedOut), findsOneWidget);
      expect(find.text(AuthMessages.sessionExpired), findsNothing);
      expect(find.byType(SnackBarAction), findsNothing);
    });

    testWidgets('tras expirar, al volver a entrar se regresa a /profile', (
      tester,
    ) async {
      final auth = InMemoryAuthRepository(
        latency: Duration.zero,
        startSignedIn: true,
      );
      final router = await _pumpOnProfile(tester, auth);

      auth.expireSession();
      await tester.pumpAndSettle();
      expect(
        Uri.parse(
          router.routerDelegate.currentConfiguration.uri.toString(),
        ).queryParameters['from'],
        '/profile',
      );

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

      expect(_path(router), '/profile');
    });
  });
}
