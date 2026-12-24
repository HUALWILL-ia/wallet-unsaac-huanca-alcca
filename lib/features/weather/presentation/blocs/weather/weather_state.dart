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
  const WeatherReady(this.weather);

  final Weather weather;

  @override
  List<Object?> get props => [weather];
}

final class WeatherFailure extends WeatherState {
  const WeatherFailure(this.message, this.reason);

  final String message;
  final WeatherFailureReason reason;

  @override
  List<Object?> get props => [message, reason];
}
