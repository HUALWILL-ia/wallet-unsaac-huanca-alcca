import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';

/// Sesión 7: doble del servicio de clima. Devuelve [results] en orden: un
/// `Weather` o una `WeatherException` por llamada.
class FakeWeatherRepository implements WeatherRepository {
  FakeWeatherRepository(this.results);

  final List<Object> results;
  int calls = 0;

  @override
  Future<Weather> fetchCurrentWeather() async {
    final result = results[calls < results.length ? calls : results.length - 1];
    calls++;
    if (result is WeatherException) throw result;
    return result as Weather;
  }
}

final cuscoWeather = Weather(
  city: 'Cusco',
  temperatureC: 14.2,
  windSpeedKmh: 9.5,
  weatherCode: 2,
  condition: 'Parcialmente nublado',
  observedAt: DateTime(2026, 11, 30, 16),
);
