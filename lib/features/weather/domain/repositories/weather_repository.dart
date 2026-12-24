import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';

/// Sesión 7: contrato del servicio de clima. El dominio no importa `http`
/// ni `dart:convert`.
abstract interface class WeatherRepository {
  /// Clima actual. Lanza `WeatherException` con un motivo si falla.
  Future<Weather> fetchCurrentWeather();
}
