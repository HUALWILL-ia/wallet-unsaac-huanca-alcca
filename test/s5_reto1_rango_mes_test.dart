import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/month_range.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

Movement _movement(String id, DateTime date) => Movement(
  id: id,
  title: 'Movimiento $id',
  category: 'Prueba',
  amount: 10,
  type: MovementType.income,
  date: date,
);

void main() {
  group('Sesión 5 · Reto 1 — Consulta por rango de fechas', () {
    test('MonthRange es [inicio del mes, inicio del mes siguiente)', () {
      final range = MonthRange.of(DateTime(2026, 11, 20));

      expect(range.start, DateTime(2026, 11));
      expect(range.end, DateTime(2026, 12));
      expect(range.contains(DateTime(2026, 11)), isTrue);
      expect(range.contains(DateTime(2026, 11, 30, 23, 59)), isTrue);
      expect(range.contains(DateTime(2026, 12)), isFalse);
      expect(range.contains(DateTime(2026, 10, 31, 23, 59)), isFalse);
    });

    test('diciembre termina en enero del año siguiente', () {
      final range = MonthRange.of(DateTime(2026, 12, 5));

      expect(range.end, DateTime(2027));
      expect(monthLabel(DateTime(2026, 12)), 'diciembre de 2026');
    });

    test('watchMonth no trae movimientos de otro mes y ordena descendente', () async {
      final repository = InMemoryWalletRepository(
        latency: Duration.zero,
        movements: [
          _movement('oct', DateTime(2026, 10, 31, 23, 59)),
          _movement('nov-1', DateTime(2026, 11, 2)),
          _movement('nov-2', DateTime(2026, 11, 20)),
          _movement('dic', DateTime(2026, 12)),
        ],
      );
      addTearDown(repository.dispose);

      final november = await repository.watchMonth(DateTime(2026, 11)).first;

      expect(november.movements.map((m) => m.id).toList(), ['nov-2', 'nov-1']);
    });

    test('watchMonth se actualiza solo con altas del mismo mes', () async {
      final repository = InMemoryWalletRepository(
        latency: Duration.zero,
        movements: const [],
      );
      addTearDown(repository.dispose);

      final counts = <int>[];
      final subscription = repository
          .watchMonth(DateTime(2026, 12))
          .map((summary) => summary.movements.length)
          .listen(counts.add);
      await _flush();
      await repository.addMovement(_movement('nov', DateTime(2026, 11, 15)));
      await repository.addMovement(_movement('dic', DateTime(2026, 12, 2)));
      await _flush();
      await subscription.cancel();

      expect(counts, [0, 0, 1]);
    });
  });
}

Future<void> _flush() async {
  for (var i = 0; i < 3; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}
