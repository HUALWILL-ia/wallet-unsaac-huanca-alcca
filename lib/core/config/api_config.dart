/// Sesión 7: configuración de servicios externos leída en tiempo de
/// compilación.
///
/// Los valores se inyectan con `--dart-define`; nunca se escriben en el
/// repositorio. Open-Meteo no requiere clave, pero el mecanismo queda listo
/// para un servicio que sí la necesite.
abstract final class ApiConfig {
  static const String openMeteoBaseUrl = String.fromEnvironment(
    'OPEN_METEO_BASE_URL',
    defaultValue: 'https://api.open-meteo.com',
  );

  static const String openMeteoApiKey = String.fromEnvironment(
    'OPEN_METEO_API_KEY',
  );

  /// Sesión 7 · Reto 1: tipo de cambio (ExchangeRate-API, acceso abierto).
  static const String exchangeRateBaseUrl = String.fromEnvironment(
    'EXCHANGE_RATE_BASE_URL',
    defaultValue: 'https://open.er-api.com',
  );

  /// Sesión 7 · Reto 3: API con clave. La clave NUNCA se escribe aquí:
  /// `flutter run --dart-define=EXCHANGE_RATE_API_KEY=...`
  static const String exchangeRateApiKey = String.fromEnvironment(
    'EXCHANGE_RATE_API_KEY',
  );

  static const String exchangeRateAuthBaseUrl = String.fromEnvironment(
    'EXCHANGE_RATE_AUTH_BASE_URL',
    defaultValue: 'https://v6.exchangerate-api.com',
  );

  static bool get hasExchangeRateKey => exchangeRateApiKey.isNotEmpty;

  static const double cuscoLatitude = -13.5318;
  static const double cuscoLongitude = -71.9675;
  static const String cuscoName = 'Cusco';
}
