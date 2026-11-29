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
  displayName: 'Estudiante UNSAAC',
);

FakeAuthRepository _authenticatedRepository() {
  return FakeAuthRepository(
    user: _user,
    stream: Stream<AuthUser?>.value(_user),
  );
}

FakeAuthRepository _unauthenticatedRepository() {
  return FakeAuthRepository(stream: Stream<AuthUser?>.value(null));
}

/// Monta la app y devuelve su enrutador, obtenido desde una pantalla que
/// está debajo de `MaterialApp.router`.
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
  final context = tester.element(find.byType(Scaffold).first);
  return GoRouter.of(context);
}

void main() {
  testWidgets('sin sesión, una ruta privada redirige al login', (
    tester,
  ) async {
    final router = await _pumpApp(tester, _unauthenticatedRepository());
    expect(find.text('Inicia sesión'), findsOneWidget);

    router.go('/home');
    await tester.pumpAndSettle();

    expect(find.text('Inicia sesión'), findsOneWidget);
    expect(find.text('Saldo disponible'), findsNothing);
  });

  testWidgets('con sesión, el login redirige a la billetera', (tester) async {
    final router = await _pumpApp(tester, _authenticatedRepository());
    expect(find.text('Saldo disponible'), findsOneWidget);

    router.go('/login');
    await tester.pumpAndSettle();

    expect(find.text('Saldo disponible'), findsOneWidget);
    expect(find.text('Inicia sesión'), findsNothing);
  });

  testWidgets('el cierre de sesión desde perfil vuelve al login', (
    tester,
  ) async {
    final router = await _pumpApp(tester, _authenticatedRepository());

    router.go('/profile');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile_logout')), findsOneWidget);
    expect(find.text('estudiante@unsaac.edu.pe'), findsOneWidget);

    await tester.tap(find.byKey(const Key('profile_logout')));
    await tester.pumpAndSettle();

    expect(find.text('Inicia sesión'), findsOneWidget);
  });

  testWidgets('el detalle recibe el identificador por parámetro de ruta', (
    tester,
  ) async {
    final router = await _pumpApp(tester, _authenticatedRepository());

    router.go('/movement/tx-001');
    await tester.pumpAndSettle();

    expect(find.text('Detalle del movimiento'), findsOneWidget);
    expect(find.text('Sueldo de prácticas'), findsOneWidget);
    expect(find.text('Ruta: /movement/tx-001'), findsOneWidget);
  });

  testWidgets('una ruta inexistente muestra la página de error', (
    tester,
  ) async {
    final router = await _pumpApp(tester, _authenticatedRepository());

    router.go('/ruta-que-no-existe');
    await tester.pumpAndSettle();

    expect(find.text('No pudimos abrir esta pantalla'), findsOneWidget);
    expect(find.byKey(const Key('route_error_home')), findsOneWidget);
  });
}
