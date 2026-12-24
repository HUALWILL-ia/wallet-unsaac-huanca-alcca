import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';

/// Sesión 7: estados de la tarjeta de clima.
sealed class WeatherState extends Equatable {
  const WeatherState();

  @override
  List<Object?> get props => const [];
}

/// Aún no se consultó: la pantalla no depende de la red al construirse.
final class WeatherInitial extends WeatherState {
  const WeatherInitial();
}

final class WeatherLoading extends WeatherState {
  const WeatherLoading();
}

final class WeatherReady extends WeatherState {
  const WeatherReady(this.weather, {this.staleSince, this.notice});

  final Weather weather;

  /// Reto 2: si no es nulo, el dato viene de la caché guardada en esa fecha.
  final DateTime? staleSince;

  /// Reto 2: motivo por el que no se pudo actualizar (por ejemplo, sin red).
  final String? notice;

  bool get isStale => staleSince != null;

  @override
  List<Object?> get props => [weather, staleSince, notice];
}

final class WeatherFailure extends WeatherState {
  const WeatherFailure(this.message, this.reason);

  final String message;
  final WeatherFailureReason reason;

  @override
  List<Object?> get props => [message, reason];
}
