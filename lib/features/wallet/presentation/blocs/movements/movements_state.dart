import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

/// Estados que el [MovementsBloc] puede emitir.
///
/// La jerarquía es sellada y exclusiva: en un instante el bloc está en una de
/// estas cuatro situaciones, nunca en dos. Cada subtipo lleva solo los datos
/// que necesita, de modo que la interfaz no tenga que revisar banderas
/// opcionales ni valores nulos.
sealed class MovementsState extends Equatable {
  const MovementsState();

  @override
  List<Object?> get props => const [];
}

/// Estado anterior a la primera carga.
final class MovementsInitial extends MovementsState {
  const MovementsInitial();
}

/// Hay una operación de lectura en curso.
final class MovementsLoading extends MovementsState {
  const MovementsLoading();
}

/// El resumen está disponible para pintarse.
///
/// Guarda el resumen y no la lista suelta: el resumen ya contiene los
/// movimientos y calcula los totales en el dominio.
final class MovementsReady extends MovementsState {
  const MovementsReady(this.summary, {this.isSaving = false});

  final WalletSummary summary;

  /// Reto 2: hay un alta en curso. La lista sigue visible y la interfaz
  /// muestra un indicador de guardado en lugar de una pantalla de carga.
  final bool isSaving;

  /// Copia inmutable con cambios: el estado nunca se modifica en sitio.
  MovementsReady copyWith({WalletSummary? summary, bool? isSaving}) {
    return MovementsReady(
      summary ?? this.summary,
      isSaving: isSaving ?? this.isSaving,
    );
  }

  /// `isSaving` forma parte de la igualdad: Ready(guardando) y Ready(listo)
  /// con el mismo resumen son estados distintos y ambos se emiten.
  @override
  List<Object?> get props => [summary, isSaving];
}

/// La última operación falló; [message] es apto para mostrarse al usuario.
///
/// Reto 3: [summary] guarda el último resumen conocido. Es `null` cuando falla
/// la carga inicial (no hay nada que mostrar → vista de error) y tiene valor
/// cuando falla un alta, baja o edición (la lista sigue visible y el error se
/// avisa con un SnackBar).
final class MovementsFailure extends MovementsState {
  const MovementsFailure(this.message, {this.summary});

  final String message;
  final WalletSummary? summary;

  @override
  List<Object?> get props => [message, summary];
}
