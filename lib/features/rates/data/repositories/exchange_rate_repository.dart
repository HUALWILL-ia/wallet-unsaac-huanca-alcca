import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:wallet_unsaac/core/config/api_config.dart';
import 'package:wallet_unsaac/features/rates/data/exchange_rate_mapper.dart';
import 'package:wallet_unsaac/features/rates/domain/entities/exchange_rate.dart';
import 'package:wallet_unsaac/features/rates/domain/failures/rates_failure.dart';
import 'package:wallet_unsaac/features/rates/domain/repositories/rates_repository.dart';

/// Sesión 7 · Reto 1: cliente REST de ExchangeRate-API (acceso abierto, sin
/// clave): `GET https://open.er-api.com/v6/latest/USD`.
///
/// Mismo patrón que el clima: `Uri.replace`, `Accept`, timeout, código HTTP
/// antes de decodificar y un reintento solo para fallos transitorios.
class ExchangeRateRepository implements RatesRepository {
  ExchangeRateRepository({
    http.Client? client,
    Uri? endpoint,
    this.timeout = const Duration(seconds: 8),
    this.maxRetries = 1,
    this.retryDelay = const Duration(milliseconds: 400),
  }) : _client = client ?? http.Client(),
       _endpoint = endpoint ?? openAccessEndpoint();

  final http.Client _client;
  final Uri _endpoint;
  final Duration timeout;
  final int maxRetries;
  final Duration retryDelay;

  static Uri openAccessEndpoint() {
    final base = Uri.parse(ApiConfig.exchangeRateBaseUrl);
    return base.replace(path: '${base.path}/v6/latest/USD');
  }

  @override
  Future<ExchangeRate> fetchUsdToPen() async {
    for (var attempt = 0; ; attempt++) {
      try {
        return await _fetchOnce();
      } on RatesException catch (error) {
        final retriable =
            error.reason == RatesFailureReason.network ||
            error.reason == RatesFailureReason.timeout ||
            error.reason == RatesFailureReason.server;
        // 429 no se reintenta: repetir solo alarga el bloqueo.
        if (!retriable || attempt >= maxRetries) rethrow;
        if (retryDelay > Duration.zero) {
          await Future<void>.delayed(retryDelay);
        }
      }
    }
  }

  /// Cabeceras de cada petición. El Reto 3 agrega la credencial.
  Map<String, String> get headers => const {'Accept': 'application/json'};

  Future<ExchangeRate> _fetchOnce() async {
    try {
      final response = await _client
          .get(_endpoint, headers: headers)
          .timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw statusError(response.statusCode, response.body);
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const RatesException(
          RatesFailureReason.invalidResponse,
          RatesMessages.invalidResponse,
        );
      }
      return ExchangeRateMapper.fromJson(decoded);
    } on RatesException {
      rethrow;
    } on TimeoutException {
      throw const RatesException(
        RatesFailureReason.timeout,
        RatesMessages.timeout,
      );
    } on SocketException {
      throw const RatesException(
        RatesFailureReason.network,
        RatesMessages.network,
      );
    } on http.ClientException {
      throw const RatesException(
        RatesFailureReason.network,
        RatesMessages.network,
      );
    } on FormatException {
      throw const RatesException(
        RatesFailureReason.invalidResponse,
        RatesMessages.invalidResponse,
      );
    }
  }

  static RatesException statusError(int status, String body) {
    if (status == 401) {
      return const RatesException(
        RatesFailureReason.unauthorized,
        RatesMessages.unauthorized,
      );
    }
    if (status == 403) {
      return const RatesException(
        RatesFailureReason.forbidden,
        RatesMessages.forbidden,
      );
    }
    if (status == 404) {
      return const RatesException(
        RatesFailureReason.notFound,
        RatesMessages.notFound,
      );
    }
    if (status == 429) {
      return const RatesException(
        RatesFailureReason.rateLimited,
        RatesMessages.rateLimited,
      );
    }
    if (status >= 500) {
      return const RatesException(
        RatesFailureReason.server,
        RatesMessages.server,
      );
    }
    return RatesException(
      RatesFailureReason.unknown,
      '${RatesMessages.unknown} (HTTP $status)',
    );
  }
}
