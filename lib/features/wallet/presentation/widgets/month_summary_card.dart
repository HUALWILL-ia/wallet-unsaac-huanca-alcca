import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/month_range.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

/// Sesión 5 · Reto 1: resumen en vivo del mes actual con `watchMonth`.
///
/// Junto a `CloudSyncCard` (todos los movimientos) muestra que la consulta
/// por rango no cuenta los movimientos de otros meses.
class MonthSummaryCard extends StatefulWidget {
  const MonthSummaryCard({super.key, this.month});

  /// Mes a mostrar; si es nulo, el mes actual.
  final DateTime? month;

  @override
  State<MonthSummaryCard> createState() => _MonthSummaryCardState();
}

class _MonthSummaryCardState extends State<MonthSummaryCard> {
  late final DateTime _month;
  late final Stream<WalletSummary> _summaries;

  @override
  void initState() {
    super.initState();
    _month = widget.month ?? DateTime.now();
    _summaries = context.read<WalletRepository>().watchMonth(_month);
  }

  @override
  Widget build(BuildContext context) {
    final title = 'Este mes · ${monthLabel(_month)}';
    return Card(
      child: StreamBuilder<WalletSummary>(
        stream: _summaries,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ListTile(
              key: const Key('month_summary_error'),
              leading: const Icon(Icons.event_busy_outlined),
              title: Text(title),
              subtitle: const Text('No se pudo leer el mes.'),
            );
          }
          final summary = snapshot.data;
          if (summary == null) {
            return ListTile(
              key: const Key('month_summary_waiting'),
              leading: const Icon(Icons.calendar_month_outlined),
              title: Text(title),
              subtitle: const Text('Consultando…'),
            );
          }
          final count = summary.movements.length;
          return ListTile(
            key: const Key('month_summary_ready'),
            leading: const Icon(Icons.calendar_month_outlined),
            title: Text(title),
            subtitle: Text(
              '$count ${count == 1 ? 'movimiento' : 'movimientos'} · '
              'saldo del mes ${MoneyFormat.soles(summary.balance)}',
            ),
          );
        },
      ),
    );
  }
}
