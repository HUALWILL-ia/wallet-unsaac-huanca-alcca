import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movement_filter.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

/// Bloc que gobierna el resumen de movimientos de Wallet UNSAAC.
///
/// Recibe intenciones ([MovementsEvent]), consulta el repositorio y emite
/// estados ([MovementsState]). No conoce widgets, `BuildContext` ni Firebase:
/// esa separación permite probarlo con `blocTest` en milisegundos.
class MovementsBloc extends Bloc<MovementsEvent, MovementsState> {
  MovementsBloc({required this._repository})
    : super(const MovementsInitial()) {
    // Sesión 6: `restartable` cancela la suscripción anterior si llega otro
    // MovementsStarted (reintento o cambio de usuario): nunca hay dos
    // streams vivos a la vez.
    on<MovementsStarted>(_onStarted, transformer: restartable());
    on<MovementAdded>(_onAdded);
    on<MovementRemoved>(_onRemoved);
    on<MovementUpdated>(_onUpdated);
    on<MovementsCleared>(_onCleared);
    on<MovementsFilterChanged>(_onFilterChanged);
    on<MovementsSearchChanged>(_onSearchChanged);
    on<MovementRestored>(_onRestored);
  }

  final WalletRepository _repository;

  /// Mensajes estables que la interfaz puede mostrar tal cual. Al vivir en el
  /// bloc, las pruebas verifican el texto sin duplicarlo.
  static const String loadFailureMessage =
      'No se pudieron cargar los movimientos.';
  static const String addFailureMessage = 'No se pudo registrar el movimiento.';
  static const String removeFailureMessage =
      'No se pudo eliminar el movimiento.';
  static const String clearFailureMessage = 'No se pudo vaciar el historial.';
  static const String updateFailureMessage =
      'No se pudo actualizar el movimiento.';
  static const String restoreFailureMessage =
      'No se pudo restaurar el movimiento.';

  /// Sesión 6: lectura reactiva. Emite `MovementsLoading` y se suscribe a
  /// `watchSummary()` con `emit.forEach`: cada emisión del repositorio (en
  /// Firestore, cada `snapshot`, también los cambios hechos desde otro
  /// dispositivo) se convierte en `MovementsReady`. El stream es la fuente de
  /// verdad; `emit.forEach` cancela la suscripción cuando el bloc se cierra.
  Future<void> _onStarted(
    MovementsStarted event,
    Emitter<MovementsState> emit,
  ) async {
    if (emit.isDone) return;
    // Solo la carga inicial muestra el indicador de pantalla completa.
    emit(const MovementsLoading());
    await emit.forEach<WalletSummary>(
      _repository.watchSummary(),
      // El filtro elegido se conserva cuando llega un resumen nuevo.
      onData: (summary) => MovementsReady(
        summary,
        filter: _currentFilter,
        query: _currentQuery,
      ),
      // Sin resumen previo: vista de error; con lista visible: se conserva.
      onError: (error, stackTrace) =>
          MovementsFailure(loadFailureMessage, summary: _visibleSummary),
    );
  }

  /// Reto 2: si la lista ya está visible, primero se emite una copia con
  /// `isSaving: true` y luego el resumen nuevo (`isSaving` vuelve a `false`
  /// porque `MovementsReady(summary)` lo trae por defecto).
  ///
  /// Si el alta falla se emite `MovementsFailure`: el usuario debe enterarse
  /// de que su movimiento NO se guardó, y una copia de Ready sin cambios lo
  /// ocultaría. (El Reto 3 conserva la lista visible junto con el error.)
  Future<void> _onAdded(
    MovementAdded event,
    Emitter<MovementsState> emit,
  ) async {
    // Reto 3: tras un fallo con lista visible, un nuevo intento también
    // muestra «Guardando…» y un fallo repetido vuelve a notificarse.
    final visible = _visibleSummary;
    if (visible != null) {
      emit(
        MovementsReady(
          visible,
          isSaving: true,
          filter: _currentFilter,
          query: _currentQuery,
        ),
      );
    }
    await _execute(
      emit,
      addFailureMessage,
      () => _repository.addMovement(event.movement),
    );
  }

  Future<void> _onRemoved(
    MovementRemoved event,
    Emitter<MovementsState> emit,
  ) {
    return _execute(
      emit,
      removeFailureMessage,
      // Sesión 5 · Reto 2: borrado lógico; el documento queda en la papelera.
      () => _repository.softDelete(event.movementId),
    );
  }

