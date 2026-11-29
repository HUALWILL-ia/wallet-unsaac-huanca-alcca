import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movement_filter.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

import 'helpers/signed_in_auth.dart';

final Movement _salary = Movement(
  id: 'tx-001',
  title: 'Sueldo de prácticas',
  category: 'Trabajo',
  amount: 1200,
  type: MovementType.income,
  date: DateTime(2026, 11, 2),
);

final Movement _bus = Movement(
  id: 'tx-002',
  title: 'Pasajes al campus',
  category: 'Transporte',
  amount: 48,
  type: MovementType.expense,
  date: DateTime(2026, 11, 6),
);

final Movement _grant = Movement(
  id: 'tx-003',
  title: 'Beca de comedor',
  category: 'Beca',
  amount: 450,
  type: MovementType.income,
  date: DateTime(2026, 11, 3),
);

final WalletSummary _summary = WalletSummary(
  movements: [_salary, _bus, _grant],
);

MovementsBloc _buildBloc() => MovementsBloc(
  repository: InMemoryWalletRepository(
    latency: Duration.zero,
    movements: [_salary, _bus, _grant],
  ),
);

void main() {
  group('Reto 4 — Filtro por tipo', () {
    blocTest<MovementsBloc, MovementsState>(
      'filtro de ingresos: solo ingresos y el saldo no cambia',
      build: _buildBloc,
      seed: () => MovementsReady(_summary),
      act: (bloc) =>
          bloc.add(const MovementsFilterChanged(MovementFilter.income)),
      expect: () => [
        MovementsReady(_summary, filter: MovementFilter.income),
      ],
      verify: (bloc) {
        final state = bloc.state as MovementsReady;
        expect(state.visibleMovements, [_salary, _grant]);
        expect(state.summary, _summary);
        expect(state.summary.balance, closeTo(1602, 0.001));
      },
    );

    blocTest<MovementsBloc, MovementsState>(
      'filtro de egresos: solo egresos y el saldo no cambia',
      build: _buildBloc,
      seed: () => MovementsReady(_summary),
      act: (bloc) =>
          bloc.add(const MovementsFilterChanged(MovementFilter.expense)),
      expect: () => [
        MovementsReady(_summary, filter: MovementFilter.expense),
      ],
      verify: (bloc) {
        final state = bloc.state as MovementsReady;
        expect(state.visibleMovements, [_bus]);
        expect(state.summary.balance, closeTo(1602, 0.001));
      },
    );

    blocTest<MovementsBloc, MovementsState>(
      'filtro «todos»: vuelve a mostrar la lista completa',
      build: _buildBloc,
      seed: () => MovementsReady(_summary, filter: MovementFilter.expense),
      act: (bloc) => bloc.add(const MovementsFilterChanged(MovementFilter.all)),
      expect: () => [MovementsReady(_summary)],
      verify: (bloc) {
        final state = bloc.state as MovementsReady;
        expect(state.visibleMovements, [_salary, _bus, _grant]);
      },
    );

    blocTest<MovementsBloc, MovementsState>(
      'el filtro se conserva al agregar un movimiento',
      build: _buildBloc,
      seed: () => MovementsReady(_summary, filter: MovementFilter.expense),
      act: (bloc) => bloc.add(
        MovementAdded(
          Movement(
            id: 'tx-004',
            title: 'Almuerzo',
            category: 'Alimentación',
            amount: 7.50,
            type: MovementType.expense,
            date: DateTime(2026, 11, 7),
          ),
        ),
      ),
      verify: (bloc) {
        final state = bloc.state as MovementsReady;
        expect(state.filter, MovementFilter.expense);
        expect(state.visibleMovements.map((m) => m.id), ['tx-002', 'tx-004']);
        expect(state.isSaving, isFalse);
      },
    );

    blocTest<MovementsBloc, MovementsState>(
      'cambiar el filtro sin lista visible se ignora',
      build: _buildBloc,
      act: (bloc) =>
          bloc.add(const MovementsFilterChanged(MovementFilter.income)),
      expect: () => <MovementsState>[],
    );

    test('filter forma parte de la igualdad de MovementsReady', () {
      expect(
        MovementsReady(_summary),
        isNot(MovementsReady(_summary, filter: MovementFilter.income)),
      );
    });

    testWidgets('el SegmentedButton filtra la lista y el saldo se mantiene', (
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

      await tester.tap(find.byTooltip('Mostrar solo ingresos'));
      await tester.pumpAndSettle();

      expect(find.text('Sueldo de prácticas'), findsOneWidget);
      expect(find.text('Pensión universitaria'), findsNothing);
      expect(find.text('S/ 1,274.60'), findsOneWidget);

      await tester.tap(find.byTooltip('Mostrar solo egresos'));
      await tester.pumpAndSettle();

      expect(find.text('Sueldo de prácticas'), findsNothing);
      expect(find.text('Pensión universitaria'), findsOneWidget);
      expect(find.text('S/ 1,274.60'), findsOneWidget);
    });
  });
}
