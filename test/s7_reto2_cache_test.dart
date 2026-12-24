import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/features/weather/data/weather_cache_store.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_cache.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_event.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_state.dart';
import 'package:wallet_unsaac/features/weather/presentation/widgets/weather_card.dart';

import 'helpers/fake_weather_repository.dart';

const _sinRed = WeatherException(
  WeatherFailureReason.network,
  WeatherMessages.network,
);
final _savedAt = DateTime(2026, 11, 30, 8, 15);
final _now = DateTime(2026, 11, 30, 16);

void main() {
  group('Reto 2 — WeatherBloc con caché', () {
    blocTest<WeatherBloc, WeatherState>(
      'sin red y con caché: muestra el último dato marcado como desactualizado',
      build: () => WeatherBloc(
        repository: FakeWeatherRepository([_sinRed]),
        cache: InMemoryWeatherCache(
          CachedWeather(weather: cuscoWeather, savedAt: _savedAt),
        ),
      ),
      act: (bloc) => bloc.add(const WeatherRequested()),
      expect: () => [
        const WeatherLoading(),
        WeatherReady(
          cuscoWeather,
          staleSince: _savedAt,
          notice: WeatherMessages.network,
        ),
      ],
      verify: (bloc) => expect((bloc.state as WeatherReady).isStale, isTrue),
    );

    blocTest<WeatherBloc, WeatherState>(
      'sin red y sin caché: error normal',
      build: () => WeatherBloc(
        repository: FakeWeatherRepository([_sinRed]),
        cache: InMemoryWeatherCache(),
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

    test('un éxito guarda el dato y el siguiente fallo lo recupera', () async {
      final cache = InMemoryWeatherCache();
      final bloc = WeatherBloc(
        repository: FakeWeatherRepository([cuscoWeather, _sinRed]),
        cache: cache,
        clock: () => _now,
      );

      bloc.add(const WeatherRequested());
      await expectLater(bloc.stream, emitsThrough(WeatherReady(cuscoWeather)));
      await Future<void>.delayed(Duration.zero);
      expect(await cache.read(), CachedWeather(weather: cuscoWeather, savedAt: _now));

      bloc.add(const WeatherRetryRequested());
      await expectLater(
        bloc.stream,
        emitsThrough(
          WeatherReady(
            cuscoWeather,
            staleSince: _now,
            notice: WeatherMessages.network,
          ),
        ),
      );
      await bloc.close();
    });
  });

  group('Reto 2 — SharedPrefsWeatherCache', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('guarda y lee solo datos de dominio (sin clave ni URL)', () async {
      final cache = SharedPrefsWeatherCache();
      await cache.save(cuscoWeather, _savedAt);

      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(SharedPrefsWeatherCache.storageKey)!;
      expect(raw, isNot(contains('http')));
      expect(raw.toLowerCase(), isNot(contains('key')));
      expect(
        await cache.read(),
        CachedWeather(weather: cuscoWeather, savedAt: _savedAt),
      );
    });

    test('un valor corrupto se ignora', () async {
      SharedPreferences.setMockInitialValues({
        SharedPrefsWeatherCache.storageKey: '{no es json',
      });
      expect(await SharedPrefsWeatherCache().read(), isNull);
    });
  });

  group('Reto 2 — WeatherCard', () {
    testWidgets('el usuario distingue «Desactualizado» y puede reintentar', (
      tester,
    ) async {
      final repository = FakeWeatherRepository([_sinRed, cuscoWeather]);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BlocProvider(
              create: (_) => WeatherBloc(
                repository: repository,
                cache: InMemoryWeatherCache(
                  CachedWeather(weather: cuscoWeather, savedAt: _savedAt),
                ),
              ),
              child: const SingleChildScrollView(child: WeatherCard()),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('weather_request')));
      await tester.pumpAndSettle();
      expect(find.text('Desactualizado'), findsOneWidget);
      expect(find.text('14.2 °C'), findsOneWidget);
      expect(find.textContaining('30/11/2026 08:15'), findsOneWidget);

      await tester.tap(find.byKey(const Key('weather_retry')));
      await tester.pumpAndSettle();
      expect(find.text('Actual'), findsOneWidget);
      expect(find.text('Desactualizado'), findsNothing);
      expect(repository.calls, 2);
    });
  });
}
