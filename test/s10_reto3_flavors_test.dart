import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/core/config/app_env.dart';

void main() {
  group('Reto 3 — AppEnv', () {
    test('el flavor dev no usa Firebase', () {
      final env = AppEnv.fromFlavor('dev');

      expect(env, AppEnv.dev);
      expect(env.usesFirebase, isFalse);
    });

    test('el flavor prod usa Firebase', () {
      final env = AppEnv.fromFlavor('prod');

      expect(env, AppEnv.prod);
      expect(env.usesFirebase, isTrue);
    });

    test('sin flavor o con un nombre desconocido se asume prod', () {
      expect(AppEnv.fromFlavor(null), AppEnv.prod);
      expect(AppEnv.fromFlavor('staging'), AppEnv.prod);
      // Las pruebas corren sin --flavor: se comportan como siempre.
      expect(AppEnv.current, AppEnv.prod);
    });
  });
}
