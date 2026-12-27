import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';

/// Sesión 9: el repositorio se simula con mocktail. La prueba no usa
/// Firebase ni la implementación en memoria: controla exactamente qué
/// responde el repositorio y verifica cuántas veces se llamó.
class _MockAuthRepository extends Mock implements AuthRepository {}

const _user = AuthUser(
  uid: 'uid-1',
  email: 'estudiante@unsaac.edu.pe',
  displayName: 'Estudiante UNSAAC',
);

void main() {
  late _MockAuthRepository repository;

  setUp(() => repository = _MockAuthRepository());

  group('Sesión 9 — AuthBloc con mocktail', () {
    blocTest<AuthBloc, AuthState>(
      'login correcto: Loading → Authenticated y signIn se llama una vez',
      setUp: () => when(
        () => repository.signIn(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => _user),
      build: () => AuthBloc(repository: repository),
      act: (bloc) => bloc.add(
        const AuthLoginRequested(
          email: 'estudiante@unsaac.edu.pe',
          password: 'wallet123',
        ),
      ),
      expect: () => [const AuthLoading(), const AuthAuthenticated(_user)],
      verify: (_) => verify(
        () => repository.signIn(
          email: 'estudiante@unsaac.edu.pe',
          password: 'wallet123',
        ),
      ).called(1),
    );

    blocTest<AuthBloc, AuthState>(
      'credenciales incorrectas: Unauthenticated con el mensaje del dominio',
      setUp: () => when(
        () => repository.signIn(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenThrow(
        const AuthException(
          AuthFailureReason.invalidCredentials,
          AuthMessages.invalidCredentials,
        ),
      ),
      build: () => AuthBloc(repository: repository),
      act: (bloc) => bloc.add(
        const AuthLoginRequested(
          email: 'estudiante@unsaac.edu.pe',
          password: 'incorrecta',
        ),
      ),
      expect: () => [
        const AuthLoading(),
        const AuthUnauthenticated(message: AuthMessages.invalidCredentials),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'sesión restaurada: el stream produce Authenticated',
      setUp: () => when(
        () => repository.authStateChanges(),
      ).thenAnswer((_) => Stream.value(_user)),
      build: () => AuthBloc(repository: repository),
      act: (bloc) => bloc.add(const AuthStarted()),
      expect: () => [const AuthLoading(), const AuthAuthenticated(_user)],
      verify: (_) => verify(() => repository.authStateChanges()).called(1),
    );

    blocTest<AuthBloc, AuthState>(
      'cierre de sesión: Loading → Unauthenticated y signOut una vez',
      setUp: () => when(() => repository.signOut()).thenAnswer((_) async {}),
      build: () => AuthBloc(repository: repository),
      seed: () => const AuthAuthenticated(_user),
      act: (bloc) => bloc.add(const AuthLogoutRequested()),
      expect: () => [
        const AuthLoading(),
        const AuthUnauthenticated(
          message: AuthMessages.signedOut,
          reason: SignOutReason.userRequested,
        ),
      ],
      verify: (_) => verify(() => repository.signOut()).called(1),
    );
  });
}
