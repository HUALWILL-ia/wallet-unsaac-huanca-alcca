import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/config/api_config.dart';
import 'package:wallet_unsaac/core/config/app_env.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/core/theme/seed_colors.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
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
import 'package:wallet_unsaac/features/wallet/presentation/widgets/firebase_status_card.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_form_sheet.dart';
import 'package:wallet_unsaac/features/rates/presentation/widgets/rates_card.dart';
import 'package:wallet_unsaac/features/weather/presentation/widgets/weather_card.dart';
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
      // Sesión 6: botón de alta siempre visible.
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('new_movement_fab'),
        onPressed: () => _openMovementForm(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nueva transacción'),
      ),
      // Sesión 6: BlocConsumer = listener (SnackBar de los fallos de alta,
      // baja o edición) + builder (qué vista pintar) en un solo widget.
      body: BlocConsumer<MovementsBloc, MovementsState>(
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
        // Reto 4 (S2): si solo cambió el filtro, no se reconstruye la vista
        // completa (tarjeta de saldo, acciones); de la lista se encarga un
        // BlocSelector.
        buildWhen: (previous, current) =>
            !_onlyFilterChanged(previous, current),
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
          MovementsReady(:final summary, :final isSaving, :final isSyncing) =>
            _SummaryView(
              summary: summary,
              isSaving: isSaving,
              isSyncing: isSyncing,
              firebaseStatus: firebaseStatus,
            ),
        },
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
      previous.isSyncing == current.isSyncing &&
      (previous.filter != current.filter || previous.query != current.query);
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

/// Sesión 6: abre el formulario en una hoja modal. Sin [initial] es un alta
/// y envía `MovementAdded`; con [initial] es una edición y envía
/// `MovementUpdated` solo si hubo un cambio real. La pantalla no modifica la
/// lista ni recalcula el saldo: envía el evento y espera el estado.
Future<void> _openMovementForm(
  BuildContext context, {
  Movement? initial,
}) async {
  final result = await showModalBottomSheet<Movement>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => MovementFormSheet(initial: initial),
  );
  if (result == null || result == initial || !context.mounted) return;
  final bloc = context.read<MovementsBloc>();
  bloc.add(initial == null ? MovementAdded(result) : MovementUpdated(result));
}

