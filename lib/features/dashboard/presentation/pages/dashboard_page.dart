import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/dashboard/domain/category_csv.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/balance_series.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/month_comparison.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/widgets/balance_line_chart.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/widgets/dashboard_empty_chart.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/widgets/month_comparison_card.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

/// Sesión 8: panel con indicadores, gráfico circular por categoría y barras
/// por mes.
///
/// Observa el mismo `MovementsBloc` de la billetera: no crea una segunda
/// fuente de datos. El cálculo vive en `DashboardCalculator`; aquí solo se
/// pinta.
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key, this.clock});

  /// Reto 2: fecha actual inyectable para probar la comparación mensual.
  final DateTime Function()? clock;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  DashboardFilter _filter = const DashboardFilter();

  // Paso 12: memoria del último cálculo. Si el resumen y el filtro no
  // cambiaron (por ejemplo, solo cambió `isSaving`), no se recalcula.
  WalletSummary? _lastSummary;
  DashboardFilter? _lastFilter;
  DashboardData? _lastData;
  List<DailyBalance> _lastSeries = const [];
  MonthComparison? _lastComparison;

  /// Reto 2: mes de referencia. Con un rango, el mes del «hasta»; sin
  /// rango, el mes actual.
  DateTime get _referenceMonth =>
      _filter.to ?? (widget.clock ?? DateTime.now)();

  DashboardData _dataFor(WalletSummary summary) {
    final cached = _lastData;
    if (cached != null &&
        identical(summary, _lastSummary) &&
        _filter == _lastFilter) {
      return cached;
    }
    final data = DashboardCalculator.build(
      summary,
      type: _filter.type,
      from: _filter.from,
      to: _filter.to,
    );
    // Reto 1: la línea usa los mismos movimientos filtrados.
    _lastSeries = BalanceSeriesCalculator.build(
      DashboardCalculator.applyFilter(
        summary,
        type: _filter.type,
        from: _filter.from,
        to: _filter.to,
      ),
    );
    _lastComparison = MonthComparisonCalculator.expenses(
      summary,
      reference: _referenceMonth,
    );
    _lastSummary = summary;
    _lastFilter = _filter;
    _lastData = data;
    return data;
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: _filter.from != null && _filter.to != null
          ? DateTimeRange(start: _filter.from!, end: _filter.to!)
          : DateTimeRange(start: DateTime(now.year, now.month), end: now),
    );
    if (range == null || !mounted) return;
    setState(() {
      _filter = _filter.copyWith(
        from: DateTime(range.start.year, range.start.month, range.start.day),
        // Fin del día: un movimiento del último día elegido sí entra.
        to: DateTime(range.end.year, range.end.month, range.end.day, 23, 59, 59),
      );
    });
  }

  /// Resumen a mostrar: el de `Ready` o el último conocido de un `Failure`
  /// de escritura (la billetera sigue visible y el panel también).
  static WalletSummary? _summaryOf(MovementsState state) => switch (state) {
    MovementsReady(:final summary) => summary,
    MovementsFailure(:final summary) => summary,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Panel',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: BlocBuilder<MovementsBloc, MovementsState>(
        // Paso 12: solo reconstruye si cambia el resumen o el tipo de estado.
        buildWhen: (previous, current) =>
            previous.runtimeType != current.runtimeType ||
            _summaryOf(previous) != _summaryOf(current),
        builder: (context, state) {
          final summary = _summaryOf(state);
          if (summary != null) {
            final data = _dataFor(summary);
            return _DashboardView(
              data: data,
              series: _lastSeries,
              comparison: _lastComparison!,
              filter: _filter,
              onFilterChanged: (filter) => setState(() => _filter = filter),
              onPickRange: _pickRange,
            );
          }
          return switch (state) {
            MovementsFailure(:final message) => _DashboardError(
              message: message,
            ),
            _ => const Center(
              child: CircularProgressIndicator(key: Key('dashboard_loading')),
            ),
          };
        },
      ),
    );
  }
}

