import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/flaky_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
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

final WalletSummary _visible = WalletSummary(movements: [_income]);

/// Repositorio en memoria que falla la primera escritura (sin red ni
/// Firebase): alta, baja o edición.
WalletRepository _failsFirstWrite() => FlakyWalletRepository(
  InMemoryWalletRepository(latency: Duration.zero, movements: [_income]),
  loadFailures: 0,
  writeFailures: 1,
);

/// Pantalla alta para que el saldo y toda la lista estén construidos.
void _useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  group('Reto 3 — Error visible y reintento', () {
    blocTest<MovementsBloc, MovementsState>(
      'un fallo de baja conserva el resumen dentro del estado de error',
      build: () => MovementsBloc(repository: _failsFirstWrite()),
      seed: () => MovementsReady(_visible),
      act: (bloc) => bloc.add(const MovementRemoved('tx-001')),
      expect: () => [
        MovementsFailure(
          MovementsBloc.removeFailureMessage,
          summary: _visible,
        ),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'un fallo de la carga inicial no tiene resumen (vista de error)',
      build: () => MovementsBloc(
        repository: FlakyWalletRepository(
          InMemoryWalletRepository(latency: Duration.zero),
        ),
      ),
      act: (bloc) => bloc.add(const MovementsStarted()),
      expect: () => [
        const MovementsLoading(),
        const MovementsFailure(MovementsBloc.loadFailureMessage),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'tras un fallo, el siguiente intento vuelve a guardar y lo logra',
      build: () => MovementsBloc(repository: _failsFirstWrite()),
      seed: () => MovementsReady(_visible),
      act: (bloc) async {
        bloc.add(MovementAdded(_newMovement));
        await Future<void>.delayed(Duration.zero);
        bloc.add(MovementAdded(_newMovement));
      },
      expect: () => [
        MovementsReady(_visible, isSaving: true),
        MovementsFailure(MovementsBloc.addFailureMessage, summary: _visible),
        MovementsReady(_visible, isSaving: true),
        MovementsReady(WalletSummary(movements: [_income, _newMovement])),
      ],
    );

    testWidgets('un fallo de alta muestra el SnackBar y mantiene la lista', (
      tester,
    ) async {
      _useTallScreen(tester);
      await tester.pumpWidget(
        WalletApp(
          firebaseStatus: const FirebaseStatus.notConfigured(),
          authRepository: signedInAuth(),
          walletRepository: _failsFirstWrite(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ingreso'));
      await tester.pump(); // procesa el evento
      await tester.pump(); // anima la entrada del SnackBar

      expect(find.byType(SnackBar), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.text('No se pudo registrar el movimiento.'),
        ),
        findsOneWidget,
      );
      // La lista sigue visible: no aparece la vista de error a pantalla
      // completa.
      expect(find.text('Sueldo de prácticas'), findsOneWidget);
      expect(
        find.text('Revisa la conexión y vuelve a intentarlo.'),
        findsNothing,
      );
    });

    testWidgets('Reintentar del SnackBar envía MovementsStarted', (
      tester,
    ) async {
      _useTallScreen(tester);
      await tester.pumpWidget(
        WalletApp(
          firebaseStatus: const FirebaseStatus.notConfigured(),
          authRepository: signedInAuth(),
          walletRepository: _failsFirstWrite(),
        ),
      );
      await tester.pumpAndSettle();
      final bloc = tester
          .element(find.byType(Scaffold).first)
          .read<MovementsBloc>();

      await tester.tap(find.text('Ingreso'));
      await tester.pumpAndSettle();
      expect(bloc.state, isA<MovementsFailure>());

      await tester.tap(find.widgetWithText(SnackBarAction, 'Reintentar'));
      await tester.pumpAndSettle();

      expect(bloc.state, MovementsReady(_visible));
      expect(find.text('1 registros'), findsOneWidget);
    });
  });
}
