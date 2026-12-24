import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/rates/domain/entities/exchange_rate.dart';
import 'package:wallet_unsaac/features/rates/domain/failures/rates_failure.dart';

/// Sesión 7 · Reto 1: estados de la tarjeta de tipo de cambio.
sealed class RatesState extends Equatable {
  const RatesState();

  @override
  List<Object?> get props => const [];
}

final class RatesInitial extends RatesState {
  const RatesInitial();
}

final class RatesLoading extends RatesState {
  const RatesLoading();
}

final class RatesReady extends RatesState {
  const RatesReady(this.rate);

  final ExchangeRate rate;

  @override
  List<Object?> get props => [rate];
}

final class RatesFailure extends RatesState {
  const RatesFailure(this.message, this.reason);

  final String message;
  final RatesFailureReason reason;

  @override
  List<Object?> get props => [message, reason];
}
