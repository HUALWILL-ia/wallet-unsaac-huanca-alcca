import 'package:equatable/equatable.dart';

/// Sesión 7: eventos del clima.
sealed class WeatherEvent extends Equatable {
  const WeatherEvent();

  @override
  List<Object?> get props => const [];
}

/// El usuario pulsó «Consultar clima» o «Actualizar».
final class WeatherRequested extends WeatherEvent {
  const WeatherRequested();
}

/// El usuario pulsó «Reintentar» después de un error.
final class WeatherRetryRequested extends WeatherEvent {
  const WeatherRetryRequested();
}
