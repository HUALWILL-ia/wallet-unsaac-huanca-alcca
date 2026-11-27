import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/app_theme.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/core/theme/theme_state.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubit/privacy_cubit.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';

/// Raíz de la aplicación.
///
/// Aquí se inyectan las dependencias que el resto del árbol necesita. El
/// orden es obligatorio:
/// 1. `MultiRepositoryProvider` expone el contrato `WalletRepository`.
/// 2. `MultiBlocProvider` crea los blocs; el `MovementsBloc` lee el
///    repositorio con `context.read`, por eso va debajo del paso 1.
/// 3. `BlocBuilder<ThemeCubit, ThemeState>` reconstruye `MaterialApp`.
///
/// Blocs y cubits registrados:
/// - `MovementsBloc` (Sesión 2): flujo de movimientos con eventos.
/// - `ThemeCubit`: modo y color del tema (Sesión 1, Retos 1 y 4).
/// - `PrivacyCubit`: ocultar o mostrar importes (Sesión 1, Reto 2).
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
  });

  final FirebaseStatus firebaseStatus;

  /// Almacenamiento del tema (Reto 1). Es opcional para que las pruebas de
  /// widget puedan construir la app sin `shared_preferences`.
  final ThemePreferences? themePreferences;

  /// Modo leído en `main()` antes de `runApp`.
  final ThemeMode initialThemeMode;

  /// Repositorio inyectable. Si es nulo se usa el de memoria. Permite probar
  /// los estados de error con un repositorio que falla, sin red ni Firebase.
  final WalletRepository? walletRepository;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<WalletRepository>(
          create: (_) => walletRepository ?? InMemoryWalletRepository(),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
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
        ],
        child: BlocBuilder<ThemeCubit, ThemeState>(
          builder: (context, themeState) {
            return MaterialApp(
              title: 'Wallet UNSAAC',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light(themeState.seedColor),
              darkTheme: AppTheme.dark(themeState.seedColor),
              themeMode: themeState.mode,
              home: WalletHomePage(firebaseStatus: firebaseStatus),
            );
          },
        ),
      ),
    );
  }
}
