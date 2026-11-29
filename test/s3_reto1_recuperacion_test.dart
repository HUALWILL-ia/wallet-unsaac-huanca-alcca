import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';

import 'helpers/fake_auth_repository.dart';

void main() {
  group('Sesión 3 · Reto 1 — Recuperación de contraseña', () {
    late FakeAuthRepository repository;

    blocTest<AuthBloc, AuthState>(
      'el envío correcto muestra el mensaje genérico',
      setUp: () => repository = FakeAuthRepository(),
      build: () => AuthBloc(repository: repository),
      act: (bloc) => bloc.add(
        const AuthPasswordResetRequested(email: 'estudiante@unsaac.edu.pe'),
      ),
      expect: () => [
        const AuthLoading(),
        const AuthUnauthenticated(message: AuthMessages.passwordResetSent),
      ],
      verify: (_) =>
          expect(repository.resetEmails, ['estudiante@unsaac.edu.pe']),
    );

    blocTest<AuthBloc, AuthState>(
      'un correo no registrado recibe el MISMO mensaje (no revela cuentas)',
      build: () => AuthBloc(
        repository: FakeAuthRepository()
          ..resetError = const AuthException(
            AuthFailureReason.invalidCredentials,
            AuthMessages.invalidCredentials,
          ),
      ),
      act: (bloc) => bloc.add(
        const AuthPasswordResetRequested(email: 'nadie@unsaac.edu.pe'),
      ),
      expect: () => [
        const AuthLoading(),
        const AuthUnauthenticated(message: AuthMessages.passwordResetSent),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'un error de red sí se informa como error',
      build: () => AuthBloc(
        repository: FakeAuthRepository()
          ..resetError = const AuthException(
            AuthFailureReason.network,
            AuthMessages.network,
          ),
      ),
      act: (bloc) => bloc.add(
        const AuthPasswordResetRequested(email: 'estudiante@unsaac.edu.pe'),
      ),
      expect: () => [
        const AuthLoading(),
        const AuthUnauthenticated(message: AuthMessages.network),
      ],
    );

    testWidgets('el enlace del login envía el correo y muestra el aviso', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final fake = FakeAuthRepository(stream: Stream<AuthUser?>.value(null));

      await tester.pumpWidget(
        WalletApp(
          firebaseStatus: const FirebaseStatus.notConfigured(),
          authRepository: fake,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('login_forgot')));
      await tester.pumpAndSettle();
      expect(find.text('Recuperar contraseña'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('reset_email')),
        'estudiante@unsaac.edu.pe',
      );
      await tester.tap(find.byKey(const Key('reset_submit')));
      await tester.pumpAndSettle();

      expect(fake.resetEmails, ['estudiante@unsaac.edu.pe']);
      expect(find.text(AuthMessages.passwordResetSent), findsOneWidget);
      expect(find.text('Inicia sesión'), findsOneWidget);
    });
  });
}
