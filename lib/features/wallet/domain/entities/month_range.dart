/// Sesión 5 · Reto 1: intervalo de un mes calendario, `[start, end)`.
///
/// `end` es el primer instante del mes siguiente y queda **fuera** del
/// rango; así un movimiento del 1 de enero a las 00:00 no se cuenta en
/// diciembre. `DateTime(año, 13)` es enero del año siguiente, por eso
/// diciembre no necesita un caso especial.
class MonthRange {
  MonthRange.of(DateTime month)
    : start = DateTime(month.year, month.month),
      end = DateTime(month.year, month.month + 1);

  final DateTime start;
  final DateTime end;

  bool contains(DateTime date) => !date.isBefore(start) && date.isBefore(end);
}

/// Nombre del mes en español con el año, por ejemplo «diciembre de 2026».
String monthLabel(DateTime month) {
  const names = [
    'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio',
    'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
  ];
  return '${names[month.month - 1]} de ${month.year}';
}
