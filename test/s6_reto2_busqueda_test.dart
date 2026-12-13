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

final _grant = Movement(
  id: 'tx-003',
  title: 'Beca de comedor',
  category: 'Beca',
  amount: 450,
  type: MovementType.income,
  date: DateTime(2026, 11, 3),
);

final _summary = WalletSummary(movements: [_income, _expense, _grant]);

List<String> _ids(MovementsReady state) =>
    state.visibleMovements.map((movement) => movement.id).toList();

void _useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  group('Sesión 6 · Reto 2 — Búsqueda y filtro', () {
    test('busca en el título sin distinguir mayúsculas ni tildes', () {
      final state = MovementsReady(_summary, query: 'PRACTICAS');

      expect(_ids(state), ['tx-001']);
    });

    test('busca también en la categoría', () {
      final state = MovementsReady(_summary, query: 'transp');

      expect(_ids(state), ['tx-002']);
    });

    test('la búsqueda se combina con el filtro por tipo', () {
      final state = MovementsReady(
        _summary,
        filter: MovementFilter.income,
        query: 'de',
      );

      // «de» está en dos títulos de ingreso; el filtro deja solo ingresos.
      expect(_ids(state), ['tx-001', 'tx-003']);
      expect(state.isFiltering, isTrue);
    });

    blocTest<MovementsBloc, MovementsState>(
      'buscar no cambia el resumen ni el saldo',
      build: () => MovementsBloc(
        repository: InMemoryWalletRepository(latency: Duration.zero),
      ),
      seed: () => MovementsReady(_summary),
      act: (bloc) => bloc.add(const MovementsSearchChanged('zzz')),
      expect: () => [MovementsReady(_summary, query: 'zzz')],
      verify: (bloc) {
        final state = bloc.state as MovementsReady;
        expect(state.visibleMovements, isEmpty);
        expect(state.summary.balance, closeTo(1602, 0.001));
      },
    );

    testWidgets('el buscador filtra y «Limpiar filtros» restaura la lista', (
      tester,
    ) async {
      _useTallScreen(tester);
      await tester.pumpWidget(
        WalletApp(
          firebaseStatus: const FirebaseStatus.notConfigured(),
          authRepository: signedInAuth(),
          walletRepository: InMemoryWalletRepository(latency: Duration.zero),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('movement_search')), 'pasajes');
      await tester.pumpAndSettle();
      expect(find.text('Pasajes al campus'), findsOneWidget);
      expect(find.text('Sueldo de prácticas'), findsNothing);
      expect(find.text('S/ 1,274.60'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('movement_search')), 'zzz');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('no_matches')), findsOneWidget);
      expect(find.text('Todavía no registraste movimientos.'), findsNothing);

      await tester.tap(find.byKey(const Key('clear_filters')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('no_matches')), findsNothing);
      expect(find.text('Sueldo de prácticas'), findsOneWidget);
      expect(find.text('Pasajes al campus'), findsOneWidget);
    });

    testWidgets('el filtro no rompe el estado vacío', (tester) async {
      _useTallScreen(tester);
      await tester.pumpWidget(
        WalletApp(
          firebaseStatus: const FirebaseStatus.notConfigured(),
          authRepository: signedInAuth(),
          walletRepository: InMemoryWalletRepository(
            latency: Duration.zero,
            movements: const [],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Todavía no registraste movimientos.'), findsOneWidget);
      expect(find.byKey(const Key('empty_add')), findsOneWidget);
      expect(find.byKey(const Key('movement_search')), findsNothing);
      expect(find.byKey(const Key('no_matches')), findsNothing);
    });
  });
}
