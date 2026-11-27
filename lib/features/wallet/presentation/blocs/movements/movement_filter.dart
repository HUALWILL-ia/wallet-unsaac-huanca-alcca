import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

/// Reto 4: qué movimientos quiere ver el usuario.
///
/// Es estado de presentación, no de dominio: `WalletSummary` no sabe qué
/// está mirando el usuario y sus totales no dependen del filtro.
enum MovementFilter {
  all,
  income,
  expense;

  /// `true` si [movement] debe mostrarse con este filtro.
  bool matches(Movement movement) => switch (this) {
    MovementFilter.all => true,
    MovementFilter.income => movement.isIncome,
    MovementFilter.expense => !movement.isIncome,
  };
}
