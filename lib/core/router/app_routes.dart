/// Rutas nombradas de Wallet UNSAAC.
///
/// Centralizar las rutas evita cadenas mágicas repartidas por la app y
/// facilita que las pruebas naveguen por nombre.
abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String profile = '/profile';
  static const String movementDetail = '/movement/:id';

  static const String splashName = 'splash';
  static const String loginName = 'login';
  static const String registerName = 'register';
  static const String homeName = 'home';
  static const String profileName = 'profile';
  static const String movementDetailName = 'movementDetail';
}