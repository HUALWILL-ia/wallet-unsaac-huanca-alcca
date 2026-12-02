import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/mappers/movement_firestore_mapper.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

final _movement = Movement(
  id: 'tx-020',
  title: 'Pasajes',
  category: 'Transporte',
  amount: 48,
  type: MovementType.expense,
  date: DateTime(2026, 12, 2),
);

void main() {
  group('Sesión 5 · Reto 3 — Auditoría de escrituras', () {
    test('toCreateMap agrega createdBy con el uid y fechas del servidor', () {
      final map = MovementFirestoreMapper.toCreateMap(_movement, uid: 'uid-A');

      expect(map['createdBy'], 'uid-A');
      expect(map['createdAt'], isA<FieldValue>());
      expect(map['updatedAt'], isA<FieldValue>());
      expect(map['title'], 'Pasajes');
      expect(map.containsKey('id'), isFalse);
    });

    test('toUpdateMap no envía createdAt ni createdBy', () {
      final map = MovementFirestoreMapper.toUpdateMap(
        _movement.copyWith(amount: 50),
      );

      expect(map.containsKey('createdAt'), isFalse);
      expect(map.containsKey('createdBy'), isFalse);
      expect(map['updatedAt'], isA<FieldValue>());
      expect(map['amount'], 50);
    });

    test('fromMap conserva createdAt, updatedAt y createdBy', () {
      final created = DateTime(2026, 12, 2, 9, 15);
      final updated = DateTime(2026, 12, 2, 10, 40);

      final restored = MovementFirestoreMapper.fromMap('tx-020', {
        ...MovementFirestoreMapper.toMap(_movement),
        'createdAt': Timestamp.fromDate(created),
        'updatedAt': Timestamp.fromDate(updated),
        'createdBy': 'uid-A',
      });

      expect(restored.createdAt, created);
      expect(restored.updatedAt, updated);
      expect(restored.createdBy, 'uid-A');
      expect(restored, _movement);
    });

    test('copyWith y markDeleted conservan la auditoría', () {
      final audited = MovementFirestoreMapper.fromMap('tx-020', {
        ...MovementFirestoreMapper.toMap(_movement),
        'createdAt': Timestamp.fromDate(DateTime(2026, 12, 2, 9, 15)),
        'createdBy': 'uid-A',
      });

      final edited = audited.copyWith(title: 'Pasajes de la semana');
      final deleted = audited.markDeleted(DateTime(2026, 12, 3));

      expect(edited.createdAt, audited.createdAt);
      expect(edited.createdBy, 'uid-A');
      expect(deleted.createdAt, audited.createdAt);
      expect(deleted.createdBy, 'uid-A');
    });
  });
}
