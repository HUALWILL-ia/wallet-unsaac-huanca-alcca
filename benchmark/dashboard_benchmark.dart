// Sesión 9 · Reto 2: benchmark de DashboardCalculator.build.
//
// Uso (desde la raíz del proyecto):
//   dart run benchmark/dashboard_benchmark.dart                # JIT
//   dart compile exe benchmark/dashboard_benchmark.dart -o build/bench.exe
//   build/bench.exe                                            # AOT, como release
//
// Compara el cálculo en el hilo actual con el mismo cálculo dentro de
// Isolate.run, que es lo que hace `compute` de Flutter. Imprime Markdown.
import 'dart:io';
import 'dart:isolate';

import 'package:wallet_unsaac/features/dashboard/domain/entities/balance_series.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

import 'movement_generator.dart';

const _sizes = [1000, 10000];
const _warmup = 20;
const _runs = 50;

/// Un frame a 60 Hz dura 16.7 ms; el cálculo debería usar mucho menos.
const _frameBudgetMs = 16.7;

double _median(List<double> values) {
  final sorted = [...values]..sort();
  final mid = sorted.length ~/ 2;
  return sorted.length.isOdd
      ? sorted[mid]
      : (sorted[mid - 1] + sorted[mid]) / 2;
}

double _p95(List<double> values) {
  final sorted = [...values]..sort();
  return sorted[((sorted.length - 1) * 0.95).round()];
}

/// Trabajo completo que el panel hace al cambiar un filtro.
int _panelWork(WalletSummary summary) {
  final data = DashboardCalculator.build(summary);
  final series = BalanceSeriesCalculator.build(
    DashboardCalculator.applyFilter(summary),
  );
  return data.movementCount + series.length;
}

Future<List<double>> _measure(Future<void> Function() body) async {
  for (var i = 0; i < _warmup; i++) {
    await body();
  }
  final times = <double>[];
  for (var i = 0; i < _runs; i++) {
    final watch = Stopwatch()..start();
    await body();
    watch.stop();
    times.add(watch.elapsedMicroseconds / 1000);
  }
  return times;
}

Future<void> main() async {
  stdout.writeln('Dart ${Platform.version.split(' ').first} · '
      '${Platform.operatingSystem} · '
      '${Platform.numberOfProcessors} núcleos · '
      'mediana de $_runs corridas tras $_warmup de calentamiento\n');
  stdout.writeln(
    '| Movimientos | Variante | Mediana (ms) | p95 (ms) | % del frame |',
  );
  stdout.writeln('|---|---|---|---|---|');

  for (final size in _sizes) {
    final summary = generateSummary(size);

    final build = await _measure(() async {
      DashboardCalculator.build(summary);
    });
    final panel = await _measure(() async {
      _panelWork(summary);
    });
    // Isolate.run copia el resumen al isolate y el resultado de vuelta: es
    // el costo real de usar `compute`.
    final isolate = await _measure(() async {
      await Isolate.run(() => DashboardCalculator.build(summary));
    });

    void row(String name, List<double> times) {
      final median = _median(times);
      stdout.writeln(
        '| $size | $name | ${median.toStringAsFixed(3)} | '
        '${_p95(times).toStringAsFixed(3)} | '
        '${(median / _frameBudgetMs * 100).toStringAsFixed(1)} % |',
      );
    }

    row('`DashboardCalculator.build`', build);
    row('Panel completo (build + serie del Reto 1)', panel);
    row('`build` dentro de `Isolate.run` (como `compute`)', isolate);
  }
}
