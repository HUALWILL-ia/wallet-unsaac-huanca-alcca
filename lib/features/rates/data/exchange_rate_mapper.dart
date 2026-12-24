import 'package:wallet_unsaac/features/rates/domain/entities/exchange_rate.dart';
import 'package:wallet_unsaac/features/rates/domain/failures/rates_failure.dart';

/// Sesión 7 · Reto 1: JSON de ExchangeRate-API → [ExchangeRate].
///
/// El acceso abierto responde `rates`; la API con clave (Reto 3) responde
/// `conversion_rates`. Si `result` es `error`, se traduce `error-type`.
abstract final class ExchangeRateMapper {
  static ExchangeRate fromJson(
    Map<String, dynamic> json, {
    String target = 'PEN',
  }) {
    if (json['result'] == 'error') throw errorFor(json['error-type']);

    final base = json['base_code'];
    final rates = json['rates'] ?? json['conversion_rates'];
    final updatedUnix = json['time_last_update_unix'];
    if (json['result'] != 'success' ||
        base is! String ||
        rates is! Map<String, dynamic> ||
        updatedUnix is! num) {
      throw const RatesException(
        RatesFailureReason.invalidResponse,
        RatesMessages.invalidResponse,
      );
    }
    final rate = rates[target];
    if (rate is! num || rate <= 0) {
      throw const RatesException(
        RatesFailureReason.invalidResponse,
        RatesMessages.invalidResponse,
      );
    }
    return ExchangeRate(
      base: base,
      target: target,
      rate: rate.toDouble(),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        updatedUnix.toInt() * 1000,
      ),
    );
  }

  /// `error-type` documentados por ExchangeRate-API.
  static RatesException errorFor(Object? type) => switch (type) {
    'invalid-key' => const RatesException(
      RatesFailureReason.unauthorized,
      RatesMessages.unauthorized,
    ),
    'inactive-account' => const RatesException(
      RatesFailureReason.forbidden,
      RatesMessages.forbidden,
    ),
    'quota-reached' => const RatesException(
      RatesFailureReason.rateLimited,
      RatesMessages.rateLimited,
    ),
    'unsupported-code' => const RatesException(
      RatesFailureReason.notFound,
      RatesMessages.notFound,
    ),
    _ => const RatesException(
      RatesFailureReason.invalidResponse,
      RatesMessages.invalidResponse,
    ),
  };
}
