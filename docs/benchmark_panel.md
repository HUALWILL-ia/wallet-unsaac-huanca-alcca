# Benchmark del cálculo del panel — Sesión 9 · Reto 2

## Cómo se mide

```bash
dart run benchmark/dashboard_benchmark.dart                 # JIT (desarrollo)
dart compile exe benchmark/dashboard_benchmark.dart -o build/bench.exe
build/bench.exe                                             # AOT (como release)
```

- Datos: `benchmark/movement_generator.dart`, 1 000 y 10 000 movimientos
  reproducibles (semilla 42, 8 categorías, 24 meses, 30 % ingresos).
- Mediana y p95 de 50 corridas, después de 20 de calentamiento.
- Equipo: Windows, 16 núcleos, Dart 3.13.4. El teléfono será más lento; lo
  que importa aquí son las proporciones.
- Presupuesto de referencia: un frame a 60 Hz dura **16.7 ms**.

Variantes:

1. `DashboardCalculator.build`: indicadores, categorías y meses.
2. **Panel completo**: `build` más la serie del saldo diario
   (`BalanceSeriesCalculator`, S8 · Reto 1), que es lo que corre al cambiar
   un filtro.
3. `build` dentro de `Isolate.run`, que es lo que hace `compute`: incluye
   copiar los movimientos al isolate y el resultado de vuelta.

## Antes: primera medición (27/12/2026)

| Movimientos | Variante | JIT mediana | AOT mediana | AOT p95 | % del frame (AOT) |
|---|---|---|---|---|---|
| 1 000 | `build` | 0.204 ms | 0.184 ms | 0.319 ms | 1.1 % |
| 1 000 | Panel completo | 8.565 ms | 11.162 ms | 11.612 ms | **66.8 %** |
| 1 000 | `build` en isolate | 0.753 ms | 0.366 ms | 0.570 ms | 2.2 % |
| 10 000 | `build` | 1.907 ms | 1.897 ms | 2.369 ms | 11.4 % |
| 10 000 | Panel completo | 86.488 ms | 111.858 ms | 113.448 ms | **669.8 %** |
| 10 000 | `build` en isolate | 4.127 ms | 3.439 ms | 5.619 ms | 20.6 % |

**Hallazgo:** el cálculo principal escala bien (1.9 ms con 10 000), pero la
serie del saldo tardaba unas 60 veces más. Con 10 000 movimientos, cada
cambio de filtro habría bloqueado la UI unos 110 ms (unos 7 frames perdidos).
DevTools no podía mostrarlo con los 6 movimientos reales de la cuenta.

**Causa:** `BalanceSeriesCalculator` creaba un `DateTime(año, mes, día)` por
cada movimiento para agruparlos por día. Construir una fecha **local**
consulta la zona horaria del sistema, y hacerlo 10 000 veces domina el
costo.

## Cambio aplicado

La clave del día pasa a ser un entero `aaaammdd`
(`año * 10000 + mes * 100 + día`). Solo se crea un `DateTime` por **día
distinto**: unos 730 en 24 meses, en vez de uno por movimiento. El resultado
es idéntico; las 6 pruebas de la serie (S8 · Reto 1) siguen pasando.

## Después (AOT)

| Movimientos | Variante | Antes | Después | Mejora | % del frame |
|---|---|---|---|---|---|
| 1 000 | `build` | 0.184 ms | 0.188 ms | = | 1.1 % |
| 1 000 | Panel completo | 11.162 ms | **6.447 ms** | 1.7× | 38.6 % |
| 10 000 | `build` | 1.897 ms | 1.961 ms | = | 11.7 % |
| 10 000 | Panel completo | 111.858 ms | **10.922 ms** | **10.2×** | 65.4 % |
| 10 000 | `build` en isolate | 3.439 ms | 3.782 ms | = | 22.6 % |

Con 10 000 movimientos el panel completo ahora entra en un frame. El costo
que queda (~6–9 ms) casi no depende de la cantidad de movimientos: viene de
los ~650–730 `DateTime` locales, uno por día con datos. Por eso con 1 000
movimientos la mejora es menor.

## Decisión sobre `compute`

**No se usa `compute`.**

- Con los datos reales (decenas de movimientos) y hasta 10 000, el cálculo
  cabe en un frame después de la corrección.
- `compute` **no acelera**: en isolate, `build` tarda 3.4–3.8 ms contra
  1.9–2.0 ms en el hilo principal, porque copiar 10 000 movimientos al isolate
  cuesta más que calcular. Solo serviría para no bloquear la UI, al precio de
  mostrar el resultado un frame después y complicar el código.
- El problema real era el algoritmo. `compute` lo habría escondido en otro
  hilo en lugar de resolverlo.

**Cuándo reconsiderarlo:** si un usuario supera unos 50 000 movimientos, o
si el teléfono de gama baja medido en la S10 pasa los 16 ms con 10 000. El
siguiente paso sería no crear ningún `DateTime` hasta dibujar las etiquetas
(fechas perezosas) y, solo después, `compute`.
