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
import 'package:wallet_unsaac/features/wallet/presentation/widgets/edit_movement_dialog.dart';

import 'helpers/signed_in_auth.dart';

final Movement _income = Movement(
  id: 'tx-001',
  title: 'Sueldo de prácticas',
  category: 'Trabajo',
  amount: 1200,
  type: MovementType.income,
  date: DateTime(2026, 11, 2),
);

final Movement _expense = Movement(
  id: 'tx-002',
  title: 'Pasajes al campus',
  category: 'Transporte',
  amount: 48,
  type: MovementType.expense,
  date: DateTime(2026, 11, 6),
);

final Movement _lunch = Movement(
  id: 'tx-003',
  title: 'Almuerzo',
  category: 'Alimentación',
  amount: 7.50,
  type: MovementType.expense,
  date: DateTime(2026, 11, 7),
);

InMemoryWalletRepository _repository() => InMemoryWalletRepository(
  latency: Duration.zero,
  movements: [_income, _expense, _lunch],
);

void main() {
  group('Reto 1 — Edición de un movimiento', () {
    test('copyWith cambia los campos pedidos y conserva el id', () {
      final edited = _expense.copyWith(amount: 100, title: 'Pasajes');

      expect(edited.id, _expense.id);
      expect(edited.amount, 100);
      expect(edited.title, 'Pasajes');
      expect(edited.category, _expense.category);
      expect(edited, isNot(_expense));
    });

    test('updateMovement reemplaza en la misma posición sin duplicar', () async {
      final repository = _repository();

      final summary = await repository.updateMovement(
        _expense.copyWith(amount: 100),
      );

      expect(summary.movements.map((m) => m.id), ['tx-001', 'tx-002', 'tx-003']);
      expect(summary.movements[1].amount, 100);
    });

    blocTest<MovementsBloc, MovementsState>(
      'MovementUpdated conserva la posición y cambia el saldo',
      build: () => MovementsBloc(repository: _repository()),
      act: (bloc) => bloc.add(MovementUpdated(_expense.copyWith(amount: 100))),
      expect: () => [
        MovementsReady(
          WalletSummary(
            movements: [_income, _expense.copyWith(amount: 100), _lunch],
          ),
        ),
      ],
      verify: (bloc) {
        final summary = (bloc.state as MovementsReady).summary;
        // Antes: 1200 - 48 - 7.50 = 1144.50. Después: 1200 - 100 - 7.50.
        expect(summary.balance, closeTo(1092.50, 0.001));
        expect(summary.movements, hasLength(3));
      },
    );

    blocTest<MovementsBloc, MovementsState>(
      'editar un id inexistente no emite un estado nuevo',
      build: () => MovementsBloc(repository: _repository()),
      seed: () => MovementsReady(
        WalletSummary(movements: [_income, _expense, _lunch]),
      ),
      act: (bloc) => bloc.add(
        MovementUpdated(
          Movement(
            id: 'tx-inexistente',
            title: 'Nada',
            category: 'Nada',
            amount: 1,
            type: MovementType.expense,
            date: DateTime(2026),
          ),
        ),
      ),
      expect: () => <MovementsState>[],
    );

    blocTest<MovementsBloc, MovementsState>(
      'si el repositorio falla al editar se emite el mensaje de error',
      build: () => MovementsBloc(
        repository: FlakyWalletRepository(
          _repository(),
          loadFailures: 0,
          writeFailures: 1,
        ),
      ),
      act: (bloc) => bloc.add(MovementUpdated(_expense.copyWith(amount: 1))),
      expect: () => [
        const MovementsFailure(MovementsBloc.updateFailureMessage),
      ],
    );

    testWidgets('el formulario edita el monto y la pantalla muestra el saldo', (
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
      expect(find.text('S/ 1,274.60'), findsOneWidget);

      await tester.tap(find.byTooltip('Editar Pasajes al campus'));
      await tester.pumpAndSettle();
      expect(find.text('Editar movimiento'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextFormField, 'Monto'), '100');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      // 1,274.60 + 48 - 100 = 1,222.60; sigue habiendo 7 registros.
      expect(find.text('S/ 1,222.60'), findsOneWidget);
      expect(find.text('7 registros'), findsOneWidget);
      expect(find.text('- S/ 100.00'), findsOneWidget);
    });

    testWidgets('el formulario rechaza un monto inválido', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showDialog<Movement>(
                  context: context,
                  builder: (_) => EditMovementDialog(movement: _expense),
                ),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();

      await tester.enterText(find.widgetWithText(TextFormField, 'Monto'), '-5');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(find.text('Ingresa un monto mayor que cero.'), findsOneWidget);
      expect(find.text('Editar movimiento'), findsOneWidget);
    });
  });
}
