import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

/// Sesión 6 · Reto 3: papelera (`/settings/papelera`).
///
/// Se **reconstruye** desde el repositorio con `loadTrash()`: son los
/// documentos con `deletedAt`, con su `id` original. «Restaurar» envía
/// `MovementRestored` al bloc; cuando el stream trae el resumen nuevo, la
/// papelera vuelve a leerse.
class TrashView extends StatefulWidget {
  const TrashView({super.key});

  @override
  State<TrashView> createState() => _TrashViewState();
}

class _TrashViewState extends State<TrashView> {
  late Future<List<Movement>> _trash;

  @override
  void initState() {
    super.initState();
    _trash = context.read<WalletRepository>().loadTrash();
  }

  void _reload() {
    final trash = context.read<WalletRepository>().loadTrash();
    setState(() {
      _trash = trash;
    });
  }

  void _restore(Movement movement) {
    context.read<MovementsBloc>().add(MovementRestored(movement.id));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Restauraste «${movement.title}».')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return BlocListener<MovementsBloc, MovementsState>(
      // Cada resumen nuevo (eliminar o restaurar) cambia la papelera.
      listenWhen: (previous, current) =>
          current is MovementsReady && previous != current,
      listener: (context, state) => _reload(),
      child: FutureBuilder<List<Movement>>(
        future: _trash,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('No se pudo leer la papelera.'));
          }
          final trash = snapshot.data;
          if (trash == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (trash.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.delete_outline_rounded,
                      size: 48,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'La papelera está vacía.',
                      key: Key('trash_empty'),
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: trash.length,
            itemBuilder: (context, index) {
              final movement = trash[index];
              final deletedAt = movement.deletedAt;
              return Card(
                key: ValueKey(movement.id),
                child: ListTile(
                  title: Text(movement.title),
                  subtitle: Text(
                    '${movement.isIncome ? '+' : '-'} '
                    '${MoneyFormat.soles(movement.amount)} · '
                    'eliminado el '
                    '${deletedAt == null ? '—' : formatShortDate(deletedAt)}',
                  ),
                  trailing: TextButton.icon(
                    key: Key('restore_${movement.id}'),
                    onPressed: () => _restore(movement),
                    icon: const Icon(Icons.restore_from_trash_outlined),
                    label: const Text('Restaurar'),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
