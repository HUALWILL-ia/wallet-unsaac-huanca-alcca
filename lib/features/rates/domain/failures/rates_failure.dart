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
  static const String unauthorized =
      'La clave del servicio de tipo de cambio no es válida.';
  static const String forbidden =
      'La clave no tiene permiso para este recurso.';
  static const String rateLimited =
      'Se alcanzó el límite de consultas. Inténtalo en unos minutos.';
  static const String notFound = 'No se encontró la moneda solicitada.';
  static const String server =
      'El servicio de tipo de cambio no está disponible.';
  static const String invalidResponse =
      'La respuesta del tipo de cambio no tiene el formato esperado.';
  static const String unknown = 'Ocurrió un error inesperado.';
}