  /// Sesión 6 · Reto 1: actualización **optimista**.
  ///
  /// 1. Si hay una lista visible, se emite de inmediato con el movimiento ya
  ///    reemplazado e `isSyncing: true` («Sincronizando…»).
  /// 2. Se envía el cambio al repositorio.
  /// 3. Si confirma, se emite el resumen del repositorio (`isSyncing` vuelve a
  ///    `false`). Si falla, **rollback**: se emite `MovementsFailure` con el
  ///    resumen ANTERIOR, así la interfaz nunca queda con un dato falso.
  ///
  /// Sin lista visible (o si el id no está en ella) no hay nada que adelantar
  /// y se usa el flujo pesimista de siempre. El saldo optimista también lo
  /// calcula `WalletSummary`, no la pantalla.
  Future<void> _onUpdated(
    MovementUpdated event,
    Emitter<MovementsState> emit,
  ) async {
    final previous = _visibleSummary;
    final optimistic = previous == null
        ? null
        : _replaced(previous, event.movement);
    if (previous == null || optimistic == null) {
      return _execute(
        emit,
        updateFailureMessage,
        () => _repository.updateMovement(event.movement),
      );
    }
    if (emit.isDone) return;
    emit(
      MovementsReady(
        optimistic,
        isSyncing: true,
        filter: _currentFilter,
        query: _currentQuery,
      ),
    );
    try {
      final summary = await _repository.updateMovement(event.movement);
      if (emit.isDone) return;
      emit(
        MovementsReady(summary, filter: _currentFilter, query: _currentQuery),
      );
    } on Exception {
      if (emit.isDone) return;
      // Rollback: vuelve el resumen anterior junto con el aviso del error.
      emit(MovementsFailure(updateFailureMessage, summary: previous));
    }
  }

  /// Reto 1: copia del resumen con [movement] en la posición de su `id`, o
  /// `null` si el id no está en la lista.
  static WalletSummary? _replaced(WalletSummary summary, Movement movement) {
    final index = summary.movements.indexWhere(
      (item) => item.id == movement.id,
    );
    if (index == -1) return null;
    final movements = [...summary.movements]..[index] = movement;
    return WalletSummary(movements: List<Movement>.unmodifiable(movements));
  }

  /// Sesión 6 · Reto 3: restaurar desde la papelera. Mismo patrón que las
  /// demás escrituras; el stream trae de vuelta el movimiento.
  Future<void> _onRestored(
    MovementRestored event,
    Emitter<MovementsState> emit,
  ) {
    return _execute(
      emit,
      restoreFailureMessage,
      () => _repository.restore(event.movementId),
    );
  }

  Future<void> _onCleared(
    MovementsCleared event,
    Emitter<MovementsState> emit,
  ) {
    return _execute(emit, clearFailureMessage, _repository.clearMovements);
  }

  /// Reto 4: cambiar el filtro solo tiene sentido con la lista visible. No
  /// consulta el repositorio ni toca el resumen: es una copia del estado.
  void _onFilterChanged(
    MovementsFilterChanged event,
    Emitter<MovementsState> emit,
  ) {
    final current = state;
    if (current is MovementsReady) {
      emit(current.copyWith(filter: event.filter));
    }
  }

  /// Sesión 6 · Reto 2: la búsqueda, como el filtro, es una copia del
  /// estado; no consulta el repositorio (se filtra en el cliente).
  void _onSearchChanged(
    MovementsSearchChanged event,
    Emitter<MovementsState> emit,
  ) {
    final current = state;
    if (current is MovementsReady) {
      emit(current.copyWith(query: event.query));
    }
  }

  /// Patrón común de las escrituras: ejecutar, emitir el resumen o emitir un
  /// estado de error.
  ///
  /// Sesión 6: el resumen que devuelve el repositorio es el mismo que luego
  /// emite el stream; como los estados se comparan por valor, BLoC no repite
  /// la emisión. Así el bloc funciona igual con o sin suscripción activa. La interfaz nunca ve la excepción original,
  /// solo un mensaje que puede mostrar.
  ///
  /// `emit.isDone` se comprueba después de cada `await` porque el bloc pudo
  /// cerrarse mientras la operación estaba en curso; emitir en ese momento
  /// lanzaría un `StateError`.
  Future<void> _execute(
    Emitter<MovementsState> emit,
    String failureMessage,
    Future<WalletSummary> Function() operation,
  ) async {
    if (emit.isDone) return;
    try {
      final summary = await operation();
      if (emit.isDone) return;
      // Reto 4: el filtro elegido se conserva al agregar, editar o eliminar.
      emit(
        MovementsReady(summary, filter: _currentFilter, query: _currentQuery),
      );
    } on Exception {
      if (emit.isDone) return;
      emit(MovementsFailure(failureMessage, summary: _visibleSummary));
    }
  }

  /// Reto 4: filtro activo. Tras un error o una recarga vuelve a «Todos»,
  /// para que el usuario recupere el contexto completo de su historial.
  MovementFilter get _currentFilter => switch (state) {
    MovementsReady(:final filter) => filter,
    _ => MovementFilter.all,
  };

  /// Reto 2 (S6): búsqueda activa; se conserva igual que el filtro.
  String get _currentQuery => switch (state) {
    MovementsReady(:final query) => query,
    _ => '',
  };

  /// Reto 3: resumen que el usuario está viendo, si hay alguno. En la carga
  /// inicial el estado es `MovementsLoading` y devuelve `null`.
  WalletSummary? get _visibleSummary => switch (state) {
    MovementsReady(:final summary) => summary,
    MovementsFailure(:final summary) => summary,
    _ => null,
  };
}
