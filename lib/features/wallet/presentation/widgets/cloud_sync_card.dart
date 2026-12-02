import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

/// Sesión 5 · Paso 11: tarjeta que lee `watchSummary()` con un
/// `StreamBuilder`.
///
/// Muestra cuántos movimientos tiene la colección del usuario y se actualiza
/// sola cuando cambian (en Firestore, con cada `snapshot`). El `MovementsBloc`
/// sigue siendo el dueño del estado de la billetera; esta tarjeta solo
/// demuestra el flujo reactivo.
class CloudSyncCard extends StatefulWidget {
  const CloudSyncCard({super.key});

  @override
  State<CloudSyncCard> createState() => _CloudSyncCardState();
}

class _CloudSyncCardState extends State<CloudSyncCard> {
  /// El stream se crea una sola vez: si se creara en `build`, cada
  /// reconstrucción abriría una suscripción nueva.
  late final Stream<WalletSummary> _summaries;

  @override
  void initState() {
    super.initState();
    _summaries = context.read<WalletRepository>().watchSummary();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: StreamBuilder<WalletSummary>(
        stream: _summaries,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const ListTile(
              key: Key('cloud_sync_error'),
              leading: Icon(Icons.cloud_off_outlined),
              title: Text('Movimientos sincronizados'),
              subtitle: Text('No se pudieron leer los datos.'),
            );
          }
          if (!snapshot.hasData) {
            return const ListTile(
              key: Key('cloud_sync_waiting'),
              leading: SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              title: Text('Movimientos sincronizados'),
              subtitle: Text('Conectando…'),
            );
          }
          final count = snapshot.data!.movements.length;
          return ListTile(
            key: const Key('cloud_sync_ready'),
            leading: const Icon(Icons.cloud_done_outlined),
            title: const Text('Movimientos sincronizados'),
            subtitle: Text(
              '$count ${count == 1 ? 'movimiento' : 'movimientos'} · '
              'se actualiza en vivo',
            ),
          );
        },
      ),
    );
  }
}
