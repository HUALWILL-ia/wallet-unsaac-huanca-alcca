import 'dart:math';

import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

/// Sesión 9 · Reto 2: genera [count] movimientos reproducibles (misma
/// semilla, mismos datos) repartidos en 24 meses y 8 categorías.
WalletSummary generateSummary(int count, {int seed = 42}) {
  const categories = [
    'Alimentación',
    'Transporte',
    'Educación',
    'Servicios',
    'Salud',
    'Ocio',
    'Trabajo',
    'Beca',
  ];
  final random = Random(seed);
  final start = DateTime(2025, 1, 1);
  final movements = List<Movement>.generate(count, (i) {
    final isIncome = random.nextDouble() < 0.3;
    return Movement(
      id: 'bench-$i',
      title: 'Movimiento $i',
      category: categories[random.nextInt(categories.length)],
      amount: (random.nextInt(50000) + 100) / 100,
      type: isIncome ? MovementType.income : MovementType.expense,
      date: start.add(Duration(hours: random.nextInt(24 * 730))),
    );
  });
  return WalletSummary(movements: movements);
}
