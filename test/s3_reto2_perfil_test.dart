import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/in_memory_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';

import 'helpers/fake_auth_repository.dart';

const AuthUser _user = AuthUser(uid: 'uid-001', email: 'jhon@unsaac.edu.pe');

void main() {
  group('Sesión 3 · Reto 2 — Perfil con nombre', () {
    test('sin nombre, se muestra la parte del correo y su inicial', () {
      expect(_user.visibleName, 'jhon');
      expect(_user.initial, 'J');
    });

    test('copyWith cambia el nombre y conserva uid y correo', () {
      final updated = _user.copyWith(displayName: 'Jhon William');
      expect(updated.uid, _user.uid);
      expect(updated.email, _user.email);
      expect(updated.visibleName, 'Jhon William');
      expect(updated, isNot(_user));
    });

    blocTest<AuthBloc, AuthState>(
      'cambiar el nombre emite un autenticado nuevo sin perder el uid',
      build: () => AuthBloc(repository: FakeAuthRepository(user: _user)),
      seed: () => const AuthAuthenticated(_user),
      act: (bloc) => bloc.add(const AuthDisplayNameChanged('  Jhon William ')),
      expect: () => [
        AuthAuthenticated(
          _user.copyWith(displayName: 'Jhon William'),
          message: AuthMessages.displayNameUpdated,
        ),
      ],
      verify: (bloc) {
        final user = (bloc.state as AuthAuthenticated).user;
        expect(user.uid, 'uid-001');
        expect(user.displayName, 'Jhon William');
      },
    );

    blocTest<AuthBloc, AuthState>(
      'un nombre vacío no llama al repositorio y conserva al usuario',
      build: () => AuthBloc(
        repository: FakeAuthRepository(user: _user)
          ..updateNameError = const AuthException(
            AuthFailureReason.unknown,
            'no debería llamarse',
          ),
      ),
      seed: () => const AuthAuthenticated(_user),
      act: (bloc) => bloc.add(const AuthDisplayNameChanged('   ')),
      expect: () => [
        const AuthAuthenticated(
          _user,
          message: AuthMessages.emptyDisplayName,
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'sin sesión, cambiar el nombre se ignora',
      build: () => AuthBloc(repository: FakeAuthRepository()),
      seed: () => const AuthUnauthenticated(),
      act: (bloc) => bloc.add(const AuthDisplayNameChanged('Jhon')),
      expect: () => <AuthState>[],
    );

    testWidgets('el saludo y la inicial cambian al guardar el nombre', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        WalletApp(
          firebaseStatus: const FirebaseStatus.notConfigured(),
          authRepository: InMemoryAuthRepository(
            latency: Duration.zero,
            startSignedIn: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Hola, Estudiante UNSAAC'), findsOneWidget);

      await tester.tap(find.byTooltip('Más opciones'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cambiar nombre'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('display_name_field')),
        'Jhon William',
      );
      await tester.tap(find.byKey(const Key('display_name_save')));
      await tester.pumpAndSettle();

      expect(find.text('Hola, Jhon William'), findsOneWidget);
      expect(find.byTooltip('Sesión de Jhon William'), findsOneWidget);
      expect(find.text(AuthMessages.displayNameUpdated), findsOneWidget);
    });
  });
}
