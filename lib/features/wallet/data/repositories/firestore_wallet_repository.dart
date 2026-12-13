import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:wallet_unsaac/features/wallet/data/mappers/movement_firestore_mapper.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/month_range.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

/// Repositorio de movimientos sobre Cloud Firestore.
///
/// La ruta es `users/{uid}/transactions/{txId}`. El `uid` se obtiene del
/// usuario autenticado, nunca de un parámetro que la interfaz pueda falsificar.
class FirestoreWalletRepository implements WalletRepository {
  FirestoreWalletRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    this.waitForSession = true,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  /// Si es `true`, las operaciones esperan a que exista una sesión.
  ///
  /// La app crea el repositorio antes de que Firebase Auth termine de
  /// restaurar la sesión; esperar evita leer con un `uid` nulo.
  final bool waitForSession;

  Future<String> _uid() async {
    final current = _auth.currentUser;
    if (current != null) return current.uid;
    if (!waitForSession) {
      throw StateError('No hay una sesión activa para leer Firestore.');
    }
    final user = await _auth.authStateChanges().firstWhere(
      (candidate) => candidate != null,
    );
    return user!.uid;
  }

  CollectionReference<Map<String, dynamic>> _transactions(String uid) {
    return _firestore.collection('users').doc(uid).collection('transactions');
  }

  Query<Map<String, dynamic>> _ordered(String uid) {
    return _transactions(uid).orderBy('date', descending: true);
  }

  WalletSummary _summary(QuerySnapshot<Map<String, dynamic>> snapshot) {
    // Reto 2: solo los activos. Se filtra al leer porque Firestore no
    // encuentra con `where('deletedAt', isNull: true)` los documentos que no
    // tienen el campo (todos los creados antes del reto).
    final movements = snapshot.docs
        .map(MovementFirestoreMapper.fromSnapshot)
        .where((movement) => !movement.isDeleted)
        .toList(growable: false);
    return WalletSummary(movements: movements);
  }

  @override
  Future<WalletSummary> loadSummary() async {
    final uid = await _uid();
    final snapshot = await _ordered(uid).get();
    return _summary(snapshot);
  }

  @override
  Stream<WalletSummary> watchSummary() async* {
    final uid = await _uid();
    yield* _ordered(uid).snapshots().map(_summary);
  }

  /// Reto 1: rango `[inicio del mes, inicio del mes siguiente)` sobre
  /// `date`. El filtro de rango y el `orderBy` usan el mismo campo, así que
  /// basta el índice automático de un solo campo (ver README).
  @override
  Stream<WalletSummary> watchMonth(DateTime month) async* {
    final uid = await _uid();
    final range = MonthRange.of(month);
    yield* _transactions(uid)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(range.start))
        .where('date', isLessThan: Timestamp.fromDate(range.end))
        .orderBy('date', descending: true)
        .snapshots()
        .map(_summary);
  }

  @override
  Future<WalletSummary> addMovement(Movement movement) async {
    final uid = await _uid();
    // Reto 3: createdAt, updatedAt y createdBy en el alta.
    await _transactions(uid)
        .doc(movement.id)
        .set(MovementFirestoreMapper.toCreateMap(movement, uid: uid));
    return loadSummary();
  }

  @override
  Future<WalletSummary> updateMovement(Movement movement) async {
    final uid = await _uid();
    // Reto 3: `update` y no `set`, para no tocar createdAt ni createdBy.
    await _transactions(
      uid,
    ).doc(movement.id).update(MovementFirestoreMapper.toUpdateMap(movement));
    return loadSummary();
  }

  /// Reto 2: `update` solo toca `deletedAt`; el resto del documento y su
  /// `id` se conservan, así la papelera se puede reconstruir.
  @override
  Future<WalletSummary> softDelete(String movementId) async {
    final uid = await _uid();
    await _transactions(uid).doc(movementId).update({
      'deletedAt': Timestamp.fromDate(DateTime.now()),
      'updatedAt': FieldValue.serverTimestamp(), // Reto 3
    });
    return loadSummary();
  }

  /// Sesión 6 · Reto 3: `FieldValue.delete()` quita el campo `deletedAt`; el
  /// documento conserva su id, sus datos y `createdAt`/`createdBy`. Las
  /// reglas lo aceptan porque `deletedAt` es opcional y `updatedAt` es la
  /// hora del servidor.
  @override
  Future<WalletSummary> restore(String movementId) async {
    final uid = await _uid();
    await _transactions(uid).doc(movementId).update({
      'deletedAt': FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return loadSummary();
  }

  @override
  Future<List<Movement>> loadTrash() async {
    final uid = await _uid();
    final snapshot = await _ordered(uid).get();
    return snapshot.docs
        .map(MovementFirestoreMapper.fromSnapshot)
        .where((movement) => movement.isDeleted)
        .toList(growable: false);
  }

  @override
  Future<WalletSummary> removeMovement(String movementId) async {
    final uid = await _uid();
    await _transactions(uid).doc(movementId).delete();
    return loadSummary();
  }

  @override
  Future<WalletSummary> clearMovements() async {
    final uid = await _uid();
    final snapshot = await _transactions(uid).get();
    final batch = _firestore.batch();
    for (final document in snapshot.docs) {
      batch.delete(document.reference);
    }
    await batch.commit();
    return loadSummary();
  }
}
