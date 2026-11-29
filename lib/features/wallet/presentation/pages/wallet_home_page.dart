import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/core/theme/seed_colors.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_state.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movement_filter.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubit/privacy_cubit.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubit/privacy_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/balance_card.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/edit_movement_dialog.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/firebase_status_card.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_tile.dart';

/// Pantalla principal de Wallet UNSAAC.
///
/// Sesión 2: la pantalla no contiene lógica de negocio ni llama al
/// repositorio. Pinta el estado del `MovementsBloc` con un `switch`
/// exhaustivo y traduce cada acción del usuario en un evento.
class WalletHomePage extends StatelessWidget {
  const WalletHomePage({super.key, required this.firebaseStatus});

  final FirebaseStatus firebaseStatus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Row(
          children: [
            Icon(
              Icons.account_balance_wallet_rounded,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 8),
            const Text(
              'Wallet UNSAAC',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Cambiar color del tema',
            icon: const Icon(Icons.palette_outlined),
            onPressed: () => _showSeedColorPicker(context),
          ),
          const _ThemeModeButton(),
          const _ProfileAvatar(),
          PopupMenuButton<String>(
            tooltip: 'Más opciones',
            onSelected: (value) => switch (value) {
              'clear' => _confirmClear(context),
              'logout' => _confirmLogout(context),
              'name' => _editDisplayName(context),
              _ => null,
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'clear',
                child: ListTile(
                  leading: Icon(Icons.delete_sweep_outlined),
                  title: Text('Vaciar historial'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: 'name',
                child: ListTile(
                  leading: Icon(Icons.badge_outlined),
                  title: Text('Cambiar nombre'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: 'logout',
                child: ListTile(
                  leading: Icon(Icons.logout_rounded),
                  title: Text('Cerrar sesión'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
      // Reto 3: el listener avisa los fallos de alta, baja o edición con un
      // SnackBar; el builder decide qué vista pintar.
      body: BlocListener<MovementsBloc, MovementsState>(
        listenWhen: (previous, current) =>
            current is MovementsFailure &&
            current.summary != null &&
            previous != current,
        listener: (context, state) {
          final failure = state as MovementsFailure;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(failure.message),
                action: SnackBarAction(
                  label: 'Reintentar',
                  onPressed: () => context.read<MovementsBloc>().add(
                    const MovementsStarted(),
                  ),
                ),
              ),
            );
        },
        child: BlocBuilder<MovementsBloc, MovementsState>(
          // Reto 4: si solo cambió el filtro, no se reconstruye la vista
          // completa (tarjeta de saldo, acciones); de la lista se encarga
          // un BlocSelector.
          buildWhen: (previous, current) => !_onlyFilterChanged(
            previous,
            current,
          ),
          builder: (context, state) => switch (state) {
            MovementsInitial() || MovementsLoading() => const _LoadingView(),
            // Fallo de alta, baja o edición: la lista no se pierde.
            MovementsFailure(summary: final WalletSummary summary) =>
              _SummaryView(summary: summary, firebaseStatus: firebaseStatus),
            // Fallo de la carga inicial: no hay lista que mostrar.
            MovementsFailure(:final message) => _ErrorView(
              message: message,
              onRetry: () =>
                  context.read<MovementsBloc>().add(const MovementsStarted()),
            ),
            MovementsReady(:final summary, :final isSaving) => _SummaryView(
              summary: summary,
              isSaving: isSaving,
              firebaseStatus: firebaseStatus,
            ),
          },
        ),
      ),
    );
  }
}

/// Reto 4: `true` si entre dos estados Ready solo cambió el filtro.
bool _onlyFilterChanged(MovementsState previous, MovementsState current) {
  return previous is MovementsReady &&
      current is MovementsReady &&
      previous.summary == current.summary &&
      previous.isSaving == current.isSaving &&
      previous.filter != current.filter;
}

/// Sesión 3 · Reto 2: pide el nombre y envía `AuthDisplayNameChanged`.
Future<void> _editDisplayName(BuildContext context) async {
  final current = switch (context.read<AuthBloc>().state) {
    AuthAuthenticated(:final user) => user.displayName ?? '',
    _ => '',
  };
  final name = await showDialog<String>(
    context: context,
    builder: (_) => _DisplayNameDialog(initialName: current),
  );
  if (name == null || !context.mounted) return;
  context.read<AuthBloc>().add(AuthDisplayNameChanged(name));
}

/// Sesión 3: pide confirmación y envía `AuthLogoutRequested`. El guardián del
/// enrutador (Sesión 4) lleva al acceso cuando el bloc emite
/// `AuthUnauthenticated`.
Future<void> _confirmLogout(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('¿Cerrar sesión?'),
      content: const Text('Tendrás que volver a ingresar tu correo y contraseña.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Cerrar sesión'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  context.read<AuthBloc>().add(const AuthLogoutRequested());
}

/// Pide confirmación antes de vaciar el historial.
///
/// Después del `await` se comprueba `context.mounted`: si el usuario navegó
/// mientras el diálogo estaba abierto, el contexto ya no es válido.
Future<void> _confirmClear(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('¿Vaciar historial?'),
      content: const Text(
        'Se eliminarán todos los movimientos de la demostración.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Vaciar'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  context.read<MovementsBloc>().add(const MovementsCleared());
}

/// Reto 1: abre el formulario y, si el usuario guarda un cambio real, envía
/// `MovementUpdated`. La pantalla no recalcula el saldo: lo hace el dominio.
Future<void> _editMovement(BuildContext context, Movement movement) async {
  final edited = await showDialog<Movement>(
    context: context,
    builder: (_) => EditMovementDialog(movement: movement),
  );
  if (edited == null || edited == movement || !context.mounted) return;
  context.read<MovementsBloc>().add(MovementUpdated(edited));
}

/// Construye un movimiento de demostración y lo envía como evento.
///
/// El identificador usa los microsegundos actuales para que dos altas no
/// compartan `id`; en un producto real lo generaría el backend o un UUID.
void _addDemoMovement(BuildContext context, MovementType type) {
  final isIncome = type == MovementType.income;
  final movement = Movement(
    id: 'tx-${DateTime.now().microsecondsSinceEpoch}',
    title: isIncome ? 'Ingreso de demostración' : 'Gasto de demostración',
    category: 'Demostración',
    amount: isIncome ? 50 : 25,
    type: type,
    date: DateTime.now(),
  );
  context.read<MovementsBloc>().add(MovementAdded(movement));
}

/// Reto 4: hoja inferior con los colores semilla disponibles.
void _showSeedColorPicker(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Color del tema',
            style: Theme.of(sheetContext).textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              for (final option in kSeedColorOptions)
                _SeedColorSwatch(option: option),
            ],
          ),
        ],
      ),
    ),
  );
}

/// Círculo de un color semilla. Solo el indicador de selección se reconstruye
/// gracias a `BlocSelector`: cambiar el modo claro/oscuro no lo afecta.
class _SeedColorSwatch extends StatelessWidget {
  const _SeedColorSwatch({required this.option});

  final SeedColorOption option;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<ThemeCubit, ThemeState, bool>(
      selector: (state) => state.seedColor == option.color,
      builder: (context, selected) {
        final borderColor = selected
            ? Theme.of(context).colorScheme.onSurface
            : Colors.transparent;
        return Tooltip(
          message: option.name,
          child: Semantics(
            button: true,
            selected: selected,
            label: 'Color ${option.name}',
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () =>
                  context.read<ThemeCubit>().setSeedColor(option.color),
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: option.color,
                  shape: BoxShape.circle,
                  border: Border.all(color: borderColor, width: 3),
                ),
                child: selected
                    ? const Icon(Icons.check_rounded, color: Colors.white)
                    : null,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Contenido del estado de éxito: saldo, acciones y movimientos.
class _SummaryView extends StatelessWidget {
  const _SummaryView({
    required this.summary,
    required this.firebaseStatus,
    this.isSaving = false,
  });

  final WalletSummary summary;
  final FirebaseStatus firebaseStatus;

  /// Reto 2: muestra «Guardando…» sin ocultar la lista.
  final bool isSaving;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Reto 2: la lista escucha al PrivacyCubit; los datos del resumen
    // no cambian, solo cómo se muestran.
    return BlocBuilder<PrivacyCubit, PrivacyState>(
      builder: (context, privacy) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          // Reto 2: saludo con el nombre del usuario autenticado.
          BlocSelector<AuthBloc, AuthState, String>(
            selector: (state) => switch (state) {
              AuthAuthenticated(:final user) => user.visibleName,
              _ => 'estudiante UNSAAC',
            },
            builder: (context, name) => Text(
              'Hola, $name',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Este es el resumen de tus finanzas en noviembre de 2026.',
            style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          BalanceCard(
            summary: summary,
            hideBalance: privacy.hidden,
            onToggleVisibility: () => context.read<PrivacyCubit>().toggle(),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: isSaving
                      ? null
                      : () => _addDemoMovement(context, MovementType.income),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Ingreso'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isSaving
                      ? null
                      : () => _addDemoMovement(context, MovementType.expense),
                  icon: const Icon(Icons.remove_rounded),
                  label: const Text('Egreso'),
                ),
              ),
            ],
          ),
          if (isSaving)
            const _SavingIndicator()
          else
            const SizedBox(height: 28),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Últimos movimientos',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${summary.movements.length} registros',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (summary.isEmpty)
            const _EmptyMovements()
          else ...[
            const _FilterBar(),
            const SizedBox(height: 12),
            _MovementList(hideAmount: privacy.hidden),
          ],
          const SizedBox(height: 12),
          FirebaseStatusCard(status: firebaseStatus),
          const SizedBox(height: 16),
          Center(
            child: Text(
              'Datos de demostración · Wallet UNSAAC 1.0.0',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Reto 4: selector de filtro. `BlocSelector` lo reconstruye solo cuando
/// cambia el filtro, no cuando cambia el saldo o se guarda un movimiento.
class _FilterBar extends StatelessWidget {
  const _FilterBar();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<MovementsBloc, MovementsState, MovementFilter>(
      selector: (state) => switch (state) {
        MovementsReady(:final filter) => filter,
        _ => MovementFilter.all,
      },
      builder: (context, filter) => SizedBox(
        width: double.infinity,
        child: SegmentedButton<MovementFilter>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(
              value: MovementFilter.all,
              label: Text('Todos'),
              tooltip: 'Mostrar todos los movimientos',
            ),
            ButtonSegment(
              value: MovementFilter.income,
              label: Text('Ingresos'),
              tooltip: 'Mostrar solo ingresos',
            ),
            ButtonSegment(
              value: MovementFilter.expense,
              label: Text('Egresos'),
              tooltip: 'Mostrar solo egresos',
            ),
          ],
          selected: {filter},
          onSelectionChanged: (selection) => context
              .read<MovementsBloc>()
              .add(MovementsFilterChanged(selection.first)),
        ),
      ),
    );
  }
}

/// Reto 4: lista filtrada. Selecciona `visibleMovements` del estado; la
/// tarjeta de saldo queda fuera de este selector y no se reconstruye.
class _MovementList extends StatelessWidget {
  const _MovementList({required this.hideAmount});

  final bool hideAmount;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<MovementsBloc, MovementsState, List<Movement>>(
      selector: (state) => switch (state) {
        MovementsReady ready => ready.visibleMovements,
        MovementsFailure(summary: final WalletSummary summary) =>
          summary.movements,
        _ => const <Movement>[],
      },
      builder: (context, movements) {
        if (movements.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: Text('No hay movimientos de este tipo.')),
          );
        }
        return Column(
          children: [
            for (final movement in movements) ...[
              MovementTile(
                movement: movement,
                hideAmount: hideAmount,
                onEdit: () => _editMovement(context, movement),
                // Sesión 4: el detalle se abre con la ruta nombrada y el id
                // como parámetro de ruta.
                onTap: () => context.pushNamed(
                  AppRoutes.movementDetailName,
                  pathParameters: {'id': movement.id},
                ),
                onDelete: () => context.read<MovementsBloc>().add(
                  MovementRemoved(movement.id),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        );
      },
    );
  }
}

/// Reto 2: indicador lineal de guardado. `liveRegion` hace que TalkBack
/// anuncie «Guardando…» sin que el usuario tenga que buscarlo.
class _SavingIndicator extends StatelessWidget {
  const _SavingIndicator();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const LinearProgressIndicator(),
            const SizedBox(height: 4),
            Text(
              'Guardando…',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(semanticsLabel: 'Cargando movimientos'),
          SizedBox(height: 16),
          Text('Cargando tus movimientos...'),
        ],
      ),
    );
  }
}

/// Sesión 3 · Reto 2: avatar con la inicial del nombre en la barra.
class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return BlocSelector<AuthBloc, AuthState, AuthUserView?>(
      selector: (state) => switch (state) {
        AuthAuthenticated(:final user) => (
          name: user.visibleName,
          initial: user.initial,
        ),
        _ => null,
      },
      builder: (context, view) {
        if (view == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Tooltip(
            message: 'Sesión de ${view.name}',
            child: CircleAvatar(
              radius: 15,
              backgroundColor: scheme.primaryContainer,
              child: Text(
                view.initial,
                style: TextStyle(
                  color: scheme.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Datos mínimos que el avatar necesita del usuario.
typedef AuthUserView = ({String name, String initial});

/// Sesión 3 · Reto 2: diálogo para escribir el nombre para mostrar.
class _DisplayNameDialog extends StatefulWidget {
  const _DisplayNameDialog({required this.initialName});

  final String initialName;

  @override
  State<_DisplayNameDialog> createState() => _DisplayNameDialogState();
}

class _DisplayNameDialogState extends State<_DisplayNameDialog> {
  late final TextEditingController _name = TextEditingController(
    text: widget.initialName,
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nombre para mostrar'),
      content: TextField(
        key: const Key('display_name_field'),
        controller: _name,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(labelText: 'Tu nombre'),
        onSubmitted: (value) => Navigator.pop(context, value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const Key('display_name_save'),
          onPressed: () => Navigator.pop(context, _name.text),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

/// Botón del tema (Reto 1). El icono y el tooltip reflejan el modo actual y
/// anuncian el siguiente del ciclo claro → oscuro → sistema → claro.
class _ThemeModeButton extends StatelessWidget {
  const _ThemeModeButton();

  static String _label(ThemeMode mode) => switch (mode) {
    ThemeMode.light => 'claro',
    ThemeMode.dark => 'oscuro',
    ThemeMode.system => 'del sistema',
  };

  static IconData _icon(ThemeMode mode) => switch (mode) {
    ThemeMode.light => Icons.light_mode_outlined,
    ThemeMode.dark => Icons.dark_mode_outlined,
    ThemeMode.system => Icons.brightness_auto_outlined,
  };

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeState>(
      builder: (context, state) {
        return IconButton(
          tooltip:
              'Tema ${_label(state.mode)}. '
              'Cambiar a tema ${_label(state.nextMode)}',
          icon: Icon(_icon(state.mode)),
          onPressed: () => context.read<ThemeCubit>().toggle(),
        );
      },
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 56, color: scheme.error),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Revisa la conexión y vuelve a intentarlo.',
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyMovements extends StatelessWidget {
  const _EmptyMovements();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 40,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            const Text('Todavía no registraste movimientos.'),
          ],
        ),
      ),
    );
  }
}
