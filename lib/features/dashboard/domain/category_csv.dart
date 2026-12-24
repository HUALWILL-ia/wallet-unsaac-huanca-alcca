import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';

/// Sesión 8 · Reto 3: resumen por categoría en formato CSV (RFC 4180).
///
/// Solo exporta agregados: categoría, número de movimientos y total. No
/// exporta identificadores, `uid`, `createdBy`, correos, títulos ni fechas
/// de auditoría (ver README).
abstract final class CategoryCsv {
  static const String header = 'categoria,movimientos,total';

  /// Una fila por categoría, en el orden del panel (mayor a menor), y una
  /// fila final con el total. Separador `,`, decimal `.` y fin de línea
  /// `\r\n`, como pide RFC 4180.
  static String build(DashboardData data) {
    final lines = <String>[header];
    var total = 0.0;
    var count = 0;
    for (final item in data.byCategory) {
      lines.add(
        [escape(item.category), '${item.count}', _amount(item.total)].join(','),
      );
      total += item.total;
      count += item.count;
    }
    if (data.byCategory.isNotEmpty) {
      lines.add(['TOTAL', '$count', _amount(total)].join(','));
    }
    return '${lines.join('\r\n')}\r\n';
  }

  /// Monto sin separador de miles ni símbolo: `1200.00`.
  static String _amount(double value) => value.toStringAsFixed(2);

  /// Escapa un campo de texto.
  ///
  /// 1. Inyección de fórmulas: si empieza con `=`, `+`, `-`, `@`, tabulador o
  ///    retorno de carro, se antepone `'` para que Excel o Sheets no lo
  ///    ejecuten (OWASP, *CSV Injection*).
  /// 2. Si contiene coma, comillas o saltos de línea, va entre comillas y las
  ///    comillas internas se duplican.
  static String escape(String value) {
    var field = value;
    if (field.isNotEmpty && '=+-@\t\r'.contains(field[0])) {
      field = "'$field";
    }
    final needsQuotes =
        field.contains(',') ||
        field.contains('"') ||
        field.contains('\n') ||
        field.contains('\r');
    if (!needsQuotes) return field;
    return '"${field.replaceAll('"', '""')}"';
  }
}
