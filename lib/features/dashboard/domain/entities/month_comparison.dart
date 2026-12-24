import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

/// Sesión 8 · Reto 2: hacia dónde se movieron los egresos.
enum ComparisonTrend {
  /// Se gastó más que el mes anterior.
  up,

  /// Se gastó menos.
  down,

  /// Igual (incluye dos meses sin egresos).
  flat,

  /// El mes anterior no tuvo egresos: no hay base para un porcentaje.
  noBase,
}

/// Sesión 8 · Reto 2: egresos de un mes comparados con el mes anterior.
class MonthComparison extends Equatable {
  const MonthComparison({
    required this.year,
    required this.month,
    required this.current,
    required this.previous,
    required this.changePercent,
  });

  final int year;
  final int month;

  /// Egresos del mes de referencia.
  final double current;

  /// Egresos del mes anterior.
  final double previous;

  /// Variación porcentual; `null` si el mes anterior fue 0 y el actual no
  /// (dividir entre cero no tiene sentido).
  final double? changePercent;

  int get previousYear => month == 1 ? year - 1 : year;
  int get previousMonth => month == 1 ? 12 : month - 1;

  String get label => monthShortLabel(year, month);
  String get previousLabel => monthShortLabel(previousYear, previousMonth);

  ComparisonTrend get trend {
    final change = changePercent;
    if (change == null) return ComparisonTrend.noBase;
    if (change > 0) return ComparisonTrend.up;
    if (change < 0) return ComparisonTrend.down;
    return ComparisonTrend.flat;
  }

  @override
  List<Object?> get props => [year, month, current, previous, changePercent];
}

/// Sesión 8 · Reto 2: calcula la comparación en el dominio.
abstract final class MonthComparisonCalculator {
  /// Compara los egresos del mes de [reference] con los del mes anterior.
  ///
  /// Usa todo el resumen, no el filtro de tipo del panel: la comparación es
  /// siempre de egresos y por meses completos.
  static MonthComparison expenses(
    WalletSummary summary, {
    required DateTime reference,
  }) {
    final year = reference.year;
    final month = reference.month;
    final previousYear = month == 1 ? year - 1 : year;
    final previousMonth = month == 1 ? 12 : month - 1;

    var current = 0.0;
    var previous = 0.0;
    for (final movement in summary.movements) {
      if (movement.isIncome) continue;
      final date = movement.date;
      if (date.year == year && date.month == month) {
        current += movement.amount;
      } else if (date.year == previousYear && date.month == previousMonth) {
        previous += movement.amount;
      }
    }

    final double? changePercent;
    if (previous == 0) {
      // División por cero: sin base, salvo que ambos meses sean 0 (sin cambio).
      changePercent = current == 0 ? 0 : null;
    } else {
      changePercent = (current - previous) / previous * 100;
    }

    return MonthComparison(
      year: year,
      month: month,
      current: current,
      previous: previous,
      changePercent: changePercent,
    );
  }
}
