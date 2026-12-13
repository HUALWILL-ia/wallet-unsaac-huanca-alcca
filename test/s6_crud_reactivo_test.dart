import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/flaky_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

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

final _lunch = Movement(
  id: 'tx-003',
  title: 'Almuerzo en el comedor',
  category: 'Alimentación',
  amount: 7.5,
  type: MovementType.expense,
  date: DateTime(2026, 11, 7),
);

WalletSummary _summary(List<Movement> movements) =>
    WalletSummary(movements: movements);

late InMemoryWalletRepository _repository;

MovementsBloc _buildBloc() {
  _repository = InMemoryWalletRepository(
    latency: Duration.zero,
    movements: [_income, _expense],
  );
  return MovementsBloc(repository: _repository);
}

/// Deja correr las tareas pendientes para que el stream entregue.
Future<void> _flush() async {
  for (var i = 0; i < 3; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  group('Sesión 6 — CRUD reactivo en el MovementsBloc', () {
    blocTest<MovementsBloc, MovementsState>(
      'MovementsStarted se suscribe: un cambio externo llega sin otro evento',
      build: _buildBloc,
      act: (bloc) async {
        bloc.add(const MovementsStarted());
        await _flush();
        // Como si otro dispositivo escribiera en la misma cuenta.
        await _repository.addMovement(_lunch);
        await _flush();
      },
      expect: () => [
        const MovementsLoading(),
        MovementsReady(_summary([_income, _expense])),
        MovementsReady(_summary([_income, _expense, _lunch])),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'alta: el resumen contiene el movimiento nuevo',
      build: _buildBloc,
      act: (bloc) async {
        bloc.add(const MovementsStarted());
        await _flush();
        bloc.add(MovementAdded(_lunch));
        await _flush();
      },
      expect: () => [
        const MovementsLoading(),
        MovementsReady(_summary([_income, _expense])),
        MovementsReady(_summary([_income, _expense]), isSaving: true),
        MovementsReady(_summary([_income, _expense, _lunch])),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'actualización: el resumen reemplaza el movimiento en su lugar',
      build: _buildBloc,
      act: (bloc) async {
        bloc.add(const MovementsStarted());
        await _flush();
        bloc.add(MovementUpdated(_expense.copyWith(amount: 50)));
        await _flush();
      },
      // Reto 1: con lista visible la edición es optimista (isSyncing).
      expect: () => [
        const MovementsLoading(),
        MovementsReady(_summary([_income, _expense])),
        MovementsReady(
          _summary([_income, _expense.copyWith(amount: 50)]),
          isSyncing: true,
        ),
        MovementsReady(_summary([_income, _expense.copyWith(amount: 50)])),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'baja: el resumen ya no lo contiene',
      build: _buildBloc,
      act: (bloc) async {
        bloc.add(const MovementsStarted());
        await _flush();
        bloc.add(const MovementRemoved('tx-001'));
        await _flush();
      },
      expect: () => [
        const MovementsLoading(),
        MovementsReady(_summary([_income, _expense])),
        MovementsReady(_summary([_expense])),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'error del stream: MovementsFailure y el reintento se vuelve a suscribir',
      build: () => MovementsBloc(
        repository: FlakyWalletRepository(
          InMemoryWalletRepository(
            latency: Duration.zero,
            movements: [_income],
          ),
        ),
      ),
      act: (bloc) async {
        bloc.add(const MovementsStarted());
        await _flush();
        bloc.add(const MovementsStarted()); // «Reintentar»
        await _flush();
      },
      expect: () => [
        const MovementsLoading(),
        const MovementsFailure(MovementsBloc.loadFailureMessage),
        const MovementsLoading(),
        MovementsReady(_summary([_income])),
      ],
    );
  });
}
