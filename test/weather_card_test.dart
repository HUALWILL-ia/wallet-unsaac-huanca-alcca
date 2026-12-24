import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'package:wallet_unsaac/features/weather/presentation/widgets/weather_card.dart';

import 'helpers/fake_weather_repository.dart';

Widget _card(FakeWeatherRepository repository) => MaterialApp(
  home: Scaffold(
    body: BlocProvider(
      create: (_) => WeatherBloc(repository: repository),
      child: const SingleChildScrollView(child: WeatherCard()),
    ),
  ),
);

void main() {
  group('Sesión 7 — WeatherCard', () {
    testWidgets('consultar muestra temperatura y condición', (tester) async {
      final repository = FakeWeatherRepository([cuscoWeather]);
      await tester.pumpWidget(_card(repository));

      expect(find.text('Consultar clima'), findsOneWidget);
      await tester.tap(find.byKey(const Key('weather_request')));
      await tester.pumpAndSettle();

      expect(find.text('14.2 °C'), findsOneWidget);
      expect(find.textContaining('Parcialmente nublado'), findsOneWidget);
      expect(repository.calls, 1);
    });

    testWidgets('el error muestra el mensaje y «Reintentar» vuelve a llamar', (
      tester,
    ) async {
      final repository = FakeWeatherRepository([
        const WeatherException(
          WeatherFailureReason.server,
          WeatherMessages.server,
        ),
        cuscoWeather,
      ]);
      await tester.pumpWidget(_card(repository));

      await tester.tap(find.byKey(const Key('weather_request')));
      await tester.pumpAndSettle();
      expect(find.text(WeatherMessages.server), findsOneWidget);
      expect(find.text('Reintentar'), findsOneWidget);

      await tester.tap(find.byKey(const Key('weather_retry')));
      await tester.pumpAndSettle();

      expect(repository.calls, 2);
      expect(find.text('14.2 °C'), findsOneWidget);
    });
  });
}
