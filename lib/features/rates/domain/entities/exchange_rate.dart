import 'package:equatable/equatable.dart';

/// Sesión 7 · Reto 1: tipo de cambio entre dos monedas, ya normalizado.
class ExchangeRate extends Equatable {
  const ExchangeRate({
    required this.base,
    required this.target,
    required this.rate,
    required this.updatedAt,
  });

  /// Moneda de origen, por ejemplo `USD`.
  final String base;

  /// Moneda de destino, por ejemplo `PEN`.
  final String target;

  /// Cuántas unidades de [target] vale 1 unidad de [base].
  final double rate;

  /// Última actualización informada por el proveedor.
  final DateTime updatedAt;

  @override
  List<Object?> get props => [base, target, rate, updatedAt];
}
