import 'package:wallet_unsaac/features/rates/domain/entities/exchange_rate.dart';
import 'package:wallet_unsaac/features/rates/domain/failures/rates_failure.dart';
import 'package:wallet_unsaac/features/rates/domain/repositories/rates_repository.dart';

/// Reto 1: doble del tipo de cambio. Devuelve [results] en orden.
class FakeRatesRepository implements RatesRepository {
  FakeRatesRepository(this.results);

  final List<Object> results;
  int calls = 0;

  @override
  Future<ExchangeRate> fetchUsdToPen() async {
    final result = results[calls < results.length ? calls : results.length - 1];
    calls++;
    if (result is RatesException) throw result;
    return result as ExchangeRate;
  }
}

final usdToPen = ExchangeRate(
  base: 'USD',
  target: 'PEN',
  rate: 3.752,
  updatedAt: DateTime(2026, 11, 30, 19),
);
