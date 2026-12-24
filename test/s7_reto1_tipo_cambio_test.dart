import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wallet_unsaac/features/rates/data/exchange_rate_mapper.dart';
import 'package:wallet_unsaac/features/rates/data/repositories/exchange_rate_repository.dart';
import 'package:wallet_unsaac/features/rates/domain/failures/rates_failure.dart';
import 'package:wallet_unsaac/features/rates/presentation/blocs/rates/rates_bloc.dart';
import 'package:wallet_unsaac/features/rates/presentation/blocs/rates/rates_event.dart';
import 'package:wallet_unsaac/features/rates/presentation/blocs/rates/rates_state.dart';
import 'package:wallet_unsaac/features/rates/presentation/widgets/rates_card.dart';

import 'helpers/fake_rates_repository.dart';

const _openJson = '''
{
  "result": "success",
  "provider": "https://www.exchangerate-api.com",
  "time_last_update_unix": 1796083201,
  "time_last_update_utc": "Mon, 30 Nov 2026 00:00:01 +0000",
  "base_code": "USD",
  "rates": {"USD": 1, "PEN": 3.752, "EUR": 0.86}
}
''';

ExchangeRateRepository _repository(MockClient client) => ExchangeRateRepository(
  client: client,
  timeout: const Duration(milliseconds: 200),
  retryDelay: Duration.zero,
);

Matcher _fails(RatesFailureReason reason) => throwsA(
  isA<RatesException>().having((error) => error.reason, 'reason', reason),
);

void main() {
  group('Reto 1 — ExchangeRateRepository (acceso abierto)', () {
    test('200 devuelve USD→PEN y llama a /v6/latest/USD sin clave', () async {
      late http.Request sent;
      final repository = _repository(
        MockClient((request) async {
          sent = request;
          return http.Response(_openJson, 200);
        }),
      );

      final rate = await repository.fetchUsdToPen();

      expect(rate.base, 'USD');
      expect(rate.target, 'PEN');
      expect(rate.rate, 3.752);
      expect(sent.url.host, 'open.er-api.com');
      expect(sent.url.path, '/v6/latest/USD');
      expect(sent.headers.containsKey('Authorization'), isFalse);
    });

    test('429 informa límite de consultas y no se reintenta', () async {
      var calls = 0;
      final repository = _repository(
        MockClient((_) async {
          calls++;
          return http.Response('{"result":"error"}', 429);
        }),
      );

      await expectLater(
        repository.fetchUsdToPen(),
        _fails(RatesFailureReason.rateLimited),
      );
      expect(calls, 1);
    });

    test('503 se reintenta una vez y recupera', () async {
      var calls = 0;
      final repository = _repository(
        MockClient((_) async {
          calls++;
          return calls == 1
              ? http.Response('caído', 503)
              : http.Response(_openJson, 200);
        }),
      );

      final rate = await repository.fetchUsdToPen();
      expect(rate.rate, 3.752);
      expect(calls, 2);
    });

    test('JSON sin PEN es respuesta inválida', () {
      expect(
        () => ExchangeRateMapper.fromJson({
          'result': 'success',
          'base_code': 'USD',
          'time_last_update_unix': 1796083201,
          'rates': {'USD': 1},
        }),
        throwsA(
          isA<RatesException>().having(
            (error) => error.reason,
            'reason',
            RatesFailureReason.invalidResponse,
          ),
        ),
      );
    });

    test('result=error con unsupported-code se traduce a notFound', () async {
      final repository = _repository(
        MockClient(
          (_) async => http.Response(
            '{"result":"error","error-type":"unsupported-code"}',
            200,
          ),
        ),
      );

      await expectLater(
        repository.fetchUsdToPen(),
        _fails(RatesFailureReason.notFound),
      );
    });
  });

  group('Reto 1 — RatesBloc', () {
    blocTest<RatesBloc, RatesState>(
      'éxito: Loading → Ready',
      build: () => RatesBloc(repository: FakeRatesRepository([usdToPen])),
      act: (bloc) => bloc.add(const RatesRequested()),
      expect: () => [const RatesLoading(), RatesReady(usdToPen)],
    );

    blocTest<RatesBloc, RatesState>(
      'error y reintento: Loading → Failure → Loading → Ready',
      build: () => RatesBloc(
        repository: FakeRatesRepository([
          const RatesException(
            RatesFailureReason.network,
            RatesMessages.network,
          ),
          usdToPen,
        ]),
      ),
      act: (bloc) async {
        bloc.add(const RatesRequested());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const RatesRetryRequested());
      },
      expect: () => [
        const RatesLoading(),
        const RatesFailure(RatesMessages.network, RatesFailureReason.network),
        const RatesLoading(),
        RatesReady(usdToPen),
      ],
    );
  });

  group('Reto 1 — RatesCard', () {
    testWidgets('muestra el tipo de cambio y la atribución', (tester) async {
      final repository = FakeRatesRepository([usdToPen]);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BlocProvider(
              create: (_) => RatesBloc(repository: repository),
              child: const SingleChildScrollView(child: RatesCard()),
            ),
          ),
        ),
      );

      expect(find.text('Rates By Exchange Rate API'), findsOneWidget);
      await tester.tap(find.byKey(const Key('rates_request')));
      await tester.pumpAndSettle();

      expect(find.text('1 USD = S/ 3.752'), findsOneWidget);
      expect(repository.calls, 1);
    });
  });
}
