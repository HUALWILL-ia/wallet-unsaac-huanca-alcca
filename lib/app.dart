import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/config/api_config.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/router/app_router.dart';
import 'package:wallet_unsaac/core/theme/app_theme.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/core/theme/theme_state.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/firebase_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/in_memory_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/firestore_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubit/privacy_cubit.dart';
import 'package:wallet_unsaac/features/rates/data/repositories/authenticated_exchange_rate_repository.dart';
import 'package:wallet_unsaac/features/rates/data/repositories/exchange_rate_repository.dart';
import 'package:wallet_unsaac/features/rates/domain/repositories/rates_repository.dart';
import 'package:wallet_unsaac/features/rates/presentation/blocs/rates/rates_bloc.dart';
import 'package:wallet_unsaac/features/weather/data/repositories/open_meteo_weather_repository.dart';
import 'package:wallet_unsaac/features/weather/data/weather_cache_store.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_cache.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';

/// Raíz de la aplicación.
///
/// Aquí se inyectan las dependencias que el resto del árbol necesita. El
/// orden es obligatorio:
/// 1. `MultiRepositoryProvider` expone `WalletRepository` y `AuthRepository`
///    (Sesiones 3 y 5: Firebase Auth y Firestore si Firebase está listo; si
///    no, el modo local en memoria).
/// 2. `MultiBlocProvider` crea los blocs; leen los repositorios con
///    `context.read`, por eso van debajo del paso 1.
/// 3. `_WalletView` crea el `AppRouter` UNA vez (Sesión 4) y monta
///    `MaterialApp.router`; el guardián `redirect` decide la pantalla.
///
/// Blocs y cubits registrados:
/// - `AuthBloc` (Sesión 3): sesión del usuario.
/// - `MovementsBloc` (Sesión 2): flujo de movimientos con eventos.
/// - `ThemeCubit`: modo y color del tema (Sesión 1, Retos 1 y 4).
/// - `PrivacyCubit`: ocultar o mostrar importes (Sesión 1, Reto 2).
/// - `WeatherBloc` (Sesión 7): clima externo, independiente de la billetera.
/// - `RatesBloc` (Sesión 7 · Reto 1): tipo de cambio, segunda fuente REST.
///
/// `BlocBuilder` escucha el `ThemeCubit` y reconstruye `MaterialApp` cuando
/// cambia el modo claro/oscuro. Es el primer flujo evento → estado → interfaz
/// del curso.
class WalletApp extends StatelessWidget {
  const WalletApp({
    super.key,
    required this.firebaseStatus,
    this.themePreferences,
    this.initialThemeMode = ThemeMode.system,
    this.walletRepository,
    this.authRepository,
    this.weatherRepository,
    this.ratesRepository,
    this.weatherCache,
  });

  final FirebaseStatus firebaseStatus;

  /// Almacenamiento del tema (Reto 1). Es opcional para que las pruebas de
  /// widget puedan construir la app sin `shared_preferences`.
  final ThemePreferences? themePreferences;

  /// Modo leído en `main()` antes de `runApp`.
  final ThemeMode initialThemeMode;

  /// Repositorio inyectable. Si es nulo, Sesión 5: Firestore cuando Firebase
  /// está listo y memoria en modo local. Las pruebas pasan uno en memoria o
  /// uno que falla, sin red ni Firebase.
  final WalletRepository? walletRepository;

  /// Sesión 3: repositorio de autenticación inyectable. Las pruebas pasan un
  /// doble; si es nulo se elige Firebase o el modo local según el arranque.
  final AuthRepository? authRepository;

  /// Sesión 7: servicio de clima inyectable. Las pruebas pasan un doble; si
  /// es nulo se usa Open-Meteo. La red solo se usa al pulsar «Consultar».
  final WeatherRepository? weatherRepository;

  /// Reto 1: doble del tipo de cambio para pruebas sin red.
  final RatesRepository? ratesRepository;

  /// Reto 2: caché del último clima. Por defecto, `shared_preferences`.
  final WeatherCache? weatherCache;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<WalletRepository>(
          create: (_) =>
              walletRepository ??
              (firebaseStatus.isReady
                  ? FirestoreWalletRepository()
                  : InMemoryWalletRepository()),
        ),
        // Sesión 7: cada fuente tiene su propio contrato. El JSON del clima
        // nunca pasa por WalletRepository.
        RepositoryProvider<WeatherRepository>(
          create: (_) => weatherRepository ?? OpenMeteoWeatherRepository(),
        ),
        // Reto 1: segunda fuente REST con su propio contrato.
        RepositoryProvider<RatesRepository>(
          // Reto 3: con clave (--dart-define) usa la API autenticada; sin
          // clave, el acceso abierto del Reto 1.
          create: (_) =>
              ratesRepository ??
              (ApiConfig.hasExchangeRateKey
                  ? AuthenticatedExchangeRateRepository(
                      apiKey: ApiConfig.exchangeRateApiKey,
                    )
                  : ExchangeRateRepository()),
        ),
        RepositoryProvider<AuthRepository>(
          create: (_) =>
              authRepository ??
              (firebaseStatus.isReady
                  ? FirebaseAuthRepository()
                  : InMemoryAuthRepository()),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          // Sesión 3: lazy: false crea el bloc al arrancar y AuthStarted
          // empieza a escuchar la sesión persistida.
          BlocProvider<AuthBloc>(
            lazy: false,
            create: (context) =>
                AuthBloc(repository: context.read<AuthRepository>())
                  ..add(const AuthStarted()),
          ),
          // Sesión 2: el bloc recibe el contrato, no construye la
          // implementación. lazy: false lo crea de inmediato y
          // MovementsStarted inicia la carga.
          BlocProvider<MovementsBloc>(
            lazy: false,
            create: (context) => MovementsBloc(
              repository: context.read<WalletRepository>(),
            )..add(const MovementsStarted()),
          ),
          BlocProvider(
            create: (_) => ThemeCubit(
              initialMode: initialThemeMode,
              preferences: themePreferences,
            ),
          ),
          // Reto 2: privacidad de importes, estado de presentación.
          BlocProvider(create: (_) => PrivacyCubit()),
          // Sesión 7: clima externo. Empieza en WeatherInitial, sin red.
          BlocProvider<WeatherBloc>(
            create: (context) =>
                WeatherBloc(
                  repository: context.read<WeatherRepository>(),
                  // Reto 2: si la red falla, se muestra el último dato.
                  cache: weatherCache ?? SharedPrefsWeatherCache(),
                ),
          ),
          // Reto 1: tipo de cambio, también empieza sin red.
          BlocProvider<RatesBloc>(
            create: (context) =>
                RatesBloc(repository: context.read<RatesRepository>()),
          ),
        ],
        child: _WalletView(firebaseStatus: firebaseStatus),
      ),
    );
  }
}

