import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

/// Traduce entre la entidad de dominio y el documento de Firestore.
///
/// Es la única pieza que conoce el formato del documento: el dominio
/// (`Movement`) no importa `cloud_firestore`.
abstract final class MovementFirestoreMapper {
  /// Escribe los cinco campos con su tipo. El `id` no se guarda: es el
  /// identificador del documento.
  static Map<String, Object?> toMap(Movement movement) {
    return {
      'title': movement.title,
      'category': movement.category,
      'amount': movement.amount,
      'type': movement.type.name,
      'date': Timestamp.fromDate(movement.date),
      // Reto 2: solo se escribe si el movimiento está en la papelera.
      if (movement.deletedAt != null)
        'deletedAt': Timestamp.fromDate(movement.deletedAt!),
    };
  }

  /// Reconstruye el movimiento. Tolera campos faltantes con valores seguros
  /// para que un documento incompleto no rompa toda la lista.
  /// Reto 3: alta. Agrega la auditoría: las dos fechas las pone el servidor
  /// y el autor es el `uid` de la sesión (las reglas lo verifican).
  static Map<String, Object?> toCreateMap(
    Movement movement, {
    required String uid,
  }) {
    return {
      ...toMap(movement),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'createdBy': uid,
    };
  }

  /// Reto 3: edición. No incluye `createdAt` ni `createdBy`: con `update`
  /// Firestore conserva los valores guardados, y las reglas rechazan
  /// cualquier intento de cambiarlos.
  static Map<String, Object?> toUpdateMap(Movement movement) {
    return {
      ...toMap(movement),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static DateTime? _optionalDate(Object? value) =>
      value is Timestamp ? value.toDate() : null;

  static Movement fromMap(String id, Map<String, dynamic> data) {
    final rawDate = data['date'];
    final DateTime date;
    if (rawDate is Timestamp) {
      date = rawDate.toDate();
    } else if (rawDate is String) {
      date =
          DateTime.tryParse(rawDate) ?? DateTime.fromMillisecondsSinceEpoch(0);
    } else {
      date = DateTime.fromMillisecondsSinceEpoch(0);
    }

    final rawDeletedAt = data['deletedAt'];
    final rawTitle = (data['title'] as String?)?.trim() ?? '';
    return Movement(
      id: id,
      title: rawTitle.isNotEmpty ? rawTitle : 'Sin título',
      category: (data['category'] as String?) ?? 'Sin categoría',
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      type: data['type'] == MovementType.income.name
          ? MovementType.income
          : MovementType.expense,
      date: date,
      deletedAt: rawDeletedAt is Timestamp ? rawDeletedAt.toDate() : null,
      // Reto 3: la auditoría se conserva al leer.
      createdAt: _optionalDate(data['createdAt']),
      updatedAt: _optionalDate(data['updatedAt']),
      createdBy: data['createdBy'] as String?,
    );
  }

  static Movement fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data();
    if (data == null) {
      throw StateError('El documento ${snapshot.id} no tiene datos.');
    }
    return fromMap(snapshot.id, data);
  }
}
