import 'dart:async';

import 'package:wallet_unsaac/features/wallet/domain/entities/month_range.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

/// Implementación de demostración con datos en memoria.
///
/// Simula latencia de red para que la interfaz muestre un estado de carga real.
/// No guarda cambios en disco: los datos se reinician al cerrar la aplicación.
/// Esta clase es la única que conoce el almacenamiento; el bloc solo ve el
/// contrato [WalletRepository].
class InMemoryWalletRepository implements WalletRepository {
  InMemoryWalletRepository({
    this.latency = const Duration(milliseconds: 350),
    List<Movement>? movements,
  }) : _movements = List<Movement>.of(movements ?? _demoMovements);

  final Duration latency;

  /// Lista propia y mutable. Se copia la semilla para no modificar la lista
  /// de demostración ni la que recibe una prueba.
  final List<Movement> _movements;

  /// Sesión 5: canal de cambios. `broadcast` permite varios oyentes (el
  /// bloc, una tarjeta de la interfaz y las pruebas) a la vez.
  final StreamController<WalletSummary> _changes =
      StreamController<WalletSummary>.broadcast();

  @override
  Future<WalletSummary> loadSummary() async {
    await _simulateNetwork();
    return _snapshot();
  }

  /// Sesión 5: emite el estado actual y luego cada cambio.
  @override
  Stream<WalletSummary> watchSummary() async* {
    // Sesión 6: la primera lectura tiene la misma latencia que loadSummary,
    // así la pantalla muestra «Cargando…» antes del primer resumen.
    await _simulateNetwork();
    yield _snapshot();
    yield* _changes.stream;
  }

  /// Reto 1: el mismo flujo, filtrado al mes y ordenado por fecha
  /// descendente, igual que la consulta de Firestore.
  @override
  Stream<WalletSummary> watchMonth(DateTime month) {
    final range = MonthRange.of(month);
    return watchSummary().map((summary) {
      final movements =
          summary.movements
              .where((movement) => range.contains(movement.date))
              .toList()
            ..sort((a, b) => b.date.compareTo(a.date));
      return WalletSummary(movements: List.unmodifiable(movements));
    });
  }

  @override
  Future<WalletSummary> addMovement(Movement movement) async {
    await _simulateNetwork();
    _movements.add(movement);
    return _publish();
  }

  @override
  Future<WalletSummary> removeMovement(String movementId) async {
    await _simulateNetwork();
    _movements.removeWhere((movement) => movement.id == movementId);
    return _publish();
  }

  /// Reto 2: el movimiento se marca, no se quita de la lista interna.
  @override
  Future<WalletSummary> softDelete(String movementId) async {
    await _simulateNetwork();
    final index = _movements.indexWhere((item) => item.id == movementId);
    if (index != -1 && !_movements[index].isDeleted) {
      _movements[index] = _movements[index].markDeleted(DateTime.now());
    }
    return _publish();
  }

  /// Sesión 6 · Reto 3: vuelve a su posición original, con el mismo id.
  @override
  Future<WalletSummary> restore(String movementId) async {
    await _simulateNetwork();
    final index = _movements.indexWhere((item) => item.id == movementId);
    if (index != -1 && _movements[index].isDeleted) {
      _movements[index] = _movements[index].restored();
    }
    return _publish();
  }

  @override
  Future<List<Movement>> loadTrash() async {
    await _simulateNetwork();
    return List<Movement>.unmodifiable(
      _movements.where((movement) => movement.isDeleted),
    );
  }

  @override
  Future<WalletSummary> updateMovement(Movement movement) async {
    await _simulateNetwork();
    final index = _movements.indexWhere((item) => item.id == movement.id);
    if (index != -1) {
      _movements[index] = movement; // misma posición, sin duplicar
    }
    return _publish();
  }

  @override
  Future<WalletSummary> clearMovements() async {
    await _simulateNetwork();
    _movements.clear();
    return _publish();
  }

  Future<void> _simulateNetwork() async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
  }

  /// Sesión 5: avisa del cambio a los oyentes y devuelve el resumen nuevo.
  WalletSummary _publish() {
    final summary = _snapshot();
    if (!_changes.isClosed) _changes.add(summary);
    return summary;
  }

  /// Cierra el canal de cambios cuando la instancia deja de usarse.
  Future<void> dispose() => _changes.close();

  /// Entrega una vista inmutable: el bloc y la interfaz no pueden alterar la
  /// lista interna del repositorio.
  /// Reto 2: solo los movimientos activos (sin `deletedAt`).
  WalletSummary _snapshot() => WalletSummary(
    movements: List<Movement>.unmodifiable(
      _movements.where((movement) => !movement.isDeleted),
    ),
  );

  static final List<Movement> _demoMovements = <Movement>[
    Movement(
      id: 'tx-001',
      title: 'Sueldo de prácticas',
      category: 'Trabajo',
      amount: 1200,
      type: MovementType.income,
      date: DateTime(2026, 11, 2),
    ),
    Movement(
      id: 'tx-002',
      title: 'Beca de comedor',
      category: 'Beca',
      amount: 450,
      type: MovementType.income,
      date: DateTime(2026, 11, 3),
    ),
    Movement(
      id: 'tx-003',
      title: 'Venta de apuntes',
      category: 'Ingreso extra',
      amount: 120,
      type: MovementType.income,
      date: DateTime(2026, 11, 5),
    ),
    Movement(
      id: 'tx-004',
      title: 'Pensión universitaria',
      category: 'Educación',
      amount: 350,
      type: MovementType.expense,
      date: DateTime(2026, 11, 4),
    ),
    Movement(
      id: 'tx-005',
      title: 'Pasajes al campus',
      category: 'Transporte',
      amount: 48,
      type: MovementType.expense,
      date: DateTime(2026, 11, 6),
    ),
    Movement(
      id: 'tx-006',
      title: 'Almuerzo en el comedor',
      category: 'Alimentación',
      amount: 7.50,
      type: MovementType.expense,
      date: DateTime(2026, 11, 6),
    ),
    Movement(
      id: 'tx-007',
      title: 'Plan de internet',
      category: 'Servicios',
      amount: 89.90,
      type: MovementType.expense,
      date: DateTime(2026, 11, 7),
    ),
  ];
}
