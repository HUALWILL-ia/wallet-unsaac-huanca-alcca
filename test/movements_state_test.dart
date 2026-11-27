import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

Movement _movement({String id = 'tx-001', DateTime? date}) => Movement(
  id: id,
  title: 'Sueldo de prácticas',
  category: 'Trabajo',
  amount: 1200,
  type: MovementType.income,
  date: date ?? DateTime(2026, 11, 2),
);

void main() {
  group('Igualdad por valor', () {
    test('dos Movement con los mismos valores son iguales', () {
      expect(_movement(), _movement());
      expect(_movement().hashCode, _movement().hashCode);
    });

    test('la fecha forma parte de la identidad del Movement', () {
      expect(
        _movement(date: DateTime(2026, 11, 2)),
        isNot(_movement(date: DateTime(2026, 11, 3))),
      );
    });

    test('dos WalletSummary con listas iguales son iguales', () {
      expect(
        WalletSummary(movements: [_movement()]),
        WalletSummary(movements: [_movement()]),
      );
    });

    test('dos MovementsReady con el mismo resumen son iguales', () {
      expect(
        MovementsReady(WalletSummary(movements: [_movement()])),
        MovementsReady(WalletSummary(movements: [_movement()])),
      );
    });

    test('MovementsFailure compara por mensaje', () {
      expect(const MovementsFailure('a'), const MovementsFailure('a'));
      expect(const MovementsFailure('a'), isNot(const MovementsFailure('b')));
    });
  });
}
