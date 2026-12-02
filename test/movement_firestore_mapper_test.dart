import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/mappers/movement_firestore_mapper.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

/// Sesión 5: el mapeador se prueba sin Firebase. `Timestamp` es una clase
/// de Dart puro y no necesita inicializar Firestore.
void main() {
  final movement = Movement(
    id: 'tx-100',
    title: 'Beca de comedor',
    category: 'Beca',
    amount: 450,
    type: MovementType.income,
    date: DateTime(2026, 11, 23, 16, 30),
  );

  group('MovementFirestoreMapper', () {
    test('toMap escribe los cinco campos y la fecha como Timestamp', () {
      final map = MovementFirestoreMapper.toMap(movement);

      expect(map.keys, unorderedEquals(['title', 'category', 'amount', 'type', 'date']));
      expect(map['title'], 'Beca de comedor');
      expect(map['amount'], 450);
      expect(map['type'], 'income');
      expect(map['date'], isA<Timestamp>());
      expect((map['date']! as Timestamp).toDate(), movement.date);
    });

    test('toMap no guarda el id: es el identificador del documento', () {
      final map = MovementFirestoreMapper.toMap(movement);

      expect(map.containsKey('id'), isFalse);
    });

    test('fromMap reconstruye el movimiento con el id del documento', () {
      final map = MovementFirestoreMapper.toMap(movement);

      final restored = MovementFirestoreMapper.fromMap('tx-100', map);

      expect(restored, movement);
    });

    test('fromMap convierte un monto entero en double y lee expense', () {
      final restored = MovementFirestoreMapper.fromMap('tx-200', {
        'title': 'Pasajes',
        'category': 'Transporte',
        'amount': 48,
        'type': 'expense',
        'date': Timestamp.fromDate(DateTime(2026, 11, 6)),
      });

      expect(restored.amount, 48.0);
      expect(restored.type, MovementType.expense);
      expect(restored.date, DateTime(2026, 11, 6));
    });

    test('los campos faltantes usan valores seguros', () {
      final restored = MovementFirestoreMapper.fromMap('tx-300', {});

      expect(restored.id, 'tx-300');
      expect(restored.title, 'Sin título');
      expect(restored.category, 'Sin categoría');
      expect(restored.amount, 0);
      expect(restored.type, MovementType.expense);
      expect(restored.date, DateTime.fromMillisecondsSinceEpoch(0));
    });
  });
}
