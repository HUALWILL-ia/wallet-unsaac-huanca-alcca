import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_cache.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_event.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_state.dart';

/// SesiÃ³n 7: bloc que gobierna la consulta del clima externo.
///
/// No conoce HTTP ni JSON: llama al contrato y traduce el resultado a un
/// estado. Es independiente del `MovementsBloc`: si el clima falla, la
/// billetera sigue funcionando.
class WeatherBloc extends Bloc<WeatherEvent, WeatherState> {
  WeatherBloc({
    required this._repository,
    this._cache,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(const WeatherInitial()) {
    on<WeatherRequested>(_onRequested);
    on<WeatherRetryRequested>(_onRequested);
  }

  final WeatherRepository _repository;

  /// Reto 2: Ãºltima respuesta vÃ¡lida. Opcional: sin cachÃ©, un fallo muestra
  /// el error como en el taller.
  final WeatherCache? _cache;
  final DateTime Function() _clock;

  Future<void> _onRequested(
    WeatherEvent event,
    Emitter<WeatherState> emit,
  ) async {
    // Evita dos consultas a la vez si el usuario pulsa dos veces.
    if (state is WeatherLoading) return;
    emit(const WeatherLoading());
    try {
      final weather = await _repository.fetchCurrentWeather();
      if (emit.isDone) return;
      emit(WeatherReady(weather));
      await _saveQuietly(weather);
    } on WeatherException catch (error) {
      await _emitCachedOr(emit, error.message, error.reason);
    } on Exception {
      await _emitCachedOr(
        emit,
        WeatherMessages.unknown,
        WeatherFailureReason.unknown,
      );
    }
  }

  /// Reto 2: si hay un dato guardado, se muestra marcado como desactualizado;
  /// si no, el error normal.
  Future<void> _emitCachedOr(
    Emitter<WeatherState> emit,
    String message,
    WeatherFailureReason reason,
  ) async {
    CachedWeather? cached;
    try {
      cached = await _cache?.read();
    } on Exception {
      cached = null;
    }
    if (emit.isDone) return;
    if (cached != null) {
      emit(
        WeatherReady(
          cached.weather,
          staleSince: cached.savedAt,
          notice: message,
        ),
      );
    } else {
      emit(WeatherFailure(message, reason));
    }
  }

  /// Un fallo al escribir la cachÃ© no debe convertir un Ã©xito en error.
  Future<void> _saveQuietly(Weather weather) async {
    try {
      await _cache?.save(weather, _clock());
    } on Exception {
      // Se ignora: el usuario ya ve el dato actual.
    }
  }
}
