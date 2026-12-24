import 'package:flutter/material.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/month_comparison.dart';

/// Sesión 8 · Reto 2: egresos del mes frente al mes anterior, con flecha y
/// porcentaje. En egresos, subir es una mala noticia: la flecha hacia arriba
/// usa el color de error.
class MonthComparisonCard extends StatelessWidget {
  const MonthComparisonCard({super.key, required this.comparison});

  final MonthComparison comparison;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final change = comparison.changePercent;

    final (IconData icon, Color color, String headline) =
        switch (comparison.trend) {
          ComparisonTrend.up => (
            Icons.arrow_upward_rounded,
            scheme.error,
            '+${change!.toStringAsFixed(1)} %',
          ),
          ComparisonTrend.down => (
            Icons.arrow_downward_rounded,
            scheme.primary,
            '${change!.toStringAsFixed(1)} %',
          ),
          ComparisonTrend.flat => (
            Icons.arrow_forward_rounded,
            scheme.onSurfaceVariant,
            '0.0 %',
          ),
          ComparisonTrend.noBase => (
            Icons.fiber_new_rounded,
            scheme.onSurfaceVariant,
            'Sin base',
          ),
        };

    final detail = switch (comparison.trend) {
      ComparisonTrend.noBase =>
        'Sin egresos en ${comparison.previousLabel}: no hay porcentaje que '
            'calcular.',
      ComparisonTrend.flat when comparison.current == 0 =>
        'Sin egresos en ${comparison.label} ni en ${comparison.previousLabel}.',
      _ =>
        '${MoneyFormat.soles(comparison.current)} en ${comparison.label} vs '
            '${MoneyFormat.soles(comparison.previous)} en '
            '${comparison.previousLabel}.',
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.14),
              child: Icon(icon, color: color, key: const Key('comparison_icon')),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Egresos vs mes anterior',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    key: const Key('comparison_detail'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              headline,
              key: const Key('comparison_percent'),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
