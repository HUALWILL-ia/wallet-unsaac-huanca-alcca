import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';

/// Página que se muestra cuando ninguna ruta coincide.
///
/// Explica el problema y ofrece salidas. No muestra trazas internas: el
/// detalle técnico solo se usa para depurar.
class RouteErrorPage extends StatelessWidget {
  const RouteErrorPage({super.key, required this.error});

  /// Descripción técnica del error (no se muestra al usuario).
  final String error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Wallet UNSAAC')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.explore_off_outlined, size: 56, color: scheme.error),
              const SizedBox(height: 16),
              Text(
                'No pudimos abrir esta pantalla',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'La dirección no existe o ya no está disponible.',
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                key: const Key('route_error_home'),
                onPressed: () => context.goNamed(AppRoutes.homeName),
                icon: const Icon(Icons.home_outlined),
                label: const Text('Ir al inicio'),
              ),
              const SizedBox(height: 8),
              TextButton(
                key: const Key('route_error_login'),
                onPressed: () => context.goNamed(AppRoutes.loginName),
                child: const Text('Ir al acceso'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
