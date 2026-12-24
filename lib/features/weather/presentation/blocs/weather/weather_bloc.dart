import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_event.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_state.dart';

/// SesiÃ³n 7: bloc que gobierna la consulta del clima externo.
///
/// No conoce HTTP ni JSON: llama al contrato y traduce el resultado a un
/// estado. Es independiente del `MovementsBloc`: si el clima falla, la
/// billetera sigue funcionando.
class WeatherBloc extends Bloc<WeatherEvent, WeatherState> {
  WeatherBloc({required this._repository}) : super(const WeatherInitial()) {
    on<WeatherRequested>(_onRequested);
    on<WeatherRetryRequested>(_onRequested);
  }

  final WeatherRepository _repository;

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
    } on WeatherException catch (error) {
      if (emit.isDone) return;
      emit(WeatherFailure(error.message, error.reason));
    } on Exception {
      if (emit.isDone) return;
      emit(
        const WeatherFailure(
          WeatherMessages.unknown,
          WeatherFailureReason.unknown,
        ),
      );
    }
  }
}
