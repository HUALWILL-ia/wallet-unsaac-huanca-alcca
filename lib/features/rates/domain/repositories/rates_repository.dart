import 'package:wallet_unsaac/features/rates/domain/entities/exchange_rate.dart';

/// Sesión 7 · Reto 1: contrato del tipo de cambio. Es una fuente
/// independiente: no comparte contrato con el clima ni con la billetera.
abstract interface class RatesRepository {
  /// Cuántos soles vale 1 dólar. Lanza `RatesException` si falla.
  Future<ExchangeRate> fetchUsdToPen();
}
