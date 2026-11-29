import 'package:flutter/material.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/masked_amount.dart';

/// Fila de un movimiento financiero.
///
/// Sesión 2: el tile no conoce al bloc. Recibe [onDelete] y la pantalla decide
/// qué evento enviar; así el widget se puede probar aislado.
class MovementTile extends StatelessWidget {
  const MovementTile({
    super.key,
    required this.movement,
    this.hideAmount = false,
    this.onDelete,
    this.onEdit,
    this.onTap,
  });

  final Movement movement;

  /// Reto 2 (Sesión 1): si es `true`, el importe se enmascara.
  final bool hideAmount;

  /// Acción de eliminación. Si es nula, no se muestra el botón.
  final VoidCallback? onDelete;

  /// Reto 1: acción de edición. Si es nula, no se muestra el botón.
  final VoidCallback? onEdit;

  /// Sesión 4: abrir el detalle. El tile no conoce las rutas.
  final VoidCallback? onTap;

  static const Color _incomeLight = Color(0xFF2E7D32);
  static const Color _incomeDark = Color(0xFF81C784);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = movement.isIncome
        ? (isDark ? _incomeDark : _incomeLight)
        : scheme.error;

    return Card(
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.fromLTRB(16, 6, 4, 6),
        leading: CircleAvatar(
          backgroundColor: accent.withValues(alpha: 0.12),
          child: Icon(
            movement.isIncome
                ? Icons.south_west_rounded
                : Icons.north_east_rounded,
            color: accent,
            size: 20,
          ),
        ),
        title: Text(
          movement.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${movement.category} · ${formatShortDate(movement.date)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              hideAmount
                  ? kMaskedAmount
                  : '${movement.isIncome ? '+' : '-'} '
                        '${MoneyFormat.soles(movement.amount)}',
              semanticsLabel: hideAmount ? kMaskedSemantics : null,
              style: TextStyle(color: accent, fontWeight: FontWeight.w600),
            ),
            if (onEdit != null)
              IconButton(
                tooltip: 'Editar ${movement.title}',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.edit_outlined, size: 20),
                onPressed: onEdit,
              ),
            if (onDelete != null)
              IconButton(
                tooltip: 'Eliminar ${movement.title}',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
                onPressed: onDelete,
              ),
          ],
        ),
      ),
    );
  }
}
