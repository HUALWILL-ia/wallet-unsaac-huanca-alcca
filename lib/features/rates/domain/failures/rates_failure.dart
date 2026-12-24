/// Sesión 7 · Reto 1: motivos por los que puede fallar el tipo de cambio.
enum RatesFailureReason {
  network,
  timeout,
  unauthorized,
  forbidden,
  rateLimited,
  notFound,
  server,
  invalidResponse,
  unknown,
}

class RatesException implements Exception {
  const RatesException(this.reason, this.message);

  final RatesFailureReason reason;
  final String message;

  @override
  String toString() => 'RatesException(${reason.name}): $message';
}

abstract final class RatesMessages {
  static const String network =
      'Sin conexión. No se pudo consultar el tipo de cambio.';
  static const String timeout =
      'El servicio de tipo de cambio tardó demasiado.';
  /// Reto 3: 401 o `invalid-key`, la credencial no se reconoce.
  static const String unauthorized =
      'Clave rechazada (401): la clave del tipo de cambio no es válida. '
      'Revisa EXCHANGE_RATE_API_KEY.';

  /// Reto 3: 403, la credencial se reconoce pero no tiene permiso.
  static const String forbidden =
      'Acceso denegado (403): la clave es válida pero no tiene permiso '
      '(cuenta inactiva o plan sin acceso).';

  /// Reto 3: se pidió el servicio autenticado sin clave.
  static const String missingKey =
      'Falta la clave del tipo de cambio. Ejecuta con '
      '--dart-define=EXCHANGE_RATE_API_KEY=<tu clave>.';
  static const String rateLimited =
      'Se alcanzó el límite de consultas. Inténtalo en unos minutos.';
  static const String notFound = 'No se encontró la moneda solicitada.';
  static const String server =
      'El servicio de tipo de cambio no está disponible.';
  static const String invalidResponse =
      'La respuesta del tipo de cambio no tiene el formato esperado.';
  static const String unknown = 'Ocurrió un error inesperado.';
}
