import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_event.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_state.dart';

import 'helpers/fake_weather_repository.dart';

void main() {
  group('Sesión 7 — WeatherBloc', () {
    test('empieza en WeatherInitial (sin red al construirse)', () {
      final bloc = WeatherBloc(repository: FakeWeatherRepository([cuscoWeather]));
      addTearDown(bloc.close);

      expect(bloc.state, const WeatherInitial());
    });

    blocTest<WeatherBloc, WeatherState>(
      'éxito: [Loading, Ready]',
      build: () => WeatherBloc(repository: FakeWeatherRepository([cuscoWeather])),
      act: (bloc) => bloc.add(const WeatherRequested()),
      expect: () => [const WeatherLoading(), WeatherReady(cuscoWeather)],
    );

    blocTest<WeatherBloc, WeatherState>(
      'error: [Loading, Failure] con el mensaje del dominio',
      build: () => WeatherBloc(
        repository: FakeWeatherRepository([
          const WeatherException(
            WeatherFailureReason.network,
            WeatherMessages.network,
          ),
        ]),
      ),
      act: (bloc) => bloc.add(const WeatherRequested()),
      expect: () => [
        const WeatherLoading(),
        const WeatherFailure(
          WeatherMessages.network,
          WeatherFailureReason.network,
        ),
      ],
    );

    blocTest<WeatherBloc, WeatherState>(
      'reintento después del error vuelve a consultar y lo logra',
      build: () => WeatherBloc(
        repository: FakeWeatherRepository([
          const WeatherException(
            WeatherFailureReason.timeout,
            WeatherMessages.timeout,
          ),
          cuscoWeather,
        ]),
      ),
      act: (bloc) async {
        bloc.add(const WeatherRequested());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const WeatherRetryRequested());
      },
      expect: () => [
        const WeatherLoading(),
        const WeatherFailure(
          WeatherMessages.timeout,
          WeatherFailureReason.timeout,
        ),
        const WeatherLoading(),
        WeatherReady(cuscoWeather),
      ],
    );
  });
}
