import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_cache.dart';

/// Sesión 7 · Reto 2: caché en memoria (pruebas y modo sin disco).
class InMemoryWeatherCache implements WeatherCache {
  InMemoryWeatherCache([this._value]);

  CachedWeather? _value;

  @override
  Future<CachedWeather?> read() async => _value;

  @override
  Future<void> save(Weather weather, DateTime savedAt) async {
    _value = CachedWeather(weather: weather, savedAt: savedAt);
  }
}

/// Sesión 7 · Reto 2: caché persistente con `shared_preferences`.
///
/// Sobrevive al cierre de la app: si al volver no hay red, se muestra el
/// último clima con la marca «Desactualizado».
class SharedPrefsWeatherCache implements WeatherCache {
  SharedPrefsWeatherCache({Future<SharedPreferences> Function()? preferences})
    : _open = preferences ?? SharedPreferences.getInstance;

  static const String storageKey = 'wallet.weather_cache';

  /// Se abre al primer uso, no al construir: la pantalla no toca el disco
  /// hasta que el usuario consulta el clima.
  final Future<SharedPreferences> Function() _open;

  Future<SharedPreferences> get _preferences => _open();

  @override
  Future<CachedWeather?> read() async {
    try {
      final raw = (await _preferences).getString(storageKey);
      if (raw == null) return null;
      return decode(raw);
    } catch (_) {
      // Valor corrupto o de otro tipo: se ignora, no rompe la tarjeta.
      return null;
    }
  }

  @override
  Future<void> save(Weather weather, DateTime savedAt) async {
    await (await _preferences).setString(storageKey, encode(weather, savedAt));
  }

  /// Solo datos de dominio: ni URL, ni cabeceras, ni clave.
  static String encode(Weather weather, DateTime savedAt) => jsonEncode({
    'city': weather.city,
    'temperatureC': weather.temperatureC,
    'windSpeedKmh': weather.windSpeedKmh,
    'weatherCode': weather.weatherCode,
    'condition': weather.condition,
    'observedAt': weather.observedAt.toIso8601String(),
    'savedAt': savedAt.toIso8601String(),
  });

  static CachedWeather? decode(String raw) {
    final json = jsonDecode(raw);
    if (json is! Map<String, dynamic>) return null;
    final city = json['city'];
    final temperature = json['temperatureC'];
    final wind = json['windSpeedKmh'];
    final code = json['weatherCode'];
    final condition = json['condition'];
    final observedAt = DateTime.tryParse('${json['observedAt']}');
    final savedAt = DateTime.tryParse('${json['savedAt']}');
    if (city is! String ||
        temperature is! num ||
        wind is! num ||
        code is! num ||
        condition is! String ||
        observedAt == null ||
        savedAt == null) {
      return null;
    }
    return CachedWeather(
      weather: Weather(
        city: city,
        temperatureC: temperature.toDouble(),
        windSpeedKmh: wind.toDouble(),
        weatherCode: code.toInt(),
        condition: condition,
        observedAt: observedAt,
      ),
      savedAt: savedAt,
    );
  }
}
