import 'package:equatable/equatable.dart';

/// Sesión 7 · Reto 1: eventos de la tarjeta de tipo de cambio.
sealed class RatesEvent extends Equatable {
  const RatesEvent();

  @override
  List<Object?> get props => const [];
}

final class RatesRequested extends RatesEvent {
  const RatesRequested();
}

final class RatesRetryRequested extends RatesEvent {
  const RatesRetryRequested();
}
