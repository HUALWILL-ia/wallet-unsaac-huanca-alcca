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

/// Sesión 6 · Reto 2: texto normalizado para buscar sin distinguir
/// mayúsculas ni tildes («Prácticas» coincide con «practicas»).
String normalizeSearch(String text) {
  const accents = {
    'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u', 'ü': 'u', 'ñ': 'n',
  };
  final lower = text.trim().toLowerCase();
  final buffer = StringBuffer();
  for (final char in lower.split('')) {
    buffer.write(accents[char] ?? char);
  }
  return buffer.toString();
}

/// Reto 2: `true` si el título o la categoría contienen [query]. Una
/// búsqueda vacía deja pasar todo.
bool matchesSearch(Movement movement, String query) {
  final needle = normalizeSearch(query);
  if (needle.isEmpty) return true;
  return normalizeSearch(movement.title).contains(needle) ||
      normalizeSearch(movement.category).contains(needle);
}
