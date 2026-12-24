import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wallet_unsaac/features/weather/data/open_meteo_mapper.dart';
import 'package:wallet_unsaac/features/weather/data/repositories/open_meteo_weather_repository.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';

const _validJson = '''
{
  "latitude": -13.5,
  "longitude": -71.97,
  "current": {
    "time": "2026-11-30T16:00",
    "temperature_2m": 14.2,
    "relative_humidity_2m": 61,
    "wind_speed_10m": 9.5,
    "weather_code": 2
  }
}
''';

OpenMeteoWeatherRepository _repository(MockClient client) =>
    OpenMeteoWeatherRepository(
      client: client,
      timeout: const Duration(milliseconds: 200),
      retryDelay: Duration.zero,
    );

Matcher _fails(WeatherFailureReason reason) => throwsA(
  isA<WeatherException>().having((error) => error.reason, 'reason', reason),
);

void main() {
  group('SesiÃ³n 7 â€” OpenMeteoWeatherRepository con MockClient', () {
    test('200 con JSON vÃ¡lido devuelve el clima y envÃ­a Uri y cabeceras', () async {
      late http.Request sent;
      final repository = _repository(
        MockClient((request) async {
          sent = request;
          return http.Response(_validJson, 200);
        }),
      );

      final weather = await repository.fetchCurrentWeather();

      expect(weather.temperatureC, 14.2);
      expect(weather.windSpeedKmh, 9.5);
      expect(weather.condition, 'Parcialmente nublado');
      expect(sent.url.path, '/v1/forecast');
      expect(sent.url.queryParameters['latitude'], '-13.5318');
      expect(sent.url.queryParameters['current'], contains('temperature_2m'));
      expect(sent.headers['Accept'], 'application/json');
    });

    test('500 se reintenta una vez y luego informa server', () async {
      var calls = 0;
      final repository = _repository(
        MockClient((_) async {
          calls++;
          return http.Response('error', 500);
        }),
      );

      await expectLater(
        repository.fetchCurrentWeather(),
        _fails(WeatherFailureReason.server),
      );
      expect(calls, 2);
    });

    test('500 y luego 200: el reintento automÃ¡tico recupera el clima', () async {
      var calls = 0;
      final repository = _repository(
        MockClient((_) async {
          calls++;
          return calls == 1
              ? http.Response('error', 503)
              : http.Response(_validJson, 200);
        }),
      );

      final weather = await repository.fetchCurrentWeather();

      expect(weather.temperatureC, 14.2);
      expect(calls, 2);
    });

    test('401 no se reintenta', () async {
      var calls = 0;
      final repository = _repository(
        MockClient((_) async {
          calls++;
          return http.Response('unauthorized', 401);
        }),
      );

      await expectLater(
        repository.fetchCurrentWeather(),
        _fails(WeatherFailureReason.unauthorized),
      );
      expect(calls, 1);
    });

    test('404 informa notFound', () async {
      final repository = _repository(
        MockClient((_) async => http.Response('not found', 404)),
      );

      await expectLater(
        repository.fetchCurrentWeather(),
        _fails(WeatherFailureReason.notFound),
      );
    });

    test('JSON invÃ¡lido informa invalidResponse sin reintentar', () async {
      var calls = 0;
      final repository = _repository(
        MockClient((_) async {
          calls++;
          return http.Response('{"current": "no es un objeto"}', 200);
        }),
      );

      await expectLater(
        repository.fetchCurrentWeather(),
        _fails(WeatherFailureReason.invalidResponse),
      );
      expect(calls, 1);
    });

    test('texto que no es JSON informa invalidResponse', () async {
      final repository = _repository(
        MockClient((_) async => http.Response('<html>proxy</html>', 200)),
      );

      await expectLater(
        repository.fetchCurrentWeather(),
        _fails(WeatherFailureReason.invalidResponse),
      );
    });

    test('timeout informa timeout', () async {
      final repository = _repository(
        MockClient((_) async {
          await Future<void>.delayed(const Duration(seconds: 1));
          return http.Response(_validJson, 200);
        }),
      );

      await expectLater(
        repository.fetchCurrentWeather(),
        _fails(WeatherFailureReason.timeout),
      );
    });

    test('falla de red (SocketException) informa network', () async {
      final repository = _repository(
        MockClient((_) async => throw const SocketException('sin red')),
      );

      await expectLater(
        repository.fetchCurrentWeather(),
        _fails(WeatherFailureReason.network),
      );
    });

    test('el mapper traduce cÃ³digos WMO a condiciones legibles', () {
      expect(OpenMeteoMapper.describeWeatherCode(0), 'Despejado');
      expect(OpenMeteoMapper.describeWeatherCode(63), 'Lluvia');
      expect(OpenMeteoMapper.describeWeatherCode(95), 'Tormenta');
    });
  });
}
