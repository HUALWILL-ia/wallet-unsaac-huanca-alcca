import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:wallet_unsaac/core/config/api_config.dart';
import 'package:wallet_unsaac/features/weather/data/open_meteo_mapper.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';

/// Sesión 7: cliente REST de Open-Meteo para el clima actual de Cusco.
///
/// Concentra la red, los tiempos de espera, los reintentos y la traducción
/// de errores; el bloc solo ve `Weather` o `WeatherException`.
class OpenMeteoWeatherRepository implements WeatherRepository {
  OpenMeteoWeatherRepository({
    http.Client? client,
    Uri? endpoint,
    this.timeout = const Duration(seconds: 8),
    this.maxRetries = 1,
    this.retryDelay = const Duration(milliseconds: 400),
  }) : _client = client ?? http.Client(),
       _endpoint = endpoint ?? defaultEndpoint();

  final http.Client _client;
  final Uri _endpoint;
  final Duration timeout;

  /// Reintentos automáticos para fallos transitorios (red, timeout, 5xx).
  final int maxRetries;
  final Duration retryDelay;

  /// `Uri.replace` arma la URL con sus parámetros codificados; nunca se
  /// concatenan cadenas a mano.
  static Uri defaultEndpoint() {
    final base = Uri.parse(ApiConfig.openMeteoBaseUrl);
    return base.replace(
      path: '${base.path}/v1/forecast',
      queryParameters: {
        'latitude': ApiConfig.cuscoLatitude.toString(),
        'longitude': ApiConfig.cuscoLongitude.toString(),
        'current': 'temperature_2m,relative_humidity_2m,wind_speed_10m,weather_code',
        'timezone': 'America/Lima',
      },
    );
  }

  @override
  Future<Weather> fetchCurrentWeather() async {
    Object? lastError;
    for (var attempt = 0; attempt <= maxRetries; attempt++) {
      try {
        return await _fetchOnce();
      } on WeatherException catch (error) {
        lastError = error;
        final retriable =
            error.reason == WeatherFailureReason.network ||
            error.reason == WeatherFailureReason.timeout ||
            error.reason == WeatherFailureReason.server;
        // 401, 404 y JSON inválido no mejoran al repetir la petición.
        if (!retriable || attempt == maxRetries) rethrow;
        if (retryDelay > Duration.zero) {
          await Future<void>.delayed(retryDelay);
        }
      }
    }
    throw lastError!;
  }

  Future<Weather> _fetchOnce() async {
    try {
      final response = await _client
          .get(
            _endpoint,
            headers: {
              'Accept': 'application/json',
              if (ApiConfig.openMeteoApiKey.isNotEmpty)
                'Authorization': 'Bearer ${ApiConfig.openMeteoApiKey}',
            },
          )
          .timeout(timeout);

      // El código HTTP se revisa ANTES de decodificar.
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw statusError(response.statusCode);
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const WeatherException(
          WeatherFailureReason.invalidResponse,
          WeatherMessages.invalidResponse,
        );
      }
      return OpenMeteoMapper.fromJson(decoded, city: ApiConfig.cuscoName);
    } on WeatherException {
      rethrow;
    } on TimeoutException {
      throw const WeatherException(
        WeatherFailureReason.timeout,
        WeatherMessages.timeout,
      );
    } on SocketException {
      throw const WeatherException(
        WeatherFailureReason.network,
        WeatherMessages.network,
      );
    } on http.ClientException {
      throw const WeatherException(
        WeatherFailureReason.network,
        WeatherMessages.network,
      );
    } on FormatException {
      throw const WeatherException(
        WeatherFailureReason.invalidResponse,
        WeatherMessages.invalidResponse,
      );
    }
  }

  /// Traduce el código HTTP a un motivo del dominio.
  static WeatherException statusError(int status) {
    if (status == 401 || status == 403) {
      return const WeatherException(
        WeatherFailureReason.unauthorized,
        WeatherMessages.unauthorized,
      );
    }
    if (status == 404) {
      return const WeatherException(
        WeatherFailureReason.notFound,
        WeatherMessages.notFound,
      );
    }
    if (status >= 500) {
      return const WeatherException(
        WeatherFailureReason.server,
        WeatherMessages.server,
      );
    }
    return WeatherException(
      WeatherFailureReason.unknown,
      '${WeatherMessages.unknown} (HTTP $status)',
    );
  }
}
