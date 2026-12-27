import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/core/config/app_env.dart';

/// Sesión 10 · cierre (H7): la versión visible ya no está escrita a mano.
void main() {
  group('H7 · versión de la app', () {
    test('el valor por defecto coincide con el version de pubspec.yaml', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final match = RegExp(
        r'^version:\s*([0-9.]+)\+',
        multiLine: true,
      ).firstMatch(pubspec);
      expect(match, isNotNull, reason: 'pubspec.yaml debe tener version: x.y.z+n');
      expect(AppEnv.version, match!.group(1));
    });

    test('ya no muestra la versión 1.0.0 de las primeras sesiones', () {
      expect(AppEnv.version, isNot('1.0.0'));
    });
  });
}
