import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/balance_series.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/widgets/dashboard_empty_chart.dart';

/// Sesión 8 · Reto 1: línea del saldo acumulado por día.
///
/// Recibe la serie ya calculada; no suma ni filtra.
class BalanceLineChart extends StatelessWidget {
  const BalanceLineChart({super.key, required this.series});

  final List<DailyBalance> series;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Saldo acumulado por día',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              series.isEmpty
                  ? 'Evolución del saldo en el período.'
                  : 'Cierre del período: ${MoneyFormat.soles(series.last.balance)}',
              key: const Key('balance_line_last'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            if (series.isEmpty)
              const DashboardEmptyChart(
                message: 'No hay datos para estos filtros.',
              )
            else
              SizedBox(height: 180, child: _chart(scheme)),
          ],
        ),
      ),
    );
  }

  Widget _chart(ColorScheme scheme) {
    final values = series.map((point) => point.balance);
    // El cero siempre es visible: la línea muestra si el saldo pasa a negativo.
    final minValue = math.min(0.0, values.reduce(math.min));
    final maxValue = math.max(0.0, values.reduce(math.max));
    final span = (maxValue - minValue) == 0 ? 10.0 : maxValue - minValue;
    final minY = minValue < 0 ? minValue - span * 0.15 : 0.0;
    final maxY = maxValue + span * 0.15;
    // Pocas etiquetas en el eje X para que no se superpongan.
    final labelEvery = math.max(1, (series.length / 4).ceil());

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: math.max(1, series.length - 1).toDouble(),
        minY: minY,
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: (maxY - minY) / 4,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: scheme.outlineVariant, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 44,
              interval: (maxY - minY) / 4,
              getTitlesWidget: (value, meta) => Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Text(
                  value.toStringAsFixed(0),
                  style: TextStyle(fontSize: 9, color: scheme.onSurfaceVariant),
                ),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              interval: 1,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 ||
                    index >= series.length ||
                    value != index.toDouble() ||
                    index % labelEvery != 0) {
                  return const SizedBox.shrink();
                }
                final day = series[index].day;
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '${day.day.toString().padLeft(2, '0')}/'
                    '${day.month.toString().padLeft(2, '0')}',
                    style: TextStyle(
                      fontSize: 9,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (var i = 0; i < series.length; i++)
                FlSpot(i.toDouble(), series[i].balance),
            ],
            color: scheme.primary,
            barWidth: 3,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: scheme.primary.withValues(alpha: 0.12),
            ),
          ),
        ],
      ),
    );
  }
}
