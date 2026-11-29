import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';

/// Bloc que gobierna la sesión del usuario.
///
/// Escucha el stream del repositorio para reflejar la sesión persistida y
/// traduce las operaciones de acceso a estados que la interfaz puede mostrar.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required this._repository}) : super(const AuthInitial()) {
    on<AuthStarted>(_onStarted);
    on<AuthLoginRequested>(_onLogin);
    on<AuthRegisterRequested>(_onRegister);
    on<AuthLogoutRequested>(_onLogout);
    on<AuthPasswordResetRequested>(_onPasswordReset);
    on<AuthDisplayNameChanged>(_onDisplayNameChanged);
    on<AuthReauthenticationRequested>(_onReauthenticationRequested);
  }

  final AuthRepository _repository;

  /// Reto 3: se activa justo antes de pedir `signOut`. Si el stream de
  /// sesión emite `null` sin esta marca, nadie pidió cerrar: la sesión
  /// expiró (token revocado, cuenta deshabilitada, contraseña cambiada).
  bool _logoutInProgress = false;

  /// Conecta `authStateChanges` con `emit.forEach`: el manejador queda vivo
  /// mientras el bloc exista y cada cambio de sesión se refleja en el estado.
  /// No se guarda el `Emitter` en un campo: solo es válido aquí dentro.
  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    emit(const AuthLoading());
    try {
      await emit.forEach<AuthUser?>(
        _repository.authStateChanges(),
        onData: _stateForUser,
      );
    } on AuthException catch (error) {
      if (emit.isDone) return;
      emit(AuthUnauthenticated(message: error.message));
    } on Exception {
      if (emit.isDone) return;
      emit(const AuthUnauthenticated(message: AuthMessages.network));
    }
  }

  Future<void> _onLogin(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state is AuthLoading) return;
    emit(const AuthLoading());
    try {
      final user = await _repository.signIn(
        email: event.email,
        password: event.password,
      );
      if (emit.isDone) return;
      emit(AuthAuthenticated(user));
    } on AuthException catch (error) {
      if (emit.isDone) return;
      emit(AuthUnauthenticated(message: error.message));
    } on Exception {
      if (emit.isDone) return;
      emit(const AuthUnauthenticated(message: AuthMessages.unknown));
    }
  }

  Future<void> _onRegister(
    AuthRegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state is AuthLoading) return;
    emit(const AuthLoading());
    try {
      final user = await _repository.register(
        email: event.email,
        password: event.password,
      );
      if (emit.isDone) return;
      emit(AuthAuthenticated(user));
    } on AuthException catch (error) {
      if (emit.isDone) return;
      emit(AuthUnauthenticated(message: error.message));
    } on Exception {
      if (emit.isDone) return;
      emit(const AuthUnauthenticated(message: AuthMessages.unknown));
    }
  }

  /// Si `signOut` falla, el usuario sigue autenticado: se restaura el estado
  /// anterior con el mensaje de error en lugar de mostrar el login.
  Future<void> _onLogout(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state is AuthLoading) return;
    final previous = state;
    _logoutInProgress = true;
    emit(const AuthLoading());
    try {
      await _repository.signOut();
      if (emit.isDone) return;
      emit(
        const AuthUnauthenticated(
          message: AuthMessages.signedOut,
          reason: SignOutReason.userRequested,
        ),
      );
    } on AuthException catch (error) {
      _restoreAfterLogoutFailure(emit, previous, error.message);
    } on Exception {
      _restoreAfterLogoutFailure(emit, previous, AuthMessages.unknown);
    }
  }

  /// Reto 1: el mensaje de éxito es genérico. Si Firebase responde que el
  /// correo no existe (`user-not-found` → invalidCredentials), se muestra el
  /// MISMO mensaje: así nadie puede averiguar qué cuentas existen. Solo los
  /// errores que el usuario puede corregir (red, formato, demasiados
  /// intentos) se informan como error.
  Future<void> _onPasswordReset(
    AuthPasswordResetRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state is AuthLoading) return;
    emit(const AuthLoading());
    try {
      await _repository.sendPasswordResetEmail(event.email);
      if (emit.isDone) return;
      emit(const AuthUnauthenticated(message: AuthMessages.passwordResetSent));
    } on AuthException catch (error) {
      if (emit.isDone) return;
      final hidesAccount =
          error.reason == AuthFailureReason.invalidCredentials;
      emit(
        AuthUnauthenticated(
          message: hidesAccount
              ? AuthMessages.passwordResetSent
              : error.message,
        ),
      );
    } on Exception {
      if (emit.isDone) return;
      emit(const AuthUnauthenticated(message: AuthMessages.unknown));
    }
  }

  /// Reto 3: quita el aviso de expiración; el `AuthGate` ya muestra el login.
  void _onReauthenticationRequested(
    AuthReauthenticationRequested event,
    Emitter<AuthState> emit,
  ) {
    if (state is AuthUnauthenticated) emit(const AuthUnauthenticated());
  }

  /// Reto 2: no emite `AuthLoading` para no desmontar la billetera. Emite
  /// un `AuthAuthenticated` NUEVO con el usuario actualizado: como el estado
  /// se compara por valor, la interfaz se redibuja con el nombre nuevo.
  ///
  /// Nombre vacío: no se llama al repositorio y se conserva el usuario con un
  /// mensaje. Firebase aceptaría un nombre vacío (lo borraría), pero la app
  /// lo rechaza para que la billetera siempre tenga a quién saludar.
  Future<void> _onDisplayNameChanged(
    AuthDisplayNameChanged event,
    Emitter<AuthState> emit,
  ) async {
    final current = state;
    if (current is! AuthAuthenticated) return;
    final name = event.name.trim();
    if (name.isEmpty) {
      emit(
        AuthAuthenticated(
          current.user,
          message: AuthMessages.emptyDisplayName,
        ),
      );
      return;
    }
    try {
      final updated = await _repository.updateDisplayName(name);
      if (emit.isDone) return;
      emit(
        AuthAuthenticated(updated, message: AuthMessages.displayNameUpdated),
      );
    } on AuthException catch (error) {
      if (emit.isDone) return;
      emit(AuthAuthenticated(current.user, message: error.message));
    } on Exception {
      if (emit.isDone) return;
      emit(AuthAuthenticated(current.user, message: AuthMessages.unknown));
    }
  }

  /// Traduce cada valor del stream de sesión a un estado.
  ///
  /// Reto 3: si llega `null` estando autenticado y nadie pidió cerrar, es
  /// una expiración. Si fue un cierre voluntario, se conserva el estado que
  /// ya emitió `_onLogout` (con su mensaje «Cerraste sesión.»).
  AuthState _stateForUser(AuthUser? user) {
    if (user != null) {
      _logoutInProgress = false;
      final current = state;
      // Mismo usuario: se conserva el estado (y su nombre actualizado).
      if (current is AuthAuthenticated && current.user.uid == user.uid) {
        return current;
      }
      return AuthAuthenticated(user);
    }
    if (_logoutInProgress) {
      _logoutInProgress = false;
      final current = state;
      return current is AuthUnauthenticated
          ? current
          : const AuthUnauthenticated(
              message: AuthMessages.signedOut,
              reason: SignOutReason.userRequested,
            );
    }
    if (state is AuthAuthenticated) {
      return const AuthUnauthenticated(
        message: AuthMessages.sessionExpired,
        reason: SignOutReason.expired,
      );
    }
    return const AuthUnauthenticated();
  }

  void _restoreAfterLogoutFailure(
    Emitter<AuthState> emit,
    AuthState previous,
    String message,
  ) {
    _logoutInProgress = false;
    if (emit.isDone) return;
    if (previous is AuthAuthenticated) {
      emit(AuthAuthenticated(previous.user, message: message));
    } else {
      emit(AuthUnauthenticated(message: message));
    }
  }
}
