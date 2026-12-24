/// Sesión 7: motivos por los que una consulta REST puede fallar.
enum WeatherFailureReason {
  network,
  timeout,
  unauthorized,
  notFound,
  server,
  invalidResponse,
  unknown,
}

class WeatherException implements Exception {
  const WeatherException(this.reason, this.message);

  final WeatherFailureReason reason;
  final String message;

  @override
  String toString() => 'WeatherException(${reason.name}): $message';
}

/// Mensajes estables para la interfaz. La pantalla nunca muestra el texto
/// técnico de la excepción.
abstract final class WeatherMessages {
  static const String network =
      'Sin conexión. Revisa tu red e inténtalo de nuevo.';
  static const String timeout =
      'El servicio tardó demasiado. Inténtalo de nuevo.';
  static const String unauthorized =
      'El servicio rechazó la credencial de acceso.';
  static const String notFound = 'No se encontró el recurso solicitado.';
  static const String server =
      'El servicio externo no está disponible en este momento.';
  static const String invalidResponse =
      'La respuesta del servicio no tiene el formato esperado.';
  static const String unknown = 'Ocurrió un error inesperado.';

  static String forReason(WeatherFailureReason reason) => switch (reason) {
    WeatherFailureReason.network => network,
    WeatherFailureReason.timeout => timeout,
    WeatherFailureReason.unauthorized => unauthorized,
    WeatherFailureReason.notFound => notFound,
    WeatherFailureReason.server => server,
    WeatherFailureReason.invalidResponse => invalidResponse,
    WeatherFailureReason.unknown => unknown,
  };
}
