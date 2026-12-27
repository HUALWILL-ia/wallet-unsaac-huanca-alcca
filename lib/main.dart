import 'package:flutter/material.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/app_env.dart';
import 'package:wallet_unsaac/core/config/firebase_bootstrap.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/in_memory_auth_repository.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/flaky_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

/// Demostración de errores en el emulador (sin red ni Firebase):
/// - `--dart-define=SIMULAR_ERROR=carga`: la primera carga falla (latencia 3 s).
/// - `--dart-define=SIMULAR_ERROR=alta`: el primer alta, baja o limpieza falla.
const String _simulateError = String.fromEnvironment('SIMULAR_ERROR');

/// Sesión 3 · Reto 3: `--dart-define=SIMULAR_EXPIRACION=true` usa el modo
/// local y expira la sesión 15 s después de entrar, para ver el aviso.
/// Cuenta: estudiante@unsaac.edu.pe / wallet123.
const bool _simulateExpiry = bool.fromEnvironment('SIMULAR_EXPIRACION');

/// Punto de entrada de Wallet UNSAAC.
///
/// Orden obligatorio:
/// 1. `WidgetsFlutterBinding.ensureInitialized()` habilita los canales de
///    plataforma antes de tocar servicios nativos.
/// 2. La inicialización de Firebase se intenta antes de `runApp`, pero nunca
///    bloquea el arranque.
/// 3. Reto 1: se lee el modo de tema guardado ANTES de `runApp`, para que el
///    primer cuadro ya se pinte con el tema correcto (sin parpadeo).
/// 4. `runApp` construye el árbol de widgets.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Sesión 10 · Reto 3: el flavor dev no toca Firebase. Sin Firebase,
  // WalletApp usa los repositorios en memoria: los datos de desarrollo nunca
  // llegan a la base real.
  final firebaseStatus = AppEnv.current.usesFirebase
      ? await FirebaseBootstrap.initialize()
      : const FirebaseStatus.notConfigured();
  final themePreferences = await SharedPrefsThemePreferences.create();
  final initialThemeMode = await themePreferences.loadMode();
  final WalletRepository? walletRepository = switch (_simulateError) {
    'carga' || 'true' => FlakyWalletRepository(
      InMemoryWalletRepository(latency: const Duration(seconds: 3)),
    ),
    'alta' => FlakyWalletRepository(
      InMemoryWalletRepository(latency: const Duration(seconds: 1)),
      loadFailures: 0,
      writeFailures: 1,
    ),
    // Sesión 5: sin simulación, WalletApp elige Firestore (Firebase listo)
    // o memoria (modo local). La expiración simulada usa la cuenta local,
    // así que sus movimientos también son locales.
    _ => _simulateExpiry ? InMemoryWalletRepository() : null,
  };
  runApp(
    WalletApp(
      firebaseStatus: firebaseStatus,
      themePreferences: themePreferences,
      initialThemeMode: initialThemeMode,
      walletRepository: walletRepository,
      authRepository: _simulateExpiry
          ? InMemoryAuthRepository(expireAfter: const Duration(seconds: 15))
          : null,
    ),
  );
}
