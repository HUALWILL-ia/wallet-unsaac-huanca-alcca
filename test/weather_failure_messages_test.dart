import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';

void main() {
  group('Sesión 9 — mensajes de error del clima', () {
    test('todos los motivos tienen un mensaje para el usuario', () {
      for (final reason in WeatherFailureReason.values) {
        final message = WeatherMessages.forReason(reason);
        expect(message.trim(), isNotEmpty, reason: reason.name);
        // El usuario nunca ve el nombre técnico del motivo.
        expect(message, isNot(contains(reason.name)), reason: reason.name);
      }
    });

    test('el motivo de red conserva su mensaje', () {
      const error = WeatherException(
        WeatherFailureReason.network,
        WeatherMessages.network,
      );

      expect(WeatherMessages.forReason(error.reason), error.message);
      expect(error.message, contains('Sin conexión'));
    });
  });
}