/// Vista con enrutador.
///
/// El `AppRouter` se crea en `initState` y no en `build`: cada reconstrucción
/// (por ejemplo, al cambiar el tema) crearía un enrutador nuevo y perdería la
/// pila y el estado de las pestañas.
class _WalletView extends StatefulWidget {
  const _WalletView({required this.firebaseStatus});

  final FirebaseStatus firebaseStatus;

  @override
  State<_WalletView> createState() => _WalletViewState();
}

class _WalletViewState extends State<_WalletView> {
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();
  late final AppRouter _router;

  /// Sesión 5: usuario cuyos movimientos están cargados en el
  /// `MovementsBloc`. Si entra otra cuenta, se recarga su colección.
  String? _loadedUid;

  /// Sesión 6: hubo un cierre de sesión desde la última carga.
  bool _signedOutSinceLoad = false;

  @override
  void initState() {
    super.initState();
    _router = AppRouter(
      authBloc: context.read<AuthBloc>(),
      firebaseStatus: widget.firebaseStatus,
    );
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  static String? _messageOf(AuthState state) => switch (state) {
    AuthAuthenticated(:final message) => message,
    AuthUnauthenticated(:final message) => message,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeState>(
      builder: (context, themeState) {
        return MaterialApp.router(
          title: 'Wallet UNSAAC',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(themeState.seedColor),
          darkTheme: AppTheme.dark(themeState.seedColor),
          themeMode: themeState.mode,
          scaffoldMessengerKey: _messengerKey,
          routerConfig: _router.router,
          // El guardián solo decide la ruta; los mensajes de autenticación
          // (errores, cierre, expiración) se muestran aquí, sobre cualquier
          // pantalla.
          builder: (context, child) => MultiBlocListener(
            listeners: [
              BlocListener<AuthBloc, AuthState>(
                listenWhen: (previous, current) {
                  final message = _messageOf(current);
                  return message != null && message != _messageOf(previous);
                },
                listener: _showAuthMessage,
              ),
              // Sesión 5: cada cuenta lee users/{uid}/transactions. Si entra
              // un usuario distinto al anterior, se recarga su colección para
              // no mostrar los movimientos de la cuenta previa.
              BlocListener<AuthBloc, AuthState>(
                listenWhen: (previous, current) =>
                    current is AuthAuthenticated ||
                    current is AuthUnauthenticated,
                listener: _reloadForUser,
              ),
            ],
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
    );
  }

  void _reloadForUser(BuildContext context, AuthState state) {
    if (state is AuthUnauthenticated) {
      if (_loadedUid != null) _signedOutSinceLoad = true;
      return;
    }
    if (state is! AuthAuthenticated) return;
    final uid = state.user.uid;
    final previous = _loadedUid;
    final signedOut = _signedOutSinceLoad;
    _loadedUid = uid;
    _signedOutSinceLoad = false;
    // La primera sesión ya la carga MovementsStarted al arrancar.
    if (previous == null) return;
    // Sesión 6: con Firestore, el stream del bloc depende de la sesión: al
    // cerrarla, Firestore corta la suscripción (permission-denied). Al volver
    // a entrar, aunque sea la misma cuenta, hay que suscribirse de nuevo.
    final sessionBound =
        context.read<WalletRepository>() is FirestoreWalletRepository;
    if (previous != uid || (signedOut && sessionBound)) {
      context.read<MovementsBloc>().add(const MovementsStarted());
    }
  }

  void _showAuthMessage(BuildContext context, AuthState state) {
    final message = _messageOf(state);
    final messenger = _messengerKey.currentState;
    if (message == null || messenger == null) return;
    // Sesión 3 · Reto 3: la expiración ofrece volver a entrar y dura más.
    final expired = state is AuthUnauthenticated && state.isExpired;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: Duration(seconds: expired ? 8 : 4),
          action: expired
              ? SnackBarAction(
                  label: 'Volver a iniciar sesión',
                  onPressed: () => context.read<AuthBloc>().add(
                    const AuthReauthenticationRequested(),
                  ),
                )
              : null,
        ),
      );
  }
}