/// Sesión 6: una acción destructiva no se ejecuta con un solo toque. Solo si
/// el usuario confirma se envía `MovementRemoved`.
Future<void> _confirmDelete(BuildContext context, Movement movement) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: const Icon(Icons.delete_outline_rounded),
      title: const Text('¿Eliminar movimiento?'),
      content: Text(
        '«${movement.title}» dejará de aparecer en tu billetera y en el '
        'saldo. Quedará en la papelera.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const Key('confirm_delete'),
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Eliminar'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  context.read<MovementsBloc>().add(MovementRemoved(movement.id));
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
    this.isSyncing = false,
  });

  final WalletSummary summary;
  final FirebaseStatus firebaseStatus;

  /// Reto 2: muestra «Guardando…» sin ocultar la lista.
  final bool isSaving;

  /// Sesión 6 · Reto 1: hay una edición optimista sin confirmar.
  final bool isSyncing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Reto 2: la lista escucha al PrivacyCubit; los datos del resumen
    // no cambian, solo cómo se muestran.
    return BlocBuilder<PrivacyCubit, PrivacyState>(
      builder: (context, privacy) => ListView(
        // Sesión 6: espacio inferior para que el botón flotante no tape la
        // última fila.
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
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
            // Sesión 10 · H6: el mes sale de la fecha del dispositivo.
            'Este es el resumen de tus finanzas en '
            '${formatMonthYear(DateTime.now())}.',
            style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          // Sesión 6: BlocSelector — la tarjeta solo se reconstruye cuando
          // cambia el resumen, no por «Guardando…» ni por el filtro.
          BlocSelector<MovementsBloc, MovementsState, WalletSummary>(
            selector: (state) => switch (state) {
              MovementsReady(summary: final current) => current,
              MovementsFailure(summary: final WalletSummary current) =>
                current,
              _ => summary,
            },
            builder: (context, current) => BalanceCard(
              summary: current,
              hideBalance: privacy.hidden,
              onToggleVisibility: () => context.read<PrivacyCubit>().toggle(),
            ),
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
          else if (isSyncing)
            const _SavingIndicator(
              key: Key('syncing_indicator'),
              label: 'Sincronizando cambios…',
            )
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
          // Sesión 7: segunda fuente (Open-Meteo). Si falla, el saldo y los
          // movimientos de Firestore siguen funcionando.
          const WeatherCard(),
          const SizedBox(height: 12),
          // Reto 1: segunda fuente REST independiente.
          // Reto 3: indica si se usa el servicio autenticado.
          RatesCard(
            sourceLabel: ApiConfig.hasExchangeRateKey
                ? 'Rates By Exchange Rate API · con clave'
                : 'Rates By Exchange Rate API',
          ),
          const SizedBox(height: 12),
          FirebaseStatusCard(status: firebaseStatus),
          const SizedBox(height: 16),
          Center(
            child: Text(
              // H7: la versión sale de la compilación y el origen de los
              // datos depende de Firebase (antes decía siempre «demostración»).
              '${firebaseStatus.isReady ? 'Datos en Firestore' : 'Datos de demostración'}'
              ' · Wallet UNSAAC ${AppEnv.version}',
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

/// Sesión 6 · Reto 2: buscador + `ChoiceChip` por tipo. `BlocSelector`
/// reconstruye los chips solo cuando cambia el filtro, no cuando cambia el
/// saldo o se guarda un movimiento.
class _FilterBar extends StatelessWidget {
  const _FilterBar();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SearchField(),
        const SizedBox(height: 8),
        BlocSelector<MovementsBloc, MovementsState, MovementFilter>(
          selector: (state) => switch (state) {
            MovementsReady(:final filter) => filter,
            _ => MovementFilter.all,
          },
          builder: (context, filter) => Wrap(
            spacing: 8,
            children: [
              for (final option in MovementFilter.values)
                ChoiceChip(
                  key: Key('filter_${option.name}'),
                  label: Text(switch (option) {
                    MovementFilter.all => 'Todos',
                    MovementFilter.income => 'Ingresos',
                    MovementFilter.expense => 'Egresos',
                  }),
                  tooltip: switch (option) {
                    MovementFilter.all => 'Mostrar todos los movimientos',
                    MovementFilter.income => 'Mostrar solo ingresos',
                    MovementFilter.expense => 'Mostrar solo egresos',
                  },
                  selected: filter == option,
                  onSelected: (_) => context.read<MovementsBloc>().add(
                    MovementsFilterChanged(option),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Reto 2 (S6): campo de búsqueda. Guarda su propio controlador para no
/// perder el cursor al reconstruirse; si el bloc limpia la búsqueda
/// («Limpiar filtros» o un error), el campo se sincroniza.
class _SearchField extends StatefulWidget {
  const _SearchField();

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  late final TextEditingController _controller = TextEditingController(
    text: _queryOf(context.read<MovementsBloc>().state),
  );

  static String _queryOf(MovementsState state) => switch (state) {
    MovementsReady(:final query) => query,
    _ => '',
  };

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _changed(String value) {
    setState(() {}); // muestra u oculta el botón de borrar
    context.read<MovementsBloc>().add(MovementsSearchChanged(value));
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<MovementsBloc, MovementsState>(
      listenWhen: (previous, current) =>
          _queryOf(previous) != _queryOf(current),
      listener: (context, state) {
        final query = _queryOf(state);
        if (_controller.text != query) {
          setState(() => _controller.text = query);
        }
      },
      child: TextField(
        key: const Key('movement_search'),
        controller: _controller,
        onChanged: _changed,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Buscar por título o categoría',
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: _controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Borrar búsqueda',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () {
                    _controller.clear();
                    _changed('');
                  },
                ),
          border: const OutlineInputBorder(),
          isDense: true,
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
        // Reto 2 (S6): sin coincidencias no es el estado vacío de la
        // billetera (ese se muestra arriba, sin buscador): se explica y se
        // ofrece limpiar.
        if (movements.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Column(
              children: [
                const Text(
                  'No hay movimientos que coincidan con la búsqueda o el '
                  'filtro.',
                  key: Key('no_matches'),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  key: const Key('clear_filters'),
                  onPressed: () => context.read<MovementsBloc>()
                    ..add(const MovementsFilterChanged(MovementFilter.all))
                    ..add(const MovementsSearchChanged('')),
                  icon: const Icon(Icons.filter_alt_off_outlined),
                  label: const Text('Limpiar filtros'),
                ),
              ],
            ),
          );
        }
        // Sesión 6: ListView.builder construye solo las filas visibles.
        // Va dentro del ListView de la pantalla, por eso shrinkWrap y sin
        // scroll propio. ValueKey(id) mantiene cada fila asociada a su
        // movimiento al eliminar o reordenar.
        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: movements.length,
          itemBuilder: (context, index) {
            final movement = movements[index];
            return Padding(
              key: ValueKey(movement.id),
              padding: const EdgeInsets.only(bottom: 10),
              child: MovementTile(
                movement: movement,
                hideAmount: hideAmount,
                onEdit: () => _openMovementForm(context, initial: movement),
                // Sesión 4: el detalle se abre con la ruta nombrada y el id
                // como parámetro de ruta.
                onTap: () => context.pushNamed(
                  AppRoutes.movementDetailName,
                  pathParameters: {'id': movement.id},
                ),
                onDelete: () => _confirmDelete(context, movement),
              ),
            );
          },
        );
      },
    );
  }
}

/// Reto 2: indicador lineal de guardado. `liveRegion` hace que TalkBack
/// anuncie «Guardando…» sin que el usuario tenga que buscarlo.
class _SavingIndicator extends StatelessWidget {
  const _SavingIndicator({super.key, this.label = 'Guardando…'});

  /// Sesión 6 · Reto 1: el mismo indicador sirve para «Sincronizando…».
  final String label;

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
              label,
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
            const SizedBox(height: 4),
            Text(
              'Registra tu primer ingreso o gasto para ver tu saldo.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            // Sesión 6: el estado vacío no es un error: ofrece la acción.
            FilledButton.icon(
              key: const Key('empty_add'),
              onPressed: () => _openMovementForm(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Registrar movimiento'),
            ),
          ],
        ),
      ),
    );
  }
}
