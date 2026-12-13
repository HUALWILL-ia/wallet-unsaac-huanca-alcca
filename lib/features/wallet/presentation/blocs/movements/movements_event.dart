import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movement_filter.dart';

/// Intenciones que la interfaz puede enviar al [MovementsBloc].
///
/// Los eventos se modelan con una clase sellada: el compilador conoce todos
/// los subtipos y el bloc puede registrar un manejador por cada uno. El nombre
/// se escribe en pasado porque describe algo que ya ocurrió.
sealed class MovementsEvent extends Equatable {
  const MovementsEvent();

  @override
  List<Object?> get props => const [];
}

/// Pide la carga inicial del resumen (también se usa para reintentar).
final class MovementsStarted extends MovementsEvent {
  const MovementsStarted();
}

/// Pide registrar un movimiento nuevo.
final class MovementAdded extends MovementsEvent {
  const MovementAdded(this.movement);

  final Movement movement;

  @override
  List<Object?> get props => [movement];
}

/// Pide eliminar el movimiento con [movementId].
final class MovementRemoved extends MovementsEvent {
  const MovementRemoved(this.movementId);

  final String movementId;

  @override
  List<Object?> get props => [movementId];
}

/// Reto 1: pide reemplazar un movimiento existente por su versión editada.
/// La carga útil es el movimiento completo (un solo evento, no uno por
/// campo del formulario).
final class MovementUpdated extends MovementsEvent {
  const MovementUpdated(this.movement);

  final Movement movement;

  @override
  List<Object?> get props => [movement];
}

/// Pide vaciar el historial de movimientos.
final class MovementsCleared extends MovementsEvent {
  const MovementsCleared();
}

/// Reto 4: el usuario eligió otro filtro por tipo.
final class MovementsFilterChanged extends MovementsEvent {
  const MovementsFilterChanged(this.filter);

  final MovementFilter filter;

  @override
  List<Object?> get props => [filter];
}

/// Sesión 6 · Reto 2: el usuario escribió en el buscador.
final class MovementsSearchChanged extends MovementsEvent {
  const MovementsSearchChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

/// Sesión 6 · Reto 3: pide sacar un movimiento de la papelera.
final class MovementRestored extends MovementsEvent {
  const MovementRestored(this.movementId);

  final String movementId;

  @override
  List<Object?> get props => [movementId];
}
