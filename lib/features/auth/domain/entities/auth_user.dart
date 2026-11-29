import 'package:equatable/equatable.dart';

/// Identidad mínima del usuario autenticado.
///
/// Es una entidad propia del dominio: no importa `firebase_auth`. El
/// repositorio de Firebase traduce su `User` a esta clase, así la interfaz y
/// las pruebas no dependen del SDK.
class AuthUser extends Equatable {
  const AuthUser({required this.uid, required this.email, this.displayName});

  /// Identificador estable que asigna el proveedor de autenticación.
  final String uid;
  final String email;
  final String? displayName;

  /// Reto 2: nombre que se muestra en la billetera. Si no hay nombre, se usa
  /// la parte del correo antes de la @ (nunca queda vacío).
  String get visibleName {
    final name = displayName?.trim() ?? '';
    if (name.isNotEmpty) return name;
    final local = email.split('@').first;
    return local.isEmpty ? 'Usuario' : local;
  }

  /// Reto 2: inicial para el avatar, siempre en mayúscula.
  /// Usa `runes` para no partir una letra con tilde o un emoji.
  String get initial =>
      String.fromCharCode(visibleName.runes.first).toUpperCase();

  /// Reto 2: copia con otro nombre. No acepta `uid` ni `email`: la
  /// identidad del usuario no cambia al editar su perfil.
  AuthUser copyWith({String? displayName}) {
    return AuthUser(
      uid: uid,
      email: email,
      displayName: displayName ?? this.displayName,
    );
  }

  @override
  List<Object?> get props => [uid, email, displayName];
}
