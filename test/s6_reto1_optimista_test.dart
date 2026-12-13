import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/flaky_wallet_repository.dart';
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

final _before = WalletSummary(movements: [_income, _expense]);
final _after = WalletSummary(
  movements: [_income, _expense.copyWith(amount: 100)],
);

InMemoryWalletRepository _memory() => InMemoryWalletRepository(
  latency: Duration.zero,
  movements: [_income, _expense],
);

void main() {
  group('Sesión 6 · Reto 1 — Actualización optimista', () {
    blocTest<MovementsBloc, MovementsState>(
      'la lista cambia de inmediato y luego se confirma',
      build: () => MovementsBloc(repository: _memory()),
      seed: () => MovementsReady(_before),
      act: (bloc) => bloc.add(MovementUpdated(_expense.copyWith(amount: 100))),
      expect: () => [
        MovementsReady(_after, isSyncing: true),
        MovementsReady(_after),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'si el repositorio falla, rollback al resumen anterior',
      build: () => MovementsBloc(
        repository: FlakyWalletRepository(
          _memory(),
          loadFailures: 0,
          writeFailures: 1,
        ),
      ),
      seed: () => MovementsReady(_before),
      act: (bloc) => bloc.add(MovementUpdated(_expense.copyWith(amount: 100))),
      expect: () => [
        MovementsReady(_after, isSyncing: true),
        MovementsFailure(MovementsBloc.updateFailureMessage, summary: _before),
      ],
      verify: (bloc) {
        // Criterio: la interfaz no queda con el dato falso (100) tras el error.
        final failure = bloc.state as MovementsFailure;
        expect(failure.summary!.movements[1].amount, 48);
        expect(failure.summary!.balance, closeTo(1152, 0.001));
      },
    );

    test('isSyncing forma parte de la igualdad y de copyWith', () {
      final ready = MovementsReady(_before);
      final syncing = ready.copyWith(isSyncing: true);

      expect(ready.isSyncing, isFalse);
      expect(syncing.isSyncing, isTrue);
      expect(syncing, isNot(ready));
      expect(syncing.copyWith(isSyncing: false), ready);
    });

    testWidgets('tras un fallo la pantalla vuelve al monto original', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        WalletApp(
          firebaseStatus: const FirebaseStatus.notConfigured(),
          authRepository: signedInAuth(),
          walletRepository: FlakyWalletRepository(
            _memory(),
            loadFailures: 0,
            writeFailures: 1,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('- S/ 48.00'), findsOneWidget);

      await tester.tap(find.byTooltip('Editar Pasajes al campus'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('movement_form_amount')),
        '100',
      );
      await tester.tap(find.byKey(const Key('movement_form_save')));
      await tester.pumpAndSettle();

      expect(find.text('No se pudo actualizar el movimiento.'), findsOneWidget);
      expect(find.text('- S/ 48.00'), findsOneWidget);
      expect(find.text('- S/ 100.00'), findsNothing);
    });
  });
}
