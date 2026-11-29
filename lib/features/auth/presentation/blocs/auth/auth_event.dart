import 'package:equatable/equatable.dart';

/// Intenciones del flujo de autenticación.
sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => const [];
}

/// Pide observar el estado de sesión y escuchar sus cambios.
final class AuthStarted extends AuthEvent {
  const AuthStarted();
}

/// Pide iniciar sesión con correo y contraseña.
///
/// La contraseña viaja solo hasta el bloc: nunca se guarda en un estado.
final class AuthLoginRequested extends AuthEvent {
  const AuthLoginRequested({required this.email, required this.password});

  final String email;
  final String password;

  @override
  List<Object?> get props => [email, password];
}

/// Pide registrar una cuenta nueva.
final class AuthRegisterRequested extends AuthEvent {
  const AuthRegisterRequested({required this.email, required this.password});

  final String email;
  final String password;

  @override
  List<Object?> get props => [email, password];
}

/// Reto 1: pide enviar el correo de recuperación de contraseña.
final class AuthPasswordResetRequested extends AuthEvent {
  const AuthPasswordResetRequested({required this.email});

  final String email;

  @override
  List<Object?> get props => [email];
}

/// Reto 2: pide cambiar el nombre para mostrar.
final class AuthDisplayNameChanged extends AuthEvent {
  const AuthDisplayNameChanged(this.name);

  final String name;

  @override
  List<Object?> get props => [name];
}

/// Reto 3: el usuario pulsó «Volver a iniciar sesión» tras una expiración.
/// Limpia el aviso y deja el formulario de acceso listo.
final class AuthReauthenticationRequested extends AuthEvent {
  const AuthReauthenticationRequested();
}

/// Pide cerrar la sesión actual.
final class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}
