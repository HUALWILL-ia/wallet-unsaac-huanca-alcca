import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/auth/data/mappers/firebase_auth_error_mapper.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';
import 'package:wallet_unsaac/features/auth/presentation/utils/auth_validators.dart';

AuthException _map(String code) =>
    mapFirebaseAuthException(FirebaseAuthException(code: code));

void main() {
  group('AuthValidators', () {
    test('el correo vacío o sin formato es inválido', () {
      expect(AuthValidators.email(''), 'Ingresa tu correo.');
      expect(AuthValidators.email('estudiante@'), 'Ingresa un correo válido.');
      expect(AuthValidators.email(' estudiante@unsaac.edu.pe '), isNull);
    });

    test('la contraseña exige al menos 6 caracteres', () {
      expect(AuthValidators.password(''), 'Ingresa tu contraseña.');
      expect(AuthValidators.password('12345'), 'Usa al menos 6 caracteres.');
      expect(AuthValidators.password('wallet123'), isNull);
    });

    test('la confirmación debe coincidir', () {
      expect(
        AuthValidators.confirmPassword('otra', 'wallet123'),
        'Las contraseñas no coinciden.',
      );
      expect(AuthValidators.confirmPassword('wallet123', 'wallet123'), isNull);
    });
  });

  group('mapFirebaseAuthException', () {
    test('user-not-found y wrong-password dan el mismo mensaje genérico', () {
      expect(_map('user-not-found').message, AuthMessages.invalidCredentials);
      expect(_map('wrong-password').message, AuthMessages.invalidCredentials);
      expect(
        _map('invalid-credential').reason,
        AuthFailureReason.invalidCredentials,
      );
    });

    test('traduce los códigos frecuentes sin prefijo auth/', () {
      expect(
        _map('email-already-in-use').reason,
        AuthFailureReason.emailAlreadyInUse,
      );
      expect(_map('weak-password').reason, AuthFailureReason.weakPassword);
      expect(
        _map('operation-not-allowed').reason,
        AuthFailureReason.operationNotAllowed,
      );
      expect(_map('network-request-failed').reason, AuthFailureReason.network);
    });

    test('un código desconocido termina en unknown', () {
      expect(_map('auth/wrong-password').reason, AuthFailureReason.unknown);
      expect(_map('algo-nuevo').message, AuthMessages.unknown);
    });
  });

  group('Igualdad de AuthState', () {
    test('dos AuthUnauthenticated con el mismo mensaje son iguales', () {
      expect(
        const AuthUnauthenticated(message: 'a'),
        const AuthUnauthenticated(message: 'a'),
      );
    });

    test('con mensaje y sin mensaje son distintos', () {
      expect(
        const AuthUnauthenticated(message: 'a'),
        isNot(const AuthUnauthenticated()),
      );
    });
  });
}
