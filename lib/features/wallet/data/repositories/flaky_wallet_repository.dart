import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

/// Repositorio de demostración que falla a propósito y luego delega en
/// [delegate].
///
/// - [loadFailures]: cuántas lecturas iniciales fallan antes de responder.
/// - [writeFailures]: cuántas escrituras (alta, baja, edición, limpieza)
///   fallan.
///
/// Solo se usa para evidenciar en el emulador los estados de error:
/// `flutter run --dart-define=SIMULAR_ERROR=carga` o `=alta`.
class FlakyWalletRepository implements WalletRepository {
  FlakyWalletRepository(
    this.delegate, {
    this.loadFailures = 1,
    this.writeFailures = 0,
  });

  final WalletRepository delegate;
  final int loadFailures;
  final int writeFailures;
  int _loads = 0;
  int _writes = 0;

  @override
  Future<WalletSummary> loadSummary() async {
    _loads++;
    final summary = await delegate.loadSummary();
    if (_loads <= loadFailures) {
      throw Exception('sin conexión (simulado)');
    }
    return summary;
  }

  /// Sesión 6: el bloc lee con `watchSummary`, así que las primeras
  /// [loadFailures] suscripciones fallan (después de la misma espera) y las
  /// siguientes delegan.
  @override
  Stream<WalletSummary> watchSummary() async* {
    _loads++;
    if (_loads <= loadFailures) {
      await delegate.loadSummary();
      throw Exception('sin conexión (simulado)');
    }
    yield* delegate.watchSummary();
  }

  @override
  Stream<WalletSummary> watchMonth(DateTime month) =>
      delegate.watchMonth(month);

  @override
  Future<WalletSummary> addMovement(Movement movement) =>
      _write(() => delegate.addMovement(movement));

  @override
  Future<WalletSummary> removeMovement(String movementId) =>
      _write(() => delegate.removeMovement(movementId));

  @override
  Future<WalletSummary> softDelete(String movementId) =>
      _write(() => delegate.softDelete(movementId));

  @override
  Future<List<Movement>> loadTrash() => delegate.loadTrash();

  @override
  Future<WalletSummary> restore(String movementId) =>
      _write(() => delegate.restore(movementId));

  @override
  Future<WalletSummary> updateMovement(Movement movement) =>
      _write(() => delegate.updateMovement(movement));

  @override
  Future<WalletSummary> clearMovements() =>
      _write(delegate.clearMovements);

  Future<WalletSummary> _write(
    Future<WalletSummary> Function() operation,
  ) async {
    _writes++;
    if (_writes <= writeFailures) {
      await delegate.loadSummary(); // misma latencia que una operación real
      throw Exception('sin conexión (simulado)');
    }
    return operation();
  }
}
