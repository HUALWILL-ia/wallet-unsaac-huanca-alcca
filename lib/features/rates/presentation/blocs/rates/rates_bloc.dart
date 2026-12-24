import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/rates/domain/failures/rates_failure.dart';
import 'package:wallet_unsaac/features/rates/domain/repositories/rates_repository.dart';
import 'package:wallet_unsaac/features/rates/presentation/blocs/rates/rates_event.dart';
import 'package:wallet_unsaac/features/rates/presentation/blocs/rates/rates_state.dart';

/// SesiÃ³n 7 Â· Reto 1: bloc del tipo de cambio. Independiente del clima y de
/// la billetera: si falla, las otras tarjetas no se enteran.
class RatesBloc extends Bloc<RatesEvent, RatesState> {
  RatesBloc({required this._repository}) : super(const RatesInitial()) {
    on<RatesRequested>(_onRequested);
    on<RatesRetryRequested>(_onRequested);
  }

  final RatesRepository _repository;

  Future<void> _onRequested(RatesEvent event, Emitter<RatesState> emit) async {
    if (state is RatesLoading) return;
    emit(const RatesLoading());
    try {
      final rate = await _repository.fetchUsdToPen();
      if (emit.isDone) return;
      emit(RatesReady(rate));
    } on RatesException catch (error) {
      if (emit.isDone) return;
      emit(RatesFailure(error.message, error.reason));
    } on Exception {
      if (emit.isDone) return;
      emit(
        const RatesFailure(RatesMessages.unknown, RatesFailureReason.unknown),
      );
    }
  }
}
