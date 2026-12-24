import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wallet_unsaac/features/rates/data/repositories/authenticated_exchange_rate_repository.dart';
import 'package:wallet_unsaac/features/rates/domain/failures/rates_failure.dart';
import 'package:wallet_unsaac/features/rates/presentation/blocs/rates/rates_bloc.dart';
import 'package:wallet_unsaac/features/rates/presentation/widgets/rates_card.dart';

import 'helpers/fake_rates_repository.dart';

/// Clave ficticia solo para pruebas: no es una credencial real.
const _testKey = 'clave-de-prueba';

const _authJson = '''
{
  "result": "success",
  "time_last_update_unix": 1796083201,
  "base_code": "USD",
  "conversion_rates": {"USD": 1, "PEN": 3.752}
}
''';

AuthenticatedExchangeRateRepository _repository(
  MockClient client, {
  String apiKey = _testKey,
}) => AuthenticatedExchangeRateRepository(
  apiKey: apiKey,
  client: client,
  timeout: const Duration(milliseconds: 200),
  retryDelay: Duration.zero,
);

Matcher _fails(RatesFailureReason reason, String message) => throwsA(
  isA<RatesException>()
      .having((error) => error.reason, 'reason', reason)
      .having((error) => error.message, 'message', message),
);

void main() {
  group('Reto 3 — AuthenticatedExchangeRateRepository', () {
    test('envía Authorization: Bearer y no pone la clave en la URL', () async {
      late http.Request sent;
      final repository = _repository(
        MockClient((request) async {
          sent = request;
          return http.Response(_authJson, 200);
        }),
      );

      final rate = await repository.fetchUsdToPen();

      expect(rate.rate, 3.752);
      expect(sent.headers['Authorization'], 'Bearer $_testKey');
      expect(sent.url.host, 'v6.exchangerate-api.com');
      expect(sent.url.path, '/v6/latest/USD');
      expect(sent.url.toString(), isNot(contains(_testKey)));
    });

    test('401 da un mensaje específico de clave inválida, sin reintento', () async {
      var calls = 0;
      final repository = _repository(
        MockClient((_) async {
          calls++;
          return http.Response('', 401);
        }),
      );

      await expectLater(
        repository.fetchUsdToPen(),
        _fails(RatesFailureReason.unauthorized, RatesMessages.unauthorized),
      );
      expect(calls, 1);
    });

    test('403 da un mensaje distinto: clave válida sin permiso', () async {
      final repository = _repository(
        MockClient((_) async => http.Response('', 403)),
      );

      await expectLater(
        repository.fetchUsdToPen(),
        _fails(RatesFailureReason.forbidden, RatesMessages.forbidden),
      );
    });

    test('403 con error-type invalid-key se informa como clave inválida', () async {
      final repository = _repository(
        MockClient(
          (_) async => http.Response(
            '{"result":"error","error-type":"invalid-key"}',
            403,
          ),
        ),
      );

      await expectLater(
        repository.fetchUsdToPen(),
        _fails(RatesFailureReason.unauthorized, RatesMessages.unauthorized),
      );
    });

    test('200 con error-type invalid-key se trata como 401', () async {
      final repository = _repository(
        MockClient(
          (_) async => http.Response(
            '{"result":"error","error-type":"invalid-key"}',
            200,
          ),
        ),
      );

      await expectLater(
        repository.fetchUsdToPen(),
        _fails(RatesFailureReason.unauthorized, RatesMessages.unauthorized),
      );
    });

    test('sin clave no llama a la red e indica cómo configurarla', () async {
      var calls = 0;
      final repository = _repository(
        MockClient((_) async {
          calls++;
          return http.Response(_authJson, 200);
        }),
        apiKey: '',
      );

      expect(
        repository.fetchUsdToPen,
        _fails(RatesFailureReason.unauthorized, RatesMessages.missingKey),
      );
      expect(calls, 0);
      expect(repository.toString(), isNot(contains(_testKey)));
    });
  });

  group('Reto 3 — RatesCard', () {
    testWidgets('el 401 se muestra con su mensaje y «Reintentar»', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BlocProvider(
              create: (_) => RatesBloc(
                repository: FakeRatesRepository([
                  const RatesException(
                    RatesFailureReason.unauthorized,
                    RatesMessages.unauthorized,
                  ),
                ]),
              ),
              child: const SingleChildScrollView(
                child: RatesCard(
                  sourceLabel: 'Rates By Exchange Rate API · con clave',
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('rates_request')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Clave rechazada (401)'), findsOneWidget);
      expect(find.byKey(const Key('rates_retry')), findsOneWidget);
      expect(find.text('Rates By Exchange Rate API · con clave'), findsOneWidget);
    });
  });
}
