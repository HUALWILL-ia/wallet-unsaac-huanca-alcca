import 'dart:async';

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
  group('Sesión 3 · Reto 3 — Mensajes de sesión y expiración', () {
    late StreamController<AuthUser?> session;

    setUp(() => session = StreamController<AuthUser?>());
      tearDown(() => unawaited(session.close()));

    blocTest<AuthBloc, AuthState>(
      'si el stream emite null sin pedirlo, la sesión expiró',
      build: () => AuthBloc(
        repository: FakeAuthRepository(user: _user, stream: session.stream),
      ),
      act: (bloc) async {
        bloc.add(const AuthStarted());
        session.add(_user);
        await Future<void>.delayed(Duration.zero);
        session.add(null); // el servidor invalidó la sesión
      },
      expect: () => [
        const AuthLoading(),
        const AuthAuthenticated(_user),
        const AuthUnauthenticated(
          message: AuthMessages.sessionExpired,
          reason: SignOutReason.expired,
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'un cierre voluntario NO se confunde con una expiración',
      build: () => AuthBloc(
        repository: FakeAuthRepository(user: _user, stream: session.stream),
      ),
      act: (bloc) async {
        bloc.add(const AuthStarted());
        session.add(_user);
        await Future<void>.delayed(Duration.zero);
        bloc.add(const AuthLogoutRequested());
        await Future<void>.delayed(Duration.zero);
        session.add(null); // Firebase confirma el cierre
      },
      expect: () => [
        const AuthLoading(),
        const AuthAuthenticated(_user),
        const AuthLoading(),
        const AuthUnauthenticated(
          message: AuthMessages.signedOut,
          reason: SignOutReason.userRequested,
        ),
      ],
      verify: (bloc) {
        final state = bloc.state as AuthUnauthenticated;
        expect(state.isExpired, isFalse);
      },
    );

    blocTest<AuthBloc, AuthState>(
      '«Volver a iniciar sesión» limpia el aviso de expiración',
      build: () => AuthBloc(repository: FakeAuthRepository()),
      seed: () => const AuthUnauthenticated(
        message: AuthMessages.sessionExpired,
        reason: SignOutReason.expired,
      ),
      act: (bloc) => bloc.add(const AuthReauthenticationRequested()),
      expect: () => [const AuthUnauthenticated()],
    );

    test('expired y userRequested son estados distintos', () {
      expect(
        const AuthUnauthenticated(
          message: AuthMessages.sessionExpired,
          reason: SignOutReason.expired,
        ),
        isNot(
          const AuthUnauthenticated(
            message: AuthMessages.sessionExpired,
            reason: SignOutReason.userRequested,
          ),
        ),
      );
    });

    testWidgets('la expiración muestra el SnackBar con la acción', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final auth = InMemoryAuthRepository(
        latency: Duration.zero,
        startSignedIn: true,
      );

      await tester.pumpWidget(
        WalletApp(
          firebaseStatus: const FirebaseStatus.notConfigured(),
          authRepository: auth,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Saldo disponible'), findsOneWidget);

      auth.expireSession();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Inicia sesión'), findsOneWidget);
      expect(find.text(AuthMessages.sessionExpired), findsOneWidget);
      expect(
        find.widgetWithText(SnackBarAction, 'Volver a iniciar sesión'),
        findsOneWidget,
      );
    });

    testWidgets('cerrar sesión muestra «Cerraste sesión.» sin acción', (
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

      await tester.tap(find.byTooltip('Más opciones'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cerrar sesión'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Cerrar sesión'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text(AuthMessages.signedOut), findsOneWidget);
      expect(find.byType(SnackBarAction), findsNothing);
    });
  });
}
