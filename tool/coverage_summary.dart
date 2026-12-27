// Sesión 9: resume coverage/lcov.info sin lcov ni genhtml (útil en Windows).
//
// Uso:
//   flutter test --coverage
//   dart run tool/coverage_summary.dart
//
// Imprime tablas Markdown listas para docs/cobertura.md.
import 'dart:io';

/// Archivos que no se pueden ejecutar en `flutter test` porque necesitan el
/// SDK nativo de Firebase o el arranque real de la app. Se informan aparte
/// para no confundir «sin pruebas» con «no probable en el host».
const excluded = <String, String>{
  'lib/main.dart': 'Arranque real (Firebase y SharedPreferences nativos).',
  'lib/firebase_options.dart': 'Configuración generada por FlutterFire.',
  'lib/core/config/firebase_bootstrap.dart': 'Firebase.initializeApp nativo.',
  'lib/features/auth/data/repositories/firebase_auth_repository.dart':
      'Firebase Auth real; cubierto por la prueba manual.',
  'lib/features/wallet/data/repositories/firestore_wallet_repository.dart':
      'Firestore real; cubierto por la prueba manual y las reglas.',
};

class _File {
  _File(this.path);
  final String path;
  int found = 0;
  int hit = 0;
  double get pct => found == 0 ? 100 : hit * 100 / found;
}

String _group(String path) {
  if (path.contains('/domain/')) return 'Dominio';
  if (path.contains('/data/')) return 'Datos (repositorios y mappers)';
  if (path.contains('/blocs/') || path.contains('/cubits/')) {
    return 'Blocs y cubits';
  }
  if (path.contains('/presentation/')) return 'Pantallas y widgets';
  return 'Núcleo (core, app, router)';
}

void main(List<String> args) {
  final input = File(args.isEmpty ? 'coverage/lcov.info' : args.first);
  if (!input.existsSync()) {
    stderr.writeln('No existe ${input.path}. Ejecuta: flutter test --coverage');
    exitCode = 1;
    return;
  }

  final files = <_File>[];
  _File? current;
  for (final line in input.readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      current = _File(line.substring(3).replaceAll('\\', '/'));
      files.add(current);
    } else if (line.startsWith('LF:')) {
      current?.found = int.parse(line.substring(3));
    } else if (line.startsWith('LH:')) {
      current?.hit = int.parse(line.substring(3));
    }
  }

  bool isExcluded(_File f) => excluded.keys.any((e) => f.path.endsWith(e));
  final included = files.where((f) => !isExcluded(f)).toList();
  int sum(Iterable<_File> list, int Function(_File) pick) =>
      list.fold(0, (acc, f) => acc + pick(f));
  String pct(int hit, int found) =>
      found == 0 ? '—' : '${(hit * 100 / found).toStringAsFixed(1)} %';

  final allFound = sum(files, (f) => f.found);
  final allHit = sum(files, (f) => f.hit);
  final inFound = sum(included, (f) => f.found);
  final inHit = sum(included, (f) => f.hit);

  stdout.writeln('## Resumen\n');
  stdout.writeln('| Alcance | Archivos | Líneas | Cubiertas | Cobertura |');
  stdout.writeln('|---|---|---|---|---|');
  stdout.writeln(
    '| Todo `lib/` | ${files.length} | $allFound | $allHit | '
    '${pct(allHit, allFound)} |',
  );
  stdout.writeln(
    '| Sin archivos de Firebase nativo | ${included.length} | $inFound | '
    '$inHit | ${pct(inHit, inFound)} |',
  );

  final groups = <String, List<_File>>{};
  for (final f in included) {
    groups.putIfAbsent(_group(f.path), () => []).add(f);
  }
  stdout.writeln('\n## Por capa\n');
  stdout.writeln('| Capa | Archivos | Líneas | Cobertura |');
  stdout.writeln('|---|---|---|---|');
  for (final entry in groups.entries) {
    final found = sum(entry.value, (f) => f.found);
    final hit = sum(entry.value, (f) => f.hit);
    stdout.writeln(
      '| ${entry.key} | ${entry.value.length} | $found | ${pct(hit, found)} |',
    );
  }

  final worst = [...included]
    ..removeWhere((f) => f.found < 10)
    ..sort((a, b) => a.pct.compareTo(b.pct));
  stdout.writeln('\n## Diez archivos con menos cobertura (≥ 10 líneas)\n');
  stdout.writeln('| Archivo | Líneas | Cobertura |');
  stdout.writeln('|---|---|---|');
  for (final f in worst.take(10)) {
    stdout.writeln(
      '| `${f.path.replaceFirst(RegExp('^.*?lib/'), 'lib/')}` | ${f.found} | '
      '${f.pct.toStringAsFixed(1)} % |',
    );
  }

  stdout.writeln('\n## Excluidos del segundo total\n');
  stdout.writeln('| Archivo | Motivo |');
  stdout.writeln('|---|---|');
  excluded.forEach((path, reason) => stdout.writeln('| `$path` | $reason |'));
}
