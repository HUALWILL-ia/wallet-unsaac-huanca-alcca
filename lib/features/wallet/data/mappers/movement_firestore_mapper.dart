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
