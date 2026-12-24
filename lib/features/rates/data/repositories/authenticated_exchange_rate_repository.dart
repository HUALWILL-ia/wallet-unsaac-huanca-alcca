import 'package:http/http.dart' as http;
import 'package:wallet_unsaac/core/config/api_config.dart';
import 'package:wallet_unsaac/features/rates/data/repositories/exchange_rate_repository.dart';
import 'package:wallet_unsaac/features/rates/domain/entities/exchange_rate.dart';
import 'package:wallet_unsaac/features/rates/domain/failures/rates_failure.dart';

/// Sesión 7 · Reto 3: ExchangeRate-API v6 con clave.
///
/// `GET https://v6.exchangerate-api.com/v6/latest/USD` con
/// `Authorization: Bearer <clave>`. La clave va en la cabecera y no en la
/// ruta, para que no quede en registros de URL ni en capturas.
///
/// La clave llega por `--dart-define=EXCHANGE_RATE_API_KEY=...`: no está en
/// el código, ni en el README, ni en la caché.
class AuthenticatedExchangeRateRepository extends ExchangeRateRepository {
  AuthenticatedExchangeRateRepository({
    required String apiKey,
    http.Client? client,
    Uri? endpoint,
    super.timeout,
    super.maxRetries,
    super.retryDelay,
  }) : _apiKey = apiKey,
       super(client: client, endpoint: endpoint ?? authenticatedEndpoint());

  final String _apiKey;

  static Uri authenticatedEndpoint() {
    final base = Uri.parse(ApiConfig.exchangeRateAuthBaseUrl);
    return base.replace(path: '${base.path}/v6/latest/USD');
  }

  @override
  Map<String, String> get headers => {
    ...super.headers,
    'Authorization': 'Bearer $_apiKey',
  };

  @override
  Future<ExchangeRate> fetchUsdToPen() {
    if (_apiKey.trim().isEmpty) {
      // No tiene sentido llamar sin credencial: se informa sin usar la red.
      throw const RatesException(
        RatesFailureReason.unauthorized,
        RatesMessages.missingKey,
      );
    }
    return super.fetchUsdToPen();
  }

  /// Nunca exponer la clave al depurar.
  @override
  String toString() => 'AuthenticatedExchangeRateRepository(clave: ***)';
}
