import 'package:bloc_test/bloc_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/mappers/movement_firestore_mapper.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

final _lunch = Movement(
  id: 'tx-010',
  title: 'Almuerzo',
  category: 'Comida',
  amount: 12,
  type: MovementType.expense,
  date: DateTime(2026, 12, 1),
);

final _grant = Movement(
  id: 'tx-011',
  title: 'Beca',
  category: 'Beca',
  amount: 450,
  type: MovementType.income,
  date: DateTime(2026, 12, 2),
);

void main() {
  group('Sesión 5 · Reto 2 — Borrado lógico', () {
    test('softDelete lo quita de la lista pero queda en la papelera con su id', () async {
      final repository = InMemoryWalletRepository(
        latency: Duration.zero,
        movements: [_lunch, _grant],
      );
      addTearDown(repository.dispose);

      final summary = await repository.softDelete('tx-010');
      final trash = await repository.loadTrash();

      expect(summary.movements, [_grant]);
      expect(summary.balance, 450);
      expect(trash, hasLength(1));
      expect(trash.single.id, 'tx-010');
      expect(trash.single.title, 'Almuerzo');
      expect(trash.single.deletedAt, isNotNull);
    });

    test('watchSummary deja de emitir el movimiento eliminado', () async {
      final repository = InMemoryWalletRepository(
        latency: Duration.zero,
        movements: [_lunch, _grant],
      );
      addTearDown(repository.dispose);

      final counts = <int>[];
      final subscription = repository
          .watchSummary()
          .map((summary) => summary.movements.length)
          .listen(counts.add);
      await _flush();
      await repository.softDelete('tx-010');
      await _flush();
      await subscription.cancel();

      expect(counts, [2, 1]);
    });

    test('el mapper escribe y lee deletedAt solo si existe', () {
      final deletedAt = DateTime(2026, 12, 2, 18, 30);

      final active = MovementFirestoreMapper.toMap(_lunch);
      final deleted = MovementFirestoreMapper.toMap(_lunch.markDeleted(deletedAt));
      final restored = MovementFirestoreMapper.fromMap('tx-010', deleted);

      expect(active.containsKey('deletedAt'), isFalse);
      expect(deleted['deletedAt'], Timestamp.fromDate(deletedAt));
      expect(restored.id, 'tx-010');
      expect(restored.deletedAt, deletedAt);
      expect(restored.isDeleted, isTrue);
    });

    late InMemoryWalletRepository blocRepository;

    blocTest<MovementsBloc, MovementsState>(
      'MovementRemoved hace un borrado lógico desde el bloc',
      build: () {
        blocRepository = InMemoryWalletRepository(
          latency: Duration.zero,
          movements: [_lunch, _grant],
        );
        return MovementsBloc(repository: blocRepository);
      },
      act: (bloc) => bloc.add(const MovementRemoved('tx-010')),
      expect: () => [
        isA<MovementsReady>().having(
          (state) => state.summary.movements,
          'movimientos visibles',
          [_grant],
        ),
      ],
      verify: (_) async {
        final trash = await blocRepository.loadTrash();
        expect(trash.map((movement) => movement.id).toList(), ['tx-010']);
      },
    );
  });
}

Future<void> _flush() async {
  for (var i = 0; i < 3; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}
