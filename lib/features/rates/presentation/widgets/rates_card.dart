import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/rates/domain/entities/exchange_rate.dart';
import 'package:wallet_unsaac/features/rates/presentation/blocs/rates/rates_bloc.dart';
import 'package:wallet_unsaac/features/rates/presentation/blocs/rates/rates_event.dart';
import 'package:wallet_unsaac/features/rates/presentation/blocs/rates/rates_state.dart';

/// Sesión 7 · Reto 1: tarjeta de tipo de cambio USD → PEN.
///
/// La atribución «Rates By Exchange Rate API» es obligatoria según los
/// términos del acceso abierto.
class RatesCard extends StatelessWidget {
  const RatesCard({super.key, this.sourceLabel = 'Rates By Exchange Rate API'});

  /// Texto de origen bajo el título (el Reto 3 indica si usa clave).
  final String sourceLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: BlocBuilder<RatesBloc, RatesState>(
          builder: (context, state) {
            void request() =>
                context.read<RatesBloc>().add(const RatesRequested());
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: scheme.tertiaryContainer,
                      child: Icon(
                        Icons.currency_exchange_rounded,
                        color: scheme.onTertiaryContainer,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tipo de cambio',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            sourceLabel,
                            key: const Key('rates_source'),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                switch (state) {
                  RatesInitial() => FilledButton.tonalIcon(
                    key: const Key('rates_request'),
                    onPressed: request,
                    icon: const Icon(Icons.sync_rounded),
                    label: const Text('Consultar tipo de cambio'),
                  ),
                  RatesLoading() => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: CircularProgressIndicator(
                        key: Key('rates_loading'),
                      ),
                    ),
                  ),
                  RatesReady(:final rate) => _ReadyRate(
                    rate: rate,
                    onRefresh: request,
                  ),
                  RatesFailure(:final message) => _FailureRate(
                    message: message,
                    onRetry: () => context.read<RatesBloc>().add(
                      const RatesRetryRequested(),
                    ),
                  ),
                },
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ReadyRate extends StatelessWidget {
  const _ReadyRate({required this.rate, required this.onRefresh});

  final ExchangeRate rate;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final updated = rate.updatedAt.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '1 ${rate.base} = S/ ${rate.rate.toStringAsFixed(3)}',
                key: const Key('rates_value'),
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Actualizado ${two(updated.day)}/${two(updated.month)}/'
                '${updated.year} ${two(updated.hour)}:${two(updated.minute)}',
              ),
            ],
          ),
        ),
        IconButton(
          key: const Key('rates_refresh'),
          tooltip: 'Actualizar tipo de cambio',
          onPressed: onRefresh,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
    );
  }
}

class _FailureRate extends StatelessWidget {
  const _FailureRate({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.error_outline_rounded, color: scheme.error),
            const SizedBox(width: 8),
            Expanded(child: Text(message, key: const Key('rates_error'))),
          ],
        ),
        const SizedBox(height: 10),
        FilledButton.tonalIcon(
          key: const Key('rates_retry'),
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Reintentar'),
        ),
      ],
    );
  }
}
