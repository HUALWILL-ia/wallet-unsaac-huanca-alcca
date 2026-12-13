import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

/// Contrato de la capa de datos.
///
/// La presentación y el dominio dependen de esta abstracción, nunca de una
/// implementación concreta. En la Sesión 2 la implementación sigue siendo en
/// memoria; en la Sesión 5 se agrega `FirestoreWalletRepository` sin tocar la
/// interfaz: la presentación sigue dependiendo solo de este contrato.
///
/// Cada operación devuelve el resumen actualizado: el bloc no tiene que volver
/// a leer ni calcular nada, y se puede probar el repositorio por separado.
abstract interface class WalletRepository {
  /// Lee el resumen completo de la billetera.
  Future<WalletSummary> loadSummary();

  /// Sesión 5: resumen en vivo. Emite el estado actual y luego cada cambio
  /// (en Firestore, cada `snapshot` del servidor o de la caché local).
  Stream<WalletSummary> watchSummary();

  /// Sesión 5 · Reto 1: resumen en vivo de un solo mes calendario, del más
  /// reciente al más antiguo. No trae movimientos de otros meses.
  Stream<WalletSummary> watchMonth(DateTime month);

  /// Sesión 5 · Reto 2: borrado lógico. Marca `deletedAt` y el movimiento
  /// deja de aparecer en los resúmenes, pero el documento se conserva.
  Future<WalletSummary> softDelete(String movementId);

  /// Reto 2: la papelera, es decir, los movimientos con `deletedAt`.
  Future<List<Movement>> loadTrash();

  /// Sesión 6 · Reto 3: saca un movimiento de la papelera (quita `deletedAt`).
  /// Conserva el `id` y los datos; vuelve a aparecer en los resúmenes.
  Future<WalletSummary> restore(String movementId);

  /// Registra un movimiento y devuelve el resumen resultante.
  Future<WalletSummary> addMovement(Movement movement);

  /// Elimina el movimiento indicado y devuelve el resumen resultante.
  ///
  /// Si el identificador no existe, la operación no falla: es idempotente.
  Future<WalletSummary> removeMovement(String movementId);

  /// Reto 1: reemplaza el movimiento con el mismo `id`, en la misma
  /// posición, y devuelve el resumen resultante. Si el `id` no existe, no
  /// cambia nada (idempotente, igual que la baja).
  Future<WalletSummary> updateMovement(Movement movement);

  /// Vacía el historial y devuelve el resumen resultante.
  Future<WalletSummary> clearMovements();
}
