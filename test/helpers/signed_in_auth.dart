import 'package:wallet_unsaac/features/auth/data/repositories/in_memory_auth_repository.dart';

/// Sesión 3: la billetera está detrás del `AuthGate`. Las pruebas de la
/// billetera (Sesiones 1 y 2) arrancan ya autenticadas con este repositorio.
InMemoryAuthRepository signedInAuth() =>
    InMemoryAuthRepository(latency: Duration.zero, startSignedIn: true);
