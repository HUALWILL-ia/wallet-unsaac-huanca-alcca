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
    this.deletedAt,
    this.createdAt,
    this.updatedAt,
    this.createdBy,
  });

  final String id;
  final String title;
  final String category;
  final double amount;
  final MovementType type;
  final DateTime date;

  /// Sesión 5 · Reto 2: momento del borrado lógico; `null` si está activo.
  /// El documento no se elimina: queda en la papelera con el mismo `id`.
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  /// Sesión 5 · Reto 3: auditoría. La escribe el servidor
  /// (`FieldValue.serverTimestamp()` y el `uid` de la sesión), nunca la
  /// pantalla. Son `null` en el modo local y en documentos anteriores al reto.
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? createdBy;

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
      deletedAt: deletedAt,
      createdAt: createdAt,
      updatedAt: updatedAt,
      createdBy: createdBy,
    );
  }

  /// Reto 2: copia marcada como eliminada en [at], con el mismo `id`.
  Movement markDeleted(DateTime at) {
    return Movement(
      id: id,
      title: title,
      category: category,
      amount: amount,
      type: type,
      date: date,
      deletedAt: at,
      createdAt: createdAt,
      updatedAt: updatedAt,
      createdBy: createdBy,
    );
  }

  /// Sesión 6 · Reto 3: copia restaurada (sin `deletedAt`), con el mismo `id`
  /// y la misma auditoría.
  Movement restored() {
    return Movement(
      id: id,
      title: title,
      category: category,
      amount: amount,
      type: type,
      date: date,
      createdAt: createdAt,
      updatedAt: updatedAt,
      createdBy: createdBy,
    );
  }

  /// Todos los campos definen la identidad, incluida la fecha.
  ///
  /// Reto 3: la auditoría (`createdAt`, `updatedAt`, `createdBy`) queda
  /// fuera a propósito. Son metadatos del servidor: si contaran, el mismo
  /// movimiento parecería «cambiado» cuando Firestore resuelve la hora del
  /// servidor, y el bloc emitiría estados de más.
  @override
  List<Object?> get props => [
    id,
    title,
    category,
    amount,
    type,
    date,
    deletedAt,
  ];
}
