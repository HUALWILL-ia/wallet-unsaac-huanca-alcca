import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

/// Detalle de un movimiento abierto con `/movement/:id`.
///
/// Lee el parámetro de ruta y busca el movimiento en el `MovementsBloc`. Si no
/// existe, muestra un estado vacío con salida en lugar de fallar.
class MovementDetailPage extends StatelessWidget {
  const MovementDetailPage({super.key, required this.id});

  /// Identificador recibido como parámetro de ruta.
  final String id;

  static Movement? _find(MovementsState state, String id) {
    final WalletSummary? summary = switch (state) {
      MovementsReady(:final summary) => summary,
      MovementsFailure(:final summary) => summary,
      _ => null,
    };
    for (final movement in summary?.movements ?? const <Movement>[]) {
      if (movement.id == id) return movement;
    }
    return null;
  }

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed(AppRoutes.homeName);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MovementsBloc>().state;
    final movement = _find(state, id);
    final loading = state is MovementsInitial || state is MovementsLoading;

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => _back(context)),
        title: const Text('Detalle del movimiento'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : movement == null
          ? _NotFound(id: id, onBack: () => _back(context))
          : _Details(movement: movement),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.movement});

  final Movement movement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = movement.isIncome ? Colors.green.shade600 : scheme.error;
    final date = movement.date;
    final day =
        '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  movement.title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${movement.isIncome ? '+' : '-'} '
                  '${MoneyFormat.soles(movement.amount)}',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.category_outlined),
                title: const Text('Categoría'),
                subtitle: Text(movement.category),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.swap_vert_rounded),
                title: const Text('Tipo'),
                subtitle: Text(movement.isIncome ? 'Ingreso' : 'Egreso'),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.event_outlined),
                title: const Text('Fecha'),
                subtitle: Text(day),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.link_rounded),
                title: const Text('Ruta'),
                subtitle: Text('Ruta: /movement/${movement.id}'),
              ),
              // Sesión 5 · Reto 3: auditoría escrita por el servidor.
              if (movement.createdAt != null) ...[
                const Divider(height: 1),
                ListTile(
                  key: const Key('movement_audit'),
                  leading: const Icon(Icons.history_rounded),
                  title: const Text('Auditoría'),
                  subtitle: Text(_auditText(movement)),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Reto 3: «Creado …, modificado … por uid».
String _auditText(Movement movement) {
  String stamp(DateTime? value) {
    if (value == null) return '—';
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    return '${formatShortDate(value)} $hour:$minute';
  }

  return 'Creado: ${stamp(movement.createdAt)}\n'
      'Modificado: ${stamp(movement.updatedAt)}\n'
      'Autor (uid): ${movement.createdBy ?? '—'}';
}

class _NotFound extends StatelessWidget {
  const _NotFound({required this.id, required this.onBack});

  final String id;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off_rounded, size: 52),
            const SizedBox(height: 12),
            const Text(
              'No encontramos este movimiento',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
            ),
            const SizedBox(height: 6),
            Text('No existe un movimiento con el identificador «$id».'),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('detail_back'),
              onPressed: onBack,
              child: const Text('Volver a la billetera'),
            ),
          ],
        ),
      ),
    );
  }
}
