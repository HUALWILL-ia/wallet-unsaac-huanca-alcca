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

  @override
  List<Object?> get props => [uid, email, displayName];
}
