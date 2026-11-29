import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';

import 'helpers/fake_auth_repository.dart';

const AuthUser _user = AuthUser(
  uid: 'uid-001',
  email: 'estudiante@unsaac.edu.pe',
  displayName: 'Estudiante UNSAAC',
);

FakeAuthRepository _unauthenticated({
  AuthUser? signInResult,
  AuthException? signInError,
}) {
  final repository = FakeAuthRepository(
    stream: Stream<AuthUser?>.value(null),
    signInResult: signInResult,
  );
  repository.signInError = signInError;
  return repository;
}

Future<void> _pumpApp(
  WidgetTester tester,
  FakeAuthRepository repository,
) async {
  // Pantalla de teléfono alta: el formulario entra sin desplazarse.
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    WalletApp(
      firebaseStatus: const FirebaseStatus.notConfigured(),
      authRepository: repository,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('el formulario de acceso valida correo y contraseña', (
    tester,
  ) async {
    await _pumpApp(tester, _unauthenticated());

    expect(find.text('Inicia sesión'), findsOneWidget);

    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();

    expect(find.text('Ingresa tu correo.'), findsOneWidget);
    expect(find.text('Ingresa tu contraseña.'), findsOneWidget);
  });

  testWidgets('un inicio de sesión correcto abre la billetera', (
    tester,
  ) async {
    await _pumpApp(tester, _unauthenticated(signInResult: _user));

    await tester.enterText(
      find.byKey(const Key('login_email')),
      'estudiante@unsaac.edu.pe',
    );
    await tester.enterText(find.byKey(const Key('login_password')), 'wallet123');
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();

    expect(find.text('Saldo disponible'), findsOneWidget);
    expect(find.text('S/ 1,274.60'), findsOneWidget);
  });

  testWidgets('un fallo de acceso muestra el mensaje del bloc', (tester) async {
    await _pumpApp(
      tester,
      _unauthenticated(
        signInError: const AuthException(
          AuthFailureReason.invalidCredentials,
          AuthMessages.invalidCredentials,
        ),
      ),
    );

    await tester.enterText(
      find.byKey(const Key('login_email')),
      'estudiante@unsaac.edu.pe',
    );
    await tester.enterText(
      find.byKey(const Key('login_password')),
      'incorrecta',
    );
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();

    expect(find.text(AuthMessages.invalidCredentials), findsOneWidget);
    expect(find.text('Inicia sesión'), findsOneWidget);
  });

  testWidgets('el registro exige que las contraseñas coincidan', (
    tester,
  ) async {
    await _pumpApp(tester, _unauthenticated());

    await tester.ensureVisible(find.byKey(const Key('login_register')));
    await tester.tap(find.byKey(const Key('login_register')));
    await tester.pumpAndSettle();
    expect(find.text('Crea tu cuenta'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('register_email')),
      'nuevo@unsaac.edu.pe',
    );
    await tester.enterText(
      find.byKey(const Key('register_password')),
      'wallet123',
    );
    await tester.enterText(
      find.byKey(const Key('register_confirm')),
      'wallet124',
    );
    await tester.ensureVisible(find.byKey(const Key('register_submit')));
    await tester.tap(find.byKey(const Key('register_submit')));
    await tester.pumpAndSettle();

    expect(find.text('Las contraseñas no coinciden.'), findsOneWidget);
  });

  testWidgets('cerrar sesión desde el menú vuelve al acceso', (tester) async {
    await _pumpApp(
      tester,
      FakeAuthRepository(user: _user, stream: Stream<AuthUser?>.value(_user)),
    );
    expect(find.text('Saldo disponible'), findsOneWidget);

    await tester.tap(find.byTooltip('Más opciones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(find.text('¿Cerrar sesión?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Cerrar sesión'));
    await tester.pumpAndSettle();

    expect(find.text('Inicia sesión'), findsOneWidget);
  });
}
