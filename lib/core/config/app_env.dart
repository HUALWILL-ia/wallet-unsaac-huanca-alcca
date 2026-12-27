import 'package:flutter/services.dart';

/// Sesión 10 · Reto 3: entorno de ejecución según el flavor de Android.
///
/// `appFlavor` lo define Flutter al compilar con `--flavor` (o con
/// `default-flavor` de pubspec.yaml). Las URL y claves no van aquí: siguen
/// llegando por `--dart-define` (`ApiConfig`).
enum AppEnv {
  /// Desarrollo: applicationId `.dev`, sin Firebase, datos solo en memoria.
  dev,

  /// Producción: Firebase real.
  prod;

  /// Versión visible de la app (H7). Flutter pasa el `version` de
  /// pubspec.yaml como `FLUTTER_BUILD_NAME` al compilar; si no llega (por
  /// ejemplo en `flutter test`) se usa el valor por defecto, que una prueba
  /// mantiene igual al de pubspec.yaml.
  static const version = String.fromEnvironment(
    'FLUTTER_BUILD_NAME',
    defaultValue: '10.0.0',
  );

  /// Entorno de la app en ejecución.
  static AppEnv get current => fromFlavor(appFlavor);

  /// Sin flavor (pruebas, `flutter test`) se asume prod, que es el
  /// comportamiento de siempre. Un nombre desconocido también es prod: solo
  /// `dev` desactiva Firebase, y tiene que pedirse de forma explícita.
  static AppEnv fromFlavor(String? flavor) => switch (flavor) {
    'dev' => AppEnv.dev,
    _ => AppEnv.prod,
  };

  /// dev nunca inicializa Firebase: no puede leer ni escribir datos reales.
  bool get usesFirebase => this == AppEnv.prod;

  String get label => switch (this) {
    AppEnv.dev => 'Desarrollo (datos locales)',
    AppEnv.prod => 'Producción',
  };
}
