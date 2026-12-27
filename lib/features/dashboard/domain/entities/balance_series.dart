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
    // Sesión 9 · Reto 2: la clave del día es un entero aaaammdd. Antes se
    // creaba un `DateTime(año, mes, día)` por cada movimiento; construir una
    // fecha local consulta la zona horaria y el benchmark mostró ~100 ms con
    // 10 000 movimientos. Ahora solo se crea un `DateTime` por día distinto.
    final netByDay = <int, double>{};
    for (final movement in movements) {
      final date = movement.date;
      final key = date.year * 10000 + date.month * 100 + date.day;
      netByDay.update(
        key,
        (value) => value + movement.signedAmount,
        ifAbsent: () => movement.signedAmount,
      );
    }

    final keys = netByDay.keys.toList()..sort();
    var running = 0.0;
    final series = <DailyBalance>[];
    for (final key in keys) {
      final net = netByDay[key]!;
      running += net;
      series.add(
        DailyBalance(
          day: DateTime(key ~/ 10000, (key ~/ 100) % 100, key % 100),
          net: net,
          balance: running,
        ),
      );
    }
    return List.unmodifiable(series);
  }
}
