import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_event.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_state.dart';

import 'helpers/fake_weather_repository.dart';

/// Sesión 9: el clima se simula con mocktail; no se llama a Open-Meteo.
class _MockWeatherRepository extends Mock implements WeatherRepository {}

void main() {
  late _MockWeatherRepository repository;

  setUp(() => repository = _MockWeatherRepository());

  group('Sesión 9 — WeatherBloc con mocktail', () {
    blocTest<WeatherBloc, WeatherState>(
      'éxito: Loading → Ready y el repositorio se consulta una vez',
      setUp: () => when(
        () => repository.fetchCurrentWeather(),
      ).thenAnswer((_) async => cuscoWeather),
      build: () => WeatherBloc(repository: repository),
      act: (bloc) => bloc.add(const WeatherRequested()),
      expect: () => [const WeatherLoading(), WeatherReady(cuscoWeather)],
      verify: (_) =>
          verify(() => repository.fetchCurrentWeather()).called(1),
    );

    blocTest<WeatherBloc, WeatherState>(
      'timeout: Loading → Failure con el motivo',
      setUp: () => when(() => repository.fetchCurrentWeather()).thenThrow(
        const WeatherException(
          WeatherFailureReason.timeout,
          WeatherMessages.timeout,
        ),
      ),
      build: () => WeatherBloc(repository: repository),
      act: (bloc) => bloc.add(const WeatherRequested()),
      expect: () => [
        const WeatherLoading(),
        const WeatherFailure(
          WeatherMessages.timeout,
          WeatherFailureReason.timeout,
        ),
      ],
    );
  });
}
