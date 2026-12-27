# Informe de rendimiento — Sesión 9 (D5)

## Entorno de medición

| Dato | Valor |
|---|---|
| Dispositivo | Emulador Pixel 8 (`sdk gphone64 x86_64`, android-x64) |
| Motor de render | Impeller |
| Flutter / Dart | 3.47.5 / 3.13.4 |
| DevTools | 2.60.0 |
| Modo | `flutter run --profile` para tiempos; `flutter run` (debug) solo para contar reconstrucciones |
| Datos | Cuenta real con 6 movimientos en Firestore |

En modo profile DevTools no permite «Count widget builds», porque el rastreo
de widgets solo existe en debug. Por eso los tiempos se tomaron en profile y
los conteos en debug, donde los tiempos no son válidos pero los conteos sí.

## Flujos medidos

1. **Panel con filtros:** entrar a Panel y cambiar Todos → Ingresos → Egresos → Todos tres veces, bajando hasta las gráficas.
2. **Billetera con desplazamiento:** bajar y subir la lista dos veces.
3. **Arranque e inicio de sesión:** frames anteriores a las mediciones controladas.

Cada medición empezó con **Clear all** para saber qué se hizo en cada tramo.

## Resultados: tiempos de frame (profile)

Un frame a 60 Hz tiene 16.7 ms.

| Tramo | Frames | Promedio | Frames lentos | Frame más pesado | UI | Raster |
|---|---|---|---|---|---|---|
| Primer registro (app abierta, sin interacción controlada) | 729–763 | 59 FPS | 0 en el tramo | 741 | Layout 1.2 ms | 6.1 ms (sin jank) |
| Arranque / inicio de sesión | 374–406 | — | ~11 (17–22 ms) | — | < 2 ms en todos | 15–22 ms |
| Billetera con desplazamiento | 961–994 | 59 FPS | 16 | 980 («Raster Jank») | Layout 0.2 ms + Paint 0.2 ms | no disponible |
| Panel con filtros | 1095–1127 | 60 FPS | 10 | 1113 («Raster Jank») | Layout < 0.1 ms + Paint 0.3 ms | **24.4 ms** |
| Panel quieto después de filtrar | 1114–1127 | 60 FPS | 0 | — | < 2 ms | < 5 ms |

## Resultados: reconstrucciones (debug)

| Pantalla y acción | Widget | Reconstrucciones |
|---|---|---|
| Billetera, al cargar | `MovementTile` (6 movimientos) | 12 (2 por fila: carga y datos de Firestore) |
| Billetera, cada cambio de filtro | `MovementTile` | +6 (1 por fila visible) |
| Billetera | `BalanceCard`, `ListView`, `BlocSelector` | 3 |
| Entrar al Panel | `DashboardPage`, `_DashboardView`, `BlocBuilder`, `ListView` | 1 |
| Entrar al Panel | `LineChart` (Reto 1 de la S8) | 2 |

## Hallazgos

1. **El hilo de UI no es el cuello de botella.** En ningún frame medido el
   trabajo de Dart (build, layout y paint) pasó de **1.2 ms**: menos del 8 %
   del presupuesto. El cálculo del panel (`DashboardCalculator.build`) no
   aparece como costo; el Reto 2 lo mide aparte.
2. **Todos los frames lentos son de raster.** DevTools los clasifica como
   *Raster Jank*. Aparecen en las transiciones, el desplazamiento y la
   primera pintura de las gráficas, con 15–24 ms de raster y UI < 1 ms.
   Cuando la pantalla queda quieta, el raster baja a menos de 5 ms.
3. **Las reconstrucciones son las mínimas.** Un cambio de filtro reconstruye
   solo las filas visibles (6), y entrar al panel construye cada widget una
   vez. No hay bucles ni reconstrucciones de toda la pantalla.

## Cambios aplicados y comparación

| Técnica | Dónde | Estado |
|---|---|---|
| `ListView.builder` + `ValueKey` | Lista de movimientos (S6) | Ya aplicada; confirmada por el conteo de 6 filas por filtro |
| `BlocSelector` | Billetera (S6) | Ya aplicada |
| Memoria del cálculo + `buildWhen` | Panel (S8) | Ya aplicada; `_DashboardView` se construye 1 vez al entrar |
| `RepaintBoundary` por gráfica | Panel (S8) | Ya aplicada |
| `const` en widgets fijos | Toda la app | Exigido por `flutter analyze` (sin observaciones) |
| `compute` / isolate | Panel | **No aplicada**: el cálculo no aparece en la UI; ver el benchmark del Reto 2 |
| Clave entera por día en `BalanceSeriesCalculator` | Panel (Reto 2) | **Aplicada**: 111.9 → 10.9 ms con 10 000 movimientos (`docs/benchmark_panel.md`) |

En esta sesión **no se agregó otra optimización de código**, porque la
medición no la justifica: la UI usa como máximo 1.2 ms. Optimizar el
cálculo no reduciría el raster, que es donde está el jank. La comparación
antes/después que sí muestra la medición es la del panel **durante** una
transición (raster 24.4 ms) frente al panel **quieto** (< 5 ms).

## Limitaciones

- **Emulador, no un teléfono.** El raster del emulador pasa por la GPU de la
  PC traducida (Impeller sobre la capa gráfica del emulador). Sus tiempos de
  raster no representan un teléfono real. Falta repetir la medición en un
  dispositivo físico con `flutter run --profile` antes de publicar (S10).
- **Eventos vencidos.** DevTools no conservó el detalle de los frames del
  arranque (374–406): se informan sus barras, no su análisis.
- **Conteos en debug.** Debug agrega trabajo de depuración; los conteos son
  válidos, los tiempos de esa sesión no.
- **Pocos datos.** Seis movimientos reales; con miles, ver el benchmark del
  Reto 2.
