import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

import 'helpers/signed_in_auth.dart';

final _income = Movement(
  id: 'tx-001',
  title: 'Sueldo de prácticas',
  category: 'Trabajo',
  amount: 1200,
  type: MovementType.income,
  date: DateTime(2026, 11, 2),
);

final _expense = Movement(
  id: 'tx-002',
  title: 'Pasajes al campus',
  category: 'Transporte',
  amount: 48,
  type: MovementType.expense,
  date: DateTime(2026, 11, 6),
);

InMemoryWalletRepository _memory() => InMemoryWalletRepository(
  latency: Duration.zero,
  movements: [_income, _expense],
);

void main() {
  group('Sesión 6 · Reto 3 — Papelera y restauración', () {
    test('ciclo eliminar–restaurar: vuelve con el mismo id y en su lugar', () async {
      final repository = _memory();
      addTearDown(repository.dispose);

      await repository.softDelete('tx-001');
      final trash = await repository.loadTrash();
      expect(trash.single.id, 'tx-001');

      final summary = await repository.restore('tx-001');

      expect(summary.movements, [_income, _expense]);
      expect(summary.movements.first.deletedAt, isNull);
      expect(await repository.loadTrash(), isEmpty);
    });

    test('restaurar un movimiento activo o inexistente no cambia nada', () async {
      final repository = _memory();
      addTearDown(repository.dispose);

      final active = await repository.restore('tx-002');
      final missing = await repository.restore('tx-999');

      expect(active.movements, [_income, _expense]);
      expect(missing.movements, [_income, _expense]);
    });

    late InMemoryWalletRepository blocRepository;

    blocTest<MovementsBloc, MovementsState>(
      'MovementRestored devuelve el movimiento al resumen',
      build: () {
        blocRepository = _memory();
        return MovementsBloc(repository: blocRepository);
      },
      seed: () => MovementsReady(WalletSummary(movements: [_expense])),
      act: (bloc) async {
        await blocRepository.softDelete('tx-001');
        bloc.add(const MovementRestored('tx-001'));
      },
      expect: () => [
        MovementsReady(WalletSummary(movements: [_income, _expense])),
      ],
    );

    testWidgets('eliminar, ver en la papelera y restaurar desde Ajustes', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        WalletApp(
          firebaseStatus: const FirebaseStatus.notConfigured(),
          authRepository: signedInAuth(),
          walletRepository: InMemoryWalletRepository(latency: Duration.zero),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Eliminar Sueldo de prácticas'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_delete')));
      await tester.pumpAndSettle();
      expect(find.text('6 registros'), findsOneWidget);

      await tester.tap(find.text('Ajustes'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings_papelera')));
      await tester.pumpAndSettle();
      expect(find.text('Sueldo de prácticas'), findsOneWidget);

      await tester.tap(find.byKey(const Key('restore_tx-001')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('trash_empty')), findsOneWidget);

      await tester.tap(find.text('Billetera'));
      await tester.pumpAndSettle();
      expect(find.text('Sueldo de prácticas'), findsOneWidget);
      expect(find.text('7 registros'), findsOneWidget);
    });
  });
}