class _DashboardError extends StatelessWidget {
  const _DashboardError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 56,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              key: const Key('dashboard_error'),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () =>
                  context.read<MovementsBloc>().add(const MovementsStarted()),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardView extends StatelessWidget {
  const _DashboardView({
    required this.data,
    required this.series,
    required this.comparison,
    required this.filter,
    required this.onFilterChanged,
    required this.onPickRange,
  });

  final DashboardData data;
  final List<DailyBalance> series;
  final MonthComparison comparison;
  final DashboardFilter filter;
  final ValueChanged<DashboardFilter> onFilterChanged;
  final VoidCallback onPickRange;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Text(
          'Resumen financiero',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Indicadores y gráficas calculados en el dominio.',
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ChoiceChip(
              key: const Key('dashboard_filter_all'),
              label: const Text('Todos'),
              selected: filter.type == null,
              onSelected: (_) =>
                  onFilterChanged(filter.copyWith(clearType: true)),
            ),
            ChoiceChip(
              key: const Key('dashboard_filter_income'),
              label: const Text('Ingresos'),
              selected: filter.type == MovementType.income,
              onSelected: (_) =>
                  onFilterChanged(filter.copyWith(type: MovementType.income)),
            ),
            ChoiceChip(
              key: const Key('dashboard_filter_expense'),
              label: const Text('Egresos'),
              selected: filter.type == MovementType.expense,
              onSelected: (_) =>
                  onFilterChanged(filter.copyWith(type: MovementType.expense)),
            ),
            OutlinedButton.icon(
              key: const Key('dashboard_date_range'),
              onPressed: onPickRange,
              icon: const Icon(Icons.date_range_outlined, size: 18),
              label: Text(
                filter.from == null || filter.to == null
                    ? 'Todo el período'
                    : '${formatShortDate(filter.from!)} – '
                          '${formatShortDate(filter.to!)}',
              ),
            ),
            if (filter.from != null)
              TextButton(
                key: const Key('dashboard_clear_range'),
                onPressed: () =>
                    onFilterChanged(filter.copyWith(clearRange: true)),
                child: const Text('Quitar fechas'),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          '${data.movementCount} '
          '${data.movementCount == 1 ? 'movimiento' : 'movimientos'} '
          'en el período seleccionado',
          key: const Key('dashboard_count'),
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _SummaryTile(
                label: 'Ingresos',
                value: MoneyFormat.soles(data.income),
                color: incomeColor(theme),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SummaryTile(
                label: 'Egresos',
                value: MoneyFormat.soles(data.expenses),
                color: scheme.error,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SummaryTile(
                label: 'Saldo',
                value: MoneyFormat.soles(data.balance),
                color: data.balance >= 0 ? scheme.primary : scheme.error,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Reto 2: egresos frente al mes anterior.
        MonthComparisonCard(comparison: comparison),
        const SizedBox(height: 16),
        // Paso 12: cada gráfica repinta aislada del resto de la lista.
        RepaintBoundary(child: _CategoryChart(data: data)),
        const SizedBox(height: 16),
        RepaintBoundary(child: _MonthlyChart(data: data)),
        const SizedBox(height: 16),
        // Reto 1: saldo acumulado por día.
        RepaintBoundary(child: BalanceLineChart(series: series)),
      ],
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryChart extends StatelessWidget {
  const _CategoryChart({required this.data});

  final DashboardData data;

  /// Reto 3: copia el CSV al portapapeles. Sin dependencias nuevas: el
  /// usuario lo pega en una hoja de cálculo, un correo o un chat.
  Future<void> _copyCsv(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    if (data.byCategory.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('No hay datos para exportar.')),
      );
      return;
    }
    await Clipboard.setData(ClipboardData(text: CategoryCsv.build(data)));
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Resumen copiado como CSV (${data.byCategory.length} categorías).',
        ),
      ),
    );
  }

  // Tonos distintos entre sí (no variaciones del mismo granate), para que
  // sectores vecinos se distingan también en el tema oscuro.
  static const _palette = [
    Color(0xFFB23B4C),
    Color(0xFF3B82C4),
    Color(0xFFE6A23C),
    Color(0xFF2B8A6E),
    Color(0xFF8E6CC4),
    Color(0xFFD9774B),
    Color(0xFF7A8794),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = data.byCategory.fold<double>(
      0,
      (sum, item) => sum + item.total,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Distribución por categoría',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                // Reto 3: exportar el resumen por categoría como CSV.
                IconButton(
                  key: const Key('dashboard_export_csv'),
                  tooltip: 'Copiar resumen CSV',
                  onPressed: () => _copyCsv(context),
                  icon: const Icon(Icons.content_copy_rounded),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Participación de cada categoría en el período.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            if (data.byCategory.isEmpty)
              const DashboardEmptyChart(message: 'No hay datos para estos filtros.')
            else
              Row(
                children: [
                  SizedBox(
                    width: 150,
                    height: 150,
                    child: PieChart(
                      PieChartData(
                        sectionsSpace: 2,
                        centerSpaceRadius: 30,
                        sections: [
                          for (var i = 0; i < data.byCategory.length; i++)
                            PieChartSectionData(
                              value: data.byCategory[i].total,
                              color: _palette[i % _palette.length],
                              radius: 44,
                              // Sectores menores al 8 %: sin etiqueta para no
                              // solaparse; la leyenda muestra el monto.
                              showTitle:
                                  data.byCategory[i].total / total >= 0.08,
                              title:
                                  '${(data.byCategory[i].total / total * 100).round()}%',
                              titleStyle: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      children: [
                        for (var i = 0; i < data.byCategory.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: _palette[i % _palette.length],
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    data.byCategory[i].category,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                                Text(
                                  MoneyFormat.soles(data.byCategory[i].total),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _MonthlyChart extends StatelessWidget {
  const _MonthlyChart({required this.data});

  final DashboardData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final maxValue = data.byMonth.fold<double>(0, (max, item) {
      final current = item.income > item.expenses ? item.income : item.expenses;
      return current > max ? current : max;
    });
    // Eje desde cero y 25 % de margen para que las barras no toquen el borde.
    final maxY = maxValue == 0 ? 10.0 : maxValue * 1.25;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Ingresos y egresos por mes',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                _LegendDot(color: incomeColor(theme), label: 'Ingresos'),
                const SizedBox(width: 14),
                _LegendDot(color: scheme.error, label: 'Egresos'),
              ],
            ),
            const SizedBox(height: 12),
            if (data.byMonth.isEmpty)
              const DashboardEmptyChart(message: 'No hay datos para estos filtros.')
            else
              SizedBox(
                height: 190,
                child: BarChart(
                  BarChartData(
                    minY: 0,
                    maxY: maxY,
                    alignment: BarChartAlignment.spaceAround,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: maxY / 4,
                      getDrawingHorizontalLine: (_) => FlLine(
                        color: scheme.outlineVariant,
                        strokeWidth: 1,
                      ),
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
                          reservedSize: 42,
                          interval: maxY / 4,
                          getTitlesWidget: (value, meta) => Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: Text(
                              value.toStringAsFixed(0),
                              style: TextStyle(
                                fontSize: 9,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 24,
                          getTitlesWidget: (value, meta) {
                            final index = value.toInt();
                            if (index < 0 || index >= data.byMonth.length) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                data.byMonth[index].label,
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
                    barGroups: [
                      for (var i = 0; i < data.byMonth.length; i++)
                        BarChartGroupData(
                          x: i,
                          barsSpace: 4,
                          barRods: [
                            BarChartRodData(
                              toY: data.byMonth[i].income,
                              color: incomeColor(theme),
                              width: 10,
                              borderRadius: BorderRadius.circular(3),
                            ),
                            BarChartRodData(
                              toY: data.byMonth[i].expenses,
                              color: scheme.error,
                              width: 10,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}

/// Color de los ingresos: el mismo verde de la lista de movimientos. Así
/// ingresos y egresos no se confunden aunque la semilla del tema sea rojiza.
Color incomeColor(ThemeData theme) => theme.brightness == Brightness.dark
    ? const Color(0xFF81C784)
    : const Color(0xFF2E7D32);
