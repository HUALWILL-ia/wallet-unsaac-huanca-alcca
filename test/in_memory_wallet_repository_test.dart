import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

void main() {
  test('el repositorio en memoria entrega los movimientos de demostración', () async {
    final repository = InMemoryWalletRepository(latency: Duration.zero);

    final summary = await repository.loadSummary();

    expect(summary.movements, hasLength(7));
    expect(summary.income, 1770);
    expect(summary.expenses, 495.40);
    expect(summary.balance, closeTo(1274.60, 0.001));
  });

  group('Sesión 5 · watchSummary', () {
    final extra = Movement(
      id: 'tx-900',
      title: 'Venta de libro',
      category: 'Ingreso extra',
      amount: 30,
      type: MovementType.income,
      date: DateTime(2026, 11, 23),
    );

    test('emite primero el estado inicial', () async {
      final repository = InMemoryWalletRepository(latency: Duration.zero);
      addTearDown(repository.dispose);

      final first = await repository.watchSummary().first;

      expect(first.movements, hasLength(7));
    });

    test('emite el resumen nuevo después de un alta', () async {
      final repository = InMemoryWalletRepository(
        latency: Duration.zero,
        movements: const [],
      );
      addTearDown(repository.dispose);

      final emitted = <WalletSummary>[];
      final subscription = repository.watchSummary().listen(emitted.add);
      await _flush();
      await repository.addMovement(extra);
      await _flush();
      await subscription.cancel();

      expect(emitted, hasLength(2));
      expect(emitted.first.isEmpty, isTrue);
      expect(emitted.last.movements, [extra]);
    });

    test('emite después de eliminar y de vaciar', () async {
      final repository = InMemoryWalletRepository(
        latency: Duration.zero,
        movements: [extra],
      );
      addTearDown(repository.dispose);

      final emitted = <int>[];
      final subscription = repository
          .watchSummary()
          .map((summary) => summary.movements.length)
          .listen(emitted.add);
      await _flush();
      await repository.addMovement(
        Movement(
          id: 'tx-901',
          title: 'Fotocopias',
          category: 'Educación',
          amount: 5,
          type: MovementType.expense,
          date: DateTime(2026, 11, 24),
        ),
      );
      await repository.removeMovement('tx-900');
      await repository.clearMovements();
      await _flush();
      await subscription.cancel();

      expect(emitted, [1, 2, 1, 0]);
    });
  });
}

/// Deja correr las tareas pendientes para que el stream entregue sus eventos.
Future<void> _flush() async {
  for (var i = 0; i < 3; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}
