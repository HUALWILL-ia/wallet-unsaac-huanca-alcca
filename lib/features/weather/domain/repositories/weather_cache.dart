import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';

/// Sesión 7 · Reto 2: último clima válido y cuándo se guardó.
class CachedWeather extends Equatable {
  const CachedWeather({required this.weather, required this.savedAt});

  final Weather weather;
  final DateTime savedAt;

  @override
  List<Object?> get props => [weather, savedAt];
}

/// Sesión 7 · Reto 2: contrato de la caché de la última respuesta.
///
/// Solo guarda datos de dominio ya validados. Nunca guarda la URL, las
/// cabeceras ni la clave de la API.
abstract interface class WeatherCache {
  Future<CachedWeather?> read();

  Future<void> save(Weather weather, DateTime savedAt);
}
