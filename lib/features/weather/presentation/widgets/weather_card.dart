import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_event.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_state.dart';

/// Sesión 7: tarjeta del clima de Cusco alimentada por Open-Meteo.
///
/// La consulta se inicia con el botón «Consultar clima» para que la
/// pantalla no dependa de la red al construirse.
class WeatherCard extends StatelessWidget {
  const WeatherCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: BlocBuilder<WeatherBloc, WeatherState>(
          builder: (context, state) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: scheme.primaryContainer,
                      child: Icon(
                        Icons.cloud_outlined,
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Clima en Cusco',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Open-Meteo · datos en tiempo real',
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
                  WeatherInitial() => _InitialWeather(
                    onRefresh: () =>
                        context.read<WeatherBloc>().add(const WeatherRequested()),
                  ),
                  WeatherLoading() => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: CircularProgressIndicator(
                        key: Key('weather_loading'),
                      ),
                    ),
                  ),
                  WeatherReady ready => _ReadyWeather(
                    state: ready,
                    onRefresh: () =>
                        context.read<WeatherBloc>().add(const WeatherRequested()),
                    onRetry: () => context.read<WeatherBloc>().add(
                      const WeatherRetryRequested(),
                    ),
                  ),
                  WeatherFailure(:final message) => _FailureWeather(
                    message: message,
                    onRetry: () => context.read<WeatherBloc>().add(
                      const WeatherRetryRequested(),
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

class _InitialWeather extends StatelessWidget {
  const _InitialWeather({required this.onRefresh});

  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Consulta el clima actual de Cusco.'),
        const SizedBox(height: 10),
        FilledButton.tonalIcon(
          key: const Key('weather_request'),
          onPressed: onRefresh,
          icon: const Icon(Icons.cloud_sync_outlined),
          label: const Text('Consultar clima'),
        ),
      ],
    );
  }
}

class _ReadyWeather extends StatelessWidget {
  const _ReadyWeather({
    required this.state,
    required this.onRefresh,
    required this.onRetry,
  });

  final WeatherReady state;
  final VoidCallback onRefresh;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final staleSince = state.staleSince;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Reto 2: marca visible para distinguir dato actual de caché.
        Align(
          alignment: Alignment.centerLeft,
          child: staleSince == null
              ? Chip(
                  key: const Key('weather_fresh'),
                  avatar: Icon(
                    Icons.wifi_rounded,
                    size: 16,
                    color: scheme.primary,
                  ),
                  label: const Text('Actual'),
                  visualDensity: VisualDensity.compact,
                )
              : Chip(
                  key: const Key('weather_stale'),
                  avatar: Icon(
                    Icons.history_rounded,
                    size: 16,
                    color: scheme.onErrorContainer,
                  ),
                  label: const Text('Desactualizado'),
                  backgroundColor: scheme.errorContainer,
                  labelStyle: TextStyle(color: scheme.onErrorContainer),
                  visualDensity: VisualDensity.compact,
                ),
        ),
        const SizedBox(height: 8),
        _WeatherValues(weather: state.weather, onRefresh: onRefresh),
        if (staleSince != null) ...[
          const SizedBox(height: 8),
          Text(
            'Último dato guardado el ${_format(staleSince)}. '
            '${state.notice ?? ''}',
            key: const Key('weather_stale_notice'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            key: const Key('weather_retry'),
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Reintentar'),
          ),
        ],
      ],
    );
  }

  static String _format(DateTime date) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(date.day)}/${two(date.month)}/${date.year} '
        '${two(date.hour)}:${two(date.minute)}';
  }
}

class _WeatherValues extends StatelessWidget {
  const _WeatherValues({required this.weather, required this.onRefresh});

  final Weather weather;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${weather.temperatureC.toStringAsFixed(1)} °C',
                key: const Key('weather_temperature'),
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${weather.condition} · viento '
                '${weather.windSpeedKmh.toStringAsFixed(1)} km/h',
              ),
            ],
          ),
        ),
        IconButton(
          key: const Key('weather_refresh'),
          tooltip: 'Actualizar clima',
          onPressed: onRefresh,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
    );
  }
}

class _FailureWeather extends StatelessWidget {
  const _FailureWeather({required this.message, required this.onRetry});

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
            Icon(Icons.cloud_off_rounded, color: scheme.error),
            const SizedBox(width: 8),
            Expanded(child: Text(message, key: const Key('weather_error'))),
          ],
        ),
        const SizedBox(height: 10),
        FilledButton.tonalIcon(
          key: const Key('weather_retry'),
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Reintentar'),
        ),
      ],
    );
  }
}
