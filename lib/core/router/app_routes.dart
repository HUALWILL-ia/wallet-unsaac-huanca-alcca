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

  /// Sesión 8: pestaña «Panel» con indicadores y gráficas.
  static const String dashboard = '/dashboard';
  static const String movementDetail = '/movement/:id';

  /// Reto 3: tercera rama del shell y su subruta con parámetro. La subruta
  /// es relativa: dentro de `/settings` se declara como `:section`.
  static const String settings = '/settings';
  static const String settingsSection = ':section';

  /// Reto 1: parámetro de consulta con la ruta a la que se quería ir antes
  /// de pedir el acceso (`/login?from=/movement/tx-001`).
  static const String fromParam = 'from';

  static const String splashName = 'splash';
  static const String loginName = 'login';
  static const String registerName = 'register';
  static const String homeName = 'home';
  static const String profileName = 'profile';
  static const String dashboardName = 'dashboard';
  static const String movementDetailName = 'movementDetail';
  static const String settingsName = 'settings';
  static const String settingsSectionName = 'settingsSection';
}
