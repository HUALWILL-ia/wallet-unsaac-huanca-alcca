import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';

/// Doble de prueba del repositorio de autenticación.
///
/// No usa Firebase: cada prueba decide qué emite el stream, qué devuelven
/// las operaciones y qué error lanzan.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    this.user,
    this._stream,
    this.signInResult,
    this.registerResult,
  });

  final AuthUser? user;
  final Stream<AuthUser?>? _stream;
  final AuthUser? signInResult;
  final AuthUser? registerResult;

  AuthException? signInError;
  AuthException? registerError;
  AuthException? signOutError;
  AuthException? resetError;
  AuthException? updateNameError;
  int signOutCalls = 0;
  final List<String> resetEmails = <String>[];

  @override
  AuthUser? get currentUser => user;

  @override
  Stream<AuthUser?> authStateChanges() => _stream ?? Stream.value(user);

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    final error = signInError;
    if (error != null) throw error;
    return signInResult ?? _unexpected('signIn');
  }

  @override
  Future<AuthUser> register({
    required String email,
    required String password,
  }) async {
    final error = registerError;
    if (error != null) throw error;
    return registerResult ?? _unexpected('register');
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    resetEmails.add(email);
    final error = resetError;
    if (error != null) throw error;
  }

  @override
  Future<AuthUser> updateDisplayName(String name) async {
    final error = updateNameError;
    if (error != null) throw error;
    final current = user ?? _unexpected('updateDisplayName');
    return current.copyWith(displayName: name);
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    final error = signOutError;
    if (error != null) throw error;
  }

  Never _unexpected(String operation) {
    throw StateError('FakeAuthRepository: $operation sin resultado.');
  }
}
