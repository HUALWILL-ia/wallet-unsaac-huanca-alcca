import 'package:equatable/equatable.dart';

/// Tipo de movimiento financiero.
enum MovementType { income, expense }

/// Movimiento individual de la billetera.
///
/// `amount` siempre es positivo; el signo se deriva del [type]. Esta decisión
/// evita inconsistencias al sumar y simplifica el cálculo del saldo.
///
/// Sesión 2: implementa `Equatable` porque viaja dentro del estado del
/// `MovementsBloc`. Dos movimientos con los mismos valores deben ser iguales
/// para que el bloc pueda comparar estados y no emita de más.
class Movement extends Equatable {
  const Movement({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.type,
    required this.date,
  });

  final String id;
  final String title;
  final String category;
  final double amount;
  final MovementType type;
  final DateTime date;

  bool get isIncome => type == MovementType.income;

  double get signedAmount => isIncome ? amount : -amount;

  /// Reto 1: copia con cambios. No acepta `id` a propósito: si el
  /// identificador cambiara, el movimiento se convertiría en otro y la
  /// edición o la eliminación posterior fallarían.
  Movement copyWith({
    String? title,
    String? category,
    double? amount,
    MovementType? type,
    DateTime? date,
  }) {
    return Movement(
      id: id,
      title: title ?? this.title,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      date: date ?? this.date,
    );
  }

  /// Todos los campos definen la identidad, incluida la fecha.
  @override
  List<Object?> get props => [id, title, category, amount, type, date];
}
