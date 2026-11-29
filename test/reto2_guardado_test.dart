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

final Movement _income = Movement(
  id: 'tx-001',
  title: 'Sueldo de prácticas',
  category: 'Trabajo',
  amount: 1200,
  type: MovementType.income,
  date: DateTime(2026, 11, 2),
);

final Movement _newMovement = Movement(
  id: 'tx-002',
  title: 'Almuerzo',
  category: 'Alimentación',
  amount: 7.50,
  type: MovementType.expense,
  date: DateTime(2026, 11, 7),
);

final WalletSummary _before = WalletSummary(movements: [_income]);
final WalletSummary _after = WalletSummary(movements: [_income, _newMovement]);

InMemoryWalletRepository _repository() =>
    InMemoryWalletRepository(latency: Duration.zero, movements: [_income]);

void main() {
  group('Reto 2 — Guardado visible', () {
    test('isSaving es false por defecto y forma parte de la igualdad', () {
      expect(MovementsReady(_before).isSaving, isFalse);
      expect(
        MovementsReady(_before),
        isNot(MovementsReady(_before, isSaving: true)),
      );
    });

    test('copyWith devuelve un estado nuevo sin modificar el original', () {
      final ready = MovementsReady(_before);
      final saving = ready.copyWith(isSaving: true);

      expect(saving.isSaving, isTrue);
      expect(saving.summary, _before);
      expect(ready.isSaving, isFalse);
    });

    blocTest<MovementsBloc, MovementsState>(
      'el alta emite [Ready(isSaving: true), Ready(isSaving: false)]',
      build: () => MovementsBloc(repository: _repository()),
      seed: () => MovementsReady(_before),
      act: (bloc) => bloc.add(MovementAdded(_newMovement)),
      expect: () => [
        MovementsReady(_before, isSaving: true),
        MovementsReady(_after),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'no repite la emisión si ya estaba guardando',
      build: () => MovementsBloc(repository: _repository()),
      seed: () => MovementsReady(_before, isSaving: true),
      act: (bloc) => bloc.add(MovementAdded(_newMovement)),
      expect: () => [MovementsReady(_after)],
    );

    blocTest<MovementsBloc, MovementsState>(
      'si el alta falla emite guardando y luego el error',
      build: () => MovementsBloc(
        repository: FlakyWalletRepository(
          _repository(),
          loadFailures: 0,
          writeFailures: 1,
        ),
      ),
      seed: () => MovementsReady(_before),
      act: (bloc) => bloc.add(MovementAdded(_newMovement)),
      expect: () => [
        MovementsReady(_before, isSaving: true),
        // Desde el Reto 3 el error conserva el resumen visible.
        MovementsFailure(MovementsBloc.addFailureMessage, summary: _before),
      ],
    );

    testWidgets('la lista no desaparece mientras se muestra «Guardando…»', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        WalletApp(
          firebaseStatus: const FirebaseStatus.notConfigured(),
          authRepository: signedInAuth(),
          walletRepository: InMemoryWalletRepository(
            latency: const Duration(milliseconds: 500),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ingreso'));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Guardando…'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.text('Sueldo de prácticas'), findsOneWidget);
      expect(find.text('7 registros'), findsOneWidget);

      await tester.pumpAndSettle();

      expect(find.text('Guardando…'), findsNothing);
      expect(find.text('8 registros'), findsOneWidget);
    });
  });
}
