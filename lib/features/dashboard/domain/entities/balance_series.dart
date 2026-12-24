import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

/// Sesión 8 · Reto 1: saldo acumulado al cierre de un día.
class DailyBalance extends Equatable {
  const DailyBalance({
    required this.day,
    required this.net,
    required this.balance,
  });

  /// Día sin hora (00:00).
  final DateTime day;

  /// Ingresos menos egresos de ese día.
  final double net;

  /// Saldo acumulado desde el primer día del período hasta este día.
  final double balance;

  @override
  List<Object?> get props => [day, net, balance];
}

/// Sesión 8 · Reto 1: serie del saldo acumulado por día, calculada en el
/// dominio. Recibe los movimientos ya filtrados por el panel, así la línea
/// cuenta lo mismo que los indicadores.
abstract final class BalanceSeriesCalculator {
  static List<DailyBalance> build(List<Movement> movements) {
    final netByDay = <DateTime, double>{};
    for (final movement in movements) {
      final day = DateTime(
        movement.date.year,
        movement.date.month,
        movement.date.day,
      );
      netByDay.update(
        day,
        (value) => value + movement.signedAmount,
        ifAbsent: () => movement.signedAmount,
      );
    }

    final days = netByDay.keys.toList()..sort();
    var running = 0.0;
    final series = <DailyBalance>[];
    for (final day in days) {
      final net = netByDay[day]!;
      running += net;
      series.add(DailyBalance(day: day, net: net, balance: running));
    }
    return List.unmodifiable(series);
  }
}
