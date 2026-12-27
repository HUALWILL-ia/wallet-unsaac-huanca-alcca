# Wallet UNSAAC — Sesiones 2 a 10: flujo BLoC, autenticación, navegación protegida, Firestore, CRUD reactivo, APIs REST, panel con gráficas, calidad y publicación (D1 a D5, E4)

Aplicativo de finanzas personales del curso **Desarrollo de Software II
(IF616BIN)**, Escuela Profesional de Ingeniería Informática y de Sistemas,
UNSAAC. Autor: **Jhon William Huanca Alcca** (código 225421).

Sobre el proyecto de la Sesión 1 (arquitectura por capas, `ThemeCubit`, tema
persistente, saldo privado y color semilla), la Sesión 2 agrega un
**`MovementsBloc`** con eventos y estados sellados, un repositorio con alta,
baja y limpieza, una pantalla sin lógica de negocio y pruebas con `bloc_test`.
Desde la Sesión 5 los movimientos se guardan en Cloud Firestore, una
colección por usuario; sin Firebase se usan datos de demostración en memoria.

## Estado verificado

| Verificación | Resultado |
|---|---|
| `flutter --version` | Flutter 3.47.5 · Dart 3.13.4 (canal estable) |
| `flutter analyze` | Sin observaciones |
| `flutter test` | 253 pruebas aprobadas (S2: 75 · S3: +38 · S4: +13 · S5: +20 · S6: +23 · S7: +37 · S8: +28 · S9: +12 · S10: +2 · R3: +3 · cierre: +2) |
| `flutter test integration_test/app_test.dart -d emulator-5554` | 1 prueba de integración (acceso → billetera → panel) |
| Plataforma | Android (`applicationId` `pe.edu.unsaac.wallet_unsaac`) |

> **Punto de partida distinto a 13 pruebas.** La guía espera 13 pruebas al
> empezar la sesión; este proyecto partió de **39** porque ya incluía los
> cuatro retos de la Sesión 1. Las 8 pruebas del antiguo `BalanceCubit` (Reto 3
> de la Sesión 1) se retiraron porque el `MovementsBloc` asumió esa
> responsabilidad; su comportamiento (carga, error, reintento) quedó cubierto
> por las pruebas nuevas.

## Sesión 10: publicación y cierre (E4)

**Versión 10.0.0 (versionCode 10).** Se compila un App Bundle firmado con
una clave de release. No hay cuenta de desarrollador de Google Play, así que
la ficha, la seguridad de datos y la clasificación quedan **preparadas**, sin
subir. La guía indica que la publicación pública es opcional.

### Correcciones antes de la release

| Hallazgo (S9) | Corrección |
|---|---|
| H5 — colores del panel perdidos en la S8 | Ingresos en verde (el mismo de la lista), paleta del circular con tonos distintos y «1 movimiento» en singular |
| H6 — «noviembre de 2026» fijo en la billetera | `formatMonthYear(DateTime.now())` y 2 pruebas |

### Firma y build

```powershell
# 1. Keystore (una vez; keytool pide las contraseñas)
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkeypair -v -keystore android\keystore\wallet-unsaac.jks -storetype JKS -alias wallet-unsaac -keyalg RSA -keysize 2048 -validity 10000
# 2. Credenciales locales
Copy-Item android\key.properties.example android\key.properties
# 3. AAB ofuscado
flutter build appbundle --flavor prod --release --obfuscate --split-debug-info=build/symbols
```

- `android/app/build.gradle.kts` firma con `key.properties` si existe; si no,
  con la clave de depuración (solo para pruebas locales).
- `android/key.properties`, `android/keystore/` y `*.jks` están en
  `.gitignore`. El keystore se respalda fuera del equipo.
- La SHA-1 de release se agrega a la restricción de la API key (S9).

### Documentos de E4

| Documento | Contenido |
|---|---|
| [`docs/publicacion.md`](docs/publicacion.md) | Versionado, keystore, firma, AAB, bundletool, Play Console y errores frecuentes |
| [`docs/checklist_publicacion.md`](docs/checklist_publicacion.md) | Checklist con evidencias y brechas B1–B5 |
| [`docs/ficha_play.md`](docs/ficha_play.md) | Ficha, seguridad de los datos y clasificación de contenido |
| [`docs/politica_privacidad.md`](docs/politica_privacidad.md) | Borrador de política de privacidad |
| [`docs/manual_usuario.md`](docs/manual_usuario.md) · [`docs/manual_tecnico.md`](docs/manual_tecnico.md) | Manuales |
| [`docs/guion_video.md`](docs/guion_video.md) · [`docs/poster.md`](docs/poster.md) | Guion del video y estructura del póster |

### Reto 1: publicación pública controlada (no realizado)

Necesita una cuenta de desarrollador de Google Play, que tiene costo y que no
estuvo disponible. Según la guía, la publicación pública es opcional. Quedó
preparado lo que esa publicación usaría: la ficha, la seguridad de los datos,
la clasificación y la política de privacidad (`docs/ficha_play.md`,
`docs/politica_privacidad.md`). Además se identificó la brecha B1, borrar la
cuenta desde la app, que Play exige antes de publicar.

### Reto 2: integración continua

[![CI](https://github.com/HUALWILL-ia/wallet-unsaac-huanca-alcca/actions/workflows/ci.yml/badge.svg)](https://github.com/HUALWILL-ia/wallet-unsaac-huanca-alcca/actions/workflows/ci.yml)

`.github/workflows/ci.yml` corre en cada push: `flutter analyze`,
`flutter test --coverage`, las 13 pruebas de reglas con el emulador y gitleaks
sobre todo el historial. El AAB firmado se genera solo a mano o con una
etiqueta `v*`, con la firma armada desde secretos de GitHub, y guarda el AAB
y los símbolos 7 días. Detalle y configuración de secretos:
[`docs/ci.md`](docs/ci.md).

### Reto 3: flavors de entorno

```bash
flutter run --flavor dev --dart-define-from-file=env/dev.json    # Wallet UNSAAC Dev, datos locales
flutter run --flavor prod --dart-define-from-file=env/prod.json  # Wallet UNSAAC, Firebase
```

`dev` tiene `applicationId` `.dev` y otro nombre, y **no inicializa
Firebase**, así que trabaja con datos en memoria. `prod` es el flavor por
defecto (`default-flavor: prod`), por lo que los comandos sin `--flavor`
siguen funcionando. Detalle y razones por las que no se mezclan los datos:
[`docs/flavors.md`](docs/flavors.md).

**Seguridad de los datos:** correo, ID de usuario, nombre visible y
movimientos (información financiera). Nada se comparte. **No** se declara
ubicación: el clima usa coordenadas fijas de Cusco y la app no pide ese
permiso.

## Sesión 9: pruebas, rendimiento y seguridad (D5)

### Suite por niveles

| Nivel | Qué cubre | Herramientas | Pruebas |
|---|---|---|---|
| Unitarias | Dominio, mappers, calculadoras del panel, CSV, validadores, mensajes | `test` | 116 |
| Bloc | Auth, movimientos, clima, tipo de cambio, perfil, tema | `bloc_test`, `mocktail` | 69 |
| Widget | Login, registro, billetera, formulario, panel, clima, tarjetas | `flutter_test` | 59 |
| Integración | Acceso con la cuenta de demostración → billetera → Panel con sus dos gráficas | `integration_test` | 1 |

*Conteo por función: `test(` → unitaria, `blocTest` → bloc, `testWidgets` →
widget. Total: **244** en `flutter test` al cerrar el taller (246 con el Reto 2) + **1** de integración.*

**Nuevas en la Sesión 9 (10):**

| Archivo | Pruebas |
|---|---|
| `test/mocktail_auth_bloc_test.dart` | Login correcto (verifica `signIn` una vez), credenciales incorrectas, sesión restaurada por el stream y cierre de sesión (verifica `signOut` una vez). |
| `test/mocktail_weather_bloc_test.dart` | Éxito (verifica una consulta) y timeout con su motivo. |
| `test/dashboard_edge_test.dart` | Filtro sin coincidencias y saldo negativo. |
| `test/weather_failure_messages_test.dart` | Todos los motivos tienen mensaje y el de red conserva el suyo. |

Con `mocktail` el repositorio se simula sin generar código: `when(...)`
declara qué responde y `verify(...).called(1)` comprueba la llamada. Las
pruebas no tocan Firebase ni Internet.

### Prueba de integración

```bash
flutter devices                                     # el emulador debe aparecer
flutter test integration_test/app_test.dart -d emulator-5554
```

Arranca la app completa (router, guardián, blocs y pantallas reales) en su
**modo local**: cuenta de demostración `estudiante@unsaac.edu.pe` y los 7
movimientos en memoria. Así no depende de la red, no escribe en el Firestore
de producción y el saldo esperado es siempre S/ 1,274.60. El acceso real a
Firebase se verifica con la prueba manual y con las reglas (Reto 1). Sin
emulador o dispositivo, la prueba no se puede ejecutar: no se reemplaza por
una prueba de widget.

### Cobertura

```bash
flutter test --coverage              # genera coverage/lcov.info (ignorado por git)
dart run tool/coverage_summary.dart  # resumen en Markdown, también en Windows
```

Resumen, exclusiones y lectura en [`docs/cobertura.md`](docs/cobertura.md).

### Rendimiento

Medición con DevTools en `--profile`, hallazgos y decisiones en
[`docs/informe_rendimiento.md`](docs/informe_rendimiento.md).

### Reto 1: pruebas automáticas de las reglas

```bash
cd firestore-tests
npm install
npm test        # emulador de Firestore + 13 pruebas con @firebase/rules-unit-testing
```

- Requisitos: Node.js 22+ y JDK 21+ (en Windows sirve el JDK de Android
  Studio: `C:\Program Files\Android\Android Studio\jbr`). Detalle en
  [`firestore-tests/README.md`](firestore-tests/README.md).
- Proyecto ficticio `demo-wallet-unsaac`: **no toca producción**.
- Casos: lectura propia, ajena y sin sesión; alta válida y con datos
  inválidos (monto negativo, tipo desconocido, campo extra, `createdBy`
  ajeno, billetera ajena); edición; y el documento de perfil.
- Hallazgo **H2**: el dueño podía escribir cualquier campo en `users/{uid}`.
  `firestore.rules` pasa a `allow create, update, delete: if false` para ese
  documento (la app no lo escribe) y una prueba lo verifica. La regla nueva
  se publicó en la consola de Firebase el 27/12/2026 a las 10:27, y después
  se registró un movimiento desde la app para confirmar que la escritura
  normal sigue funcionando.

### Reto 2: benchmark del cálculo del panel

```bash
dart run benchmark/dashboard_benchmark.dart                 # JIT
dart compile exe benchmark/dashboard_benchmark.dart -o build/bench.exe
build/bench.exe                                             # AOT, como en release
```

- `benchmark/movement_generator.dart` genera 1 000 y 10 000 movimientos
  reproducibles (semilla 42, 8 categorías, 24 meses).
- Mide la mediana y el p95 de 50 corridas tras 20 de calentamiento para:
  `DashboardCalculator.build`, el trabajo completo del panel (más la serie
  del saldo) y el mismo `build` dentro de `Isolate.run`, que es lo que hace
  `compute` (incluye copiar los datos al isolate y de vuelta).
- El benchmark está fuera de `test/` para no inflar la suite; dos pruebas
  (`test/s9_reto2_generador_test.dart`) verifican que el generador es
  reproducible y que el cálculo con 10 000 movimientos cuadra con la suma
  directa.
- **Hallazgo:** la serie del saldo diario (S8 · Reto 1) tardaba **111.9 ms**
  con 10 000 movimientos (AOT), porque creaba un `DateTime` local por
  movimiento. Con una clave entera `aaaammdd` bajó a **10.9 ms** (10×) y el
  panel completo entra en un frame.
- **Decisión:** no usar `compute`. En isolate el `build` tarda 3.4–3.8 ms
  contra 1.9–2.0 ms en el hilo principal, porque copiar los datos cuesta más
  que calcular. Tablas de antes y después y cuándo reconsiderarlo:
  [`docs/benchmark_panel.md`](docs/benchmark_panel.md).

### Reto 3: escaneo de secretos

```powershell
C:\dev\gitleaks\gitleaks.exe git . --redact -v   # todo el historial
C:\dev\gitleaks\gitleaks.exe dir . --redact -v   # archivos actuales
```

- Primer escaneo: 45 commits, **1 hallazgo** en el historial (H1: API key de
  Android de Firebase en el commit `05c5718` de la Sesión 1) y 0 en el árbol
  actual.
- Decisión: **regenerar y restringir la clave** en Google Cloud (paquete
  `pe.edu.unsaac.wallet_unsaac` + SHA-1) y no reescribir el historial, para
  no romper los hashes y etiquetas de las sesiones 1 a 8. El hallazgo
  revisado se registra en `.gitleaksignore`. El 27/12/2026 la clave se
  restringió y regeneró, y la anterior se eliminó. Reescaneo: «no leaks
  found».
- Proceso, comparación de opciones y registro de la rotación:
  [`docs/escaneo_secretos.md`](docs/escaneo_secretos.md).

### Seguridad

Checklist, hallazgos priorizados (H1–H5), ofuscación y revisión por pares en
[`docs/seguridad.md`](docs/seguridad.md).

```bash
flutter build appbundle --flavor prod --release --obfuscate --split-debug-info=build/symbols
```

## Sesión 8: panel, gráficas y avance del proyecto (D4 y E3)

Nueva pestaña **«Panel»** (`/dashboard`) en el `StatefulShellRoute`:
Billetera · Panel · Perfil · Ajustes. Muestra ingresos, egresos y saldo del
período, un gráfico circular por categoría y un gráfico de barras por mes, con
filtros por tipo y rango de fechas. Dependencia nueva: `fl_chart ^1.3.0`
(única librería de gráficas).

Las capturas del panel están en el informe de la Sesión 8.

### Cálculo y filtros

```
MovementsBloc ─► WalletSummary ─► DashboardCalculator.build(type, from, to) ─► DashboardData ─► widgets
 (Firestore)      (S5–S6)          filtra → suma → agrupa → ordena              (indicadores y series)
```

- `lib/features/dashboard/domain/entities/dashboard_data.dart`:
  `CategoryTotal`, `MonthlyTotal`, `DashboardData`, `DashboardFilter` y
  `DashboardCalculator`. No importa `fl_chart`, `flutter/material` ni
  Firestore.
- **Se filtra antes de agregar**: con «Egresos», los ingresos valen 0 y las
  categorías solo tienen egresos. El rango incluye los extremos (el «hasta»
  se toma hasta las 23:59:59).
- **El saldo es del período filtrado**, no el histórico: el botón de fechas
  muestra el período («Todo el período» o `dd/mm/aaaa – dd/mm/aaaa`) y el
  contador indica cuántos movimientos entran.
- El panel observa el mismo `MovementsBloc`: no crea otra fuente de datos.
  Si una escritura falla (`MovementsFailure` con resumen), el panel sigue
  mostrando el último resumen conocido.

### Decisiones de las gráficas

| Gráfica | Decisión | Motivo |
|---|---|---|
| Circular | Categorías de mayor a menor; porcentaje solo si el sector es ≥ 8 %; leyenda con nombre y monto | Partes de un todo sin etiquetas superpuestas. |
| Circular | Paleta de 7 colores derivada del granate de la marca | Pocos colores y con significado; sin 3D. |
| Barras | Dos barras por mes (ingresos `primary`, egresos `error`), leyenda | Comparar magnitudes en el tiempo. |
| Barras | `minY: 0` y `maxY` con 25 % de margen; grilla horizontal suave | Un eje truncado exagera diferencias. |
| Ambas | «No hay datos para estos filtros.» | Un filtro sin datos no es un error. |

### Estados

| Estado del `MovementsBloc` | Panel |
|---|---|
| `MovementsInitial` / `MovementsLoading` | Indicador de carga |
| `MovementsFailure` sin resumen | Icono, mensaje y «Reintentar» (`MovementsStarted`) |
| `MovementsReady` / `MovementsFailure` con resumen | Indicadores y gráficas |
| Filtro sin movimientos | S/ 0.00, contador 0 y estado vacío en las gráficas |

### Rendimiento

- **Memoria del cálculo**: `_DashboardPageState` guarda el último resumen, el
  último filtro y su `DashboardData`; si no cambiaron, no recalcula.
- **`buildWhen`**: el `BlocBuilder` del panel solo reconstruye si cambia el
  tipo de estado o el resumen (no por `isSaving` ni por el filtro de la
  billetera).
- Las gráficas reciben `DashboardData` ya agregado, no la lista de
  movimientos, y cada una va en un `RepaintBoundary`.
- Medición: `flutter run --profile` y DevTools → *Performance*. Con los datos
  del curso (decenas de movimientos) el cálculo es lineal y no aparece en la
  traza; por eso no se agregó caché persistente ni *isolates* («medir antes de
  optimizar»).

### Pruebas (10 nuevas)

| Archivo | Qué verifica |
|---|---|
| `test/dashboard_calculator_test.dart` (6) | Totales y saldo, categorías ordenadas, meses cronológicos entre años, filtro por tipo, rango con extremos y resumen vacío. |
| `test/dashboard_page_test.dart` (4) | Indicadores y dos gráficas, filtro «Egresos», estado vacío y error con «Reintentar». |

### Reto 1: saldo acumulado por día (LineChart)

- **Dominio:** `BalanceSeriesCalculator.build(movimientos)` en
  `dashboard/domain/entities/balance_series.dart` agrupa por día (sin hora),
  ordena y acumula `signedAmount`. Devuelve `DailyBalance(day, net, balance)`.
- **Mismo período:** recibe `DashboardCalculator.applyFilter(...)`, así la
  línea respeta el tipo y las fechas del panel. Con «Egresos» la línea baja
  desde 0. El saldo es **del período**, no el histórico: el subtítulo dice
  «Cierre del período: S/ …».
- **Presentación:** `BalanceLineChart` (tarjeta debajo de las barras), eje Y
  que siempre incluye el cero, pocas etiquetas `dd/mm` en el eje X y estado
  vacío «No hay datos para estos filtros.».
- **Pruebas (6):** `test/s8_reto1_saldo_acumulado_test.dart` — orden y
  acumulado con datos conocidos, varios movimientos del mismo día, filtro por
  tipo, serie vacía, tarjeta con la línea y estado vacío.

### Reto 2: comparación con el mes anterior

- **Dominio:** `MonthComparisonCalculator.expenses(summary, reference:)` en
  `dashboard/domain/entities/month_comparison.dart` suma los egresos del mes
  de referencia y del anterior (enero se compara con diciembre del año
  previo) y calcula `(actual − anterior) / anterior × 100`.
- **Mes de referencia:** con un rango de fechas, el mes del «hasta»; sin
  rango, el mes actual. Usa todo el resumen (no el filtro de tipo), porque la
  comparación es siempre de egresos y por meses completos.
- **División por cero:** si el mes anterior no tuvo egresos, `changePercent`
  es `null` y la tarjeta dice «Sin base» con la explicación; si ninguno de los
  dos meses tuvo egresos, es 0 % («sin cambio»). Nunca se muestra `Infinity`
  ni `NaN`.
- **Presentación:** `MonthComparisonCard` con flecha y porcentaje. En egresos,
  subir es mala noticia: ↑ en color de error y ↓ en el color principal.
- **Pruebas (6):** `test/s8_reto2_mes_anterior_test.dart` — subida de 25 %,
  bajada, división por cero, dos meses en cero, cambio de año y tarjeta en el
  panel con reloj inyectado (`DashboardPage(clock: ...)`).

### Reto 3: exportar el resumen a CSV

- **Formato:** `CategoryCsv.build(data)` en `dashboard/domain/category_csv.dart`
  genera `categoria,movimientos,total`, una fila por categoría en el orden del
  panel y una fila `TOTAL`. Sigue RFC 4180: separador `,`, decimal `.` sin
  separador de miles (`1200.00`), fin de línea `\r\n`, y comillas dobles
  cuando el campo tiene coma, comillas o salto de línea.
- **Inyección de fórmulas:** un campo que empieza con `=`, `+`, `-`, `@`,
  tabulador o retorno de carro se antepone con `'`, para que Excel o Google
  Sheets no lo ejecuten como fórmula (las categorías las escribe el usuario).
- **Respeta los filtros:** exporta el `DashboardData` del período y tipo
  activos, es decir, lo mismo que muestra el gráfico circular.
- **Cómo se comparte:** botón «Copiar resumen CSV» en la tarjeta de
  categorías → `Clipboard.setData` y aviso «Resumen copiado como CSV (n
  categorías).». Se eligió el portapapeles en lugar de `share_plus` para no
  agregar una dependencia nativa; el usuario lo pega en una hoja de cálculo,
  un correo o un chat. Sin datos, avisa «No hay datos para exportar.».
- **Qué no se exporta y por qué:** ni el `id` de los documentos, ni el `uid`
  o `createdBy`, ni el correo, ni las fechas de auditoría (`createdAt`,
  `updatedAt`, `deletedAt`), ni los títulos de los movimientos ni fechas
  exactas. Un CSV sale de la app y de las reglas de Firestore: puede terminar
  en un chat o en una nube ajena. Los identificadores y el `uid` permitirían
  relacionar el archivo con la cuenta, y los títulos pueden contener datos
  personales («Pago a Juan», «Clínica …»). Para un resumen bastan los
  agregados por categoría.
- **Pruebas (6):** `test/s8_reto3_csv_test.dart` — encabezado, orden y total;
  escape de comas, comillas y saltos de línea; inyección de fórmulas; que no
  salgan títulos, identificadores ni fechas; CSV vacío; y botón que copia al
  portapapeles y avisa.

### Listas de D4 y E3

| D4 | Estado |
|---|---|
| Servicio externo integrado (S7) | ✔ Open-Meteo y ExchangeRate-API |
| Panel con indicadores | ✔ Ingresos, egresos, saldo y contador |
| Gráficas de categoría y mes | ✔ Circular y barras (más línea del Reto 1) |
| Filtros por tipo y fecha | ✔ ChoiceChip y `showDateRangePicker` |
| Estado vacío y de error | ✔ Pruebas de widget |
| Pruebas de cálculo y widget | ✔ 28 pruebas de la sesión |
| `flutter analyze` y pruebas en verde | ✔ |
| README y evidencias | ✔ Esta sección e informe |

| E3 | Estado |
|---|---|
| Demo funcional de 5 minutos | Guion abajo; se ensaya con cronómetro |
| Problema, usuario y ODS | Lo define cada grupo para su proyecto integrador; en Wallet UNSAAC, el estudiante que controla sus gastos |
| Arquitectura | Capas por *feature*, BLoC, repositorios |
| Datos y reglas | Firestore por usuario con reglas validadas (S5) |
| Pruebas y evidencias | 234 pruebas e informes por sesión |
| Brechas y plan de cierre | Tabla de brechas |

### E3: avance del 50 %

Guion de 5 minutos: problema y usuario (30 s) · flujo en vivo: iniciar sesión,
registrar un movimiento y verlo en el panel (2 min) · arquitectura y datos
(1 min) · pruebas y evidencias (45 s) · brechas y plan (45 s).

**Brechas y plan de cierre**

| Brecha | Plan |
|---|---|
| Sin pruebas de integración en dispositivo | S9: `integration_test` del flujo principal. |
| Rendimiento medido solo con datos pequeños | S9: perfilar con cientos de movimientos. |
| Clave del servicio autenticado en el APK | Mover la llamada a un backend propio si se publica. |
| Textos del selector de fechas en inglés | Agregar `flutter_localizations` con `es`. |

## Sesión 7: APIs REST y manejo de errores (base de D4)

El panel consume una API REST pública, **Open-Meteo**, y muestra el clima de
Cusco en una tarjeta con estados de carga, éxito y error.

### Servicio

- **Origen:** Open-Meteo (`https://open-meteo.com`), sin clave para uso no
  comercial; datos bajo licencia CC BY 4.0.
- **Petición:** `GET {OPEN_METEO_BASE_URL}/v1/forecast?latitude=-13.5318&longitude=-71.9675&current=temperature_2m,relative_humidity_2m,wind_speed_10m,weather_code&timezone=America/Lima`
  con `Accept: application/json`. La `Uri` se arma con `Uri.replace`, nunca
  concatenando cadenas.
- **Timeout:** 8 s por intento (`.timeout`).

### Capas

```
Open-Meteo ─HTTP─► OpenMeteoWeatherRepository ─► WeatherBloc ─► WeatherCard
                    (Uri, timeout, reintentos,    (Loading /      (botón, carga,
                     códigos HTTP, mapper JSON)    Ready/Failure)  clima, error)
Firestore ───────► FirestoreWalletRepository ──► MovementsBloc ─► saldo y lista
```

Las dos fuentes son **independientes**: el JSON del clima no pasa por
`WalletRepository`. Si Open-Meteo falla, el saldo y el CRUD siguen operativos.
El dominio (`Weather`, `WeatherException`, `WeatherRepository`) no importa
`http` ni `dart:convert`.

### Errores y mensajes

| Situación | Motivo | Mensaje | ¿Reintento automático? |
|---|---|---|---|
| Sin red (`SocketException`, `ClientException`) | `network` | Sin conexión. Revisa tu red e inténtalo de nuevo. | Sí, 1 |
| Más de 8 s sin respuesta | `timeout` | El servicio tardó demasiado. Inténtalo de nuevo. | Sí, 1 |
| HTTP 401 / 403 | `unauthorized` | El servicio rechazó la credencial de acceso. | No |
| HTTP 404 | `notFound` | No se encontró el recurso solicitado. | No |
| HTTP 5xx | `server` | El servicio externo no está disponible en este momento. | Sí, 1 |
| JSON inválido o sin `current` | `invalidResponse` | La respuesta del servicio no tiene el formato esperado. | No |
| Otro código | `unknown` | Ocurrió un error inesperado. (HTTP n) | No |

**Política de reintentos.** Un reintento automático, tras 400 ms, solo para
fallos transitorios (red, timeout, 5xx). Un 401 no mejora repitiendo la
petición, y un JSON mal formado tampoco. Después, decide el usuario con
**«Reintentar»**.

La consulta **no se hace al abrir la pantalla**: el panel no depende de la red
al construirse; el usuario pulsa «Consultar clima».

### Claves con `--dart-define`

`lib/core/config/api_config.dart` lee la URL base y la clave con
`String.fromEnvironment`:

```bash
flutter run --dart-define=OPEN_METEO_BASE_URL=https://api.open-meteo.com
flutter run --dart-define=OPEN_METEO_BASE_URL=https://host-invalido.example   # servidor apagado
flutter run --dart-define=OPEN_METEO_API_KEY=...                              # si el servicio la pidiera
```

Ninguna clave se escribe en el código ni en este README.

### Evidencia de servidor apagado

Con `OPEN_METEO_BASE_URL=https://host-invalido.example`, «Consultar clima»
muestra «Sin conexión…» con «Reintentar» después del reintento automático, y
la billetera sigue mostrando el saldo y permitiendo registrar movimientos.
Al volver a la URL correcta, «Reintentar» trae el clima.

### Pruebas de la sesión (16 nuevas, sin red)

| Archivo | Qué verifica |
|---|---|
| `test/weather_repository_test.dart` (10) | `MockClient`: 200 con Uri y cabeceras, 500 con reintento, 503→200 recupera, 401 sin reintento, 404, JSON inválido, texto no JSON, timeout, falla de red y códigos WMO. |
| `test/weather_bloc_test.dart` (4) | Estado inicial sin red, éxito, error y reintento. |
| `test/weather_card_test.dart` (2) | Clima listo; error con mensaje y «Reintentar» que vuelve a llamar. |

### Lista de D4

- [x] Servicio externo integrado.
- [x] JSON transformado a dominio.
- [x] Estados de carga, éxito y error.
- [x] Reintento manual y automático acotado.
- [x] Claves con `--dart-define` (Reto 3: Bearer, 401/403).
- [x] Servidor apagado documentado.
- [x] Firestore y API desacoplados.
- [x] Pruebas de repositorio, bloc y tarjeta.
- [x] `flutter analyze` y pruebas en verde.
- [x] README y evidencias.

### Reto 1: segunda fuente REST (tipo de cambio)

- **Origen:** ExchangeRate-API, *Open Access* —
  `GET https://open.er-api.com/v6/latest/USD`, sin clave. Se actualiza una
  vez al día.
- **Licencia y términos:** uso libre con **atribución obligatoria**; la
  tarjeta muestra «Rates By Exchange Rate API» (https://www.exchangerate-api.com).
  Abusar del acceso abierto devuelve **HTTP 429**, que se informa y no se
  reintenta.
- **Capas propias:** `ExchangeRate` (entidad), `RatesRepository` (contrato),
  `ExchangeRateMapper` (JSON → dominio; traduce `result: "error"` y
  `error-type`), `ExchangeRateRepository` (HTTP con timeout y un reintento
  para red/timeout/5xx), `RatesBloc` y `RatesCard` («Consultar tipo de
  cambio» → «1 USD = S/ x.xxx»).
- **No rompe la primera fuente ni el CRUD:** cada fuente tiene su contrato,
  su bloc y su tarjeta; un error del tipo de cambio no cambia el estado del
  clima ni del `MovementsBloc`.
- **Pruebas (8):** `test/s7_reto1_tipo_cambio_test.dart` con `MockClient`
  (200, 429 sin reintento, 503→200, JSON sin PEN, `unsupported-code`), bloc
  (éxito, error + reintento) y tarjeta con la atribución.

### Reto 2: caché de la última respuesta

- **Dónde:** `WeatherCache` (contrato), `SharedPrefsWeatherCache` (persistente,
  clave `wallet.weather_cache`) e `InMemoryWeatherCache` (pruebas).
- **Flujo:** cada éxito guarda el clima con su fecha. Si la red falla y hay
  dato guardado, el `WeatherBloc` emite `WeatherReady(staleSince, notice)`;
  si no hay nada guardado, emite el error de siempre.
- **Cómo se distingue:** dato en vivo → chip **«Actual»**; dato de caché →
  chip **«Desactualizado»**, texto «Último dato guardado el dd/mm/aaaa hh:mm»
  con el motivo y botón **«Reintentar»**.
- **Fallos de la caché:** un valor corrupto se ignora (`null`) y un error al
  escribir no convierte un éxito en error.
- **Por qué no se guarda la API key:** la caché solo guarda datos de dominio
  ya validados. `shared_preferences` es texto plano en el dispositivo (XML en
  Android) y cualquiera con acceso al teléfono o a un respaldo podría leerlo;
  además la clave no es un dato del usuario sino una configuración de
  compilación que llega por `--dart-define`. Guardarla la copiaría a un lugar
  sin protección y haría inútil rotarla. Una prueba verifica que el valor
  guardado no contiene «http» ni «key».
- **Pruebas (6):** `test/s7_reto2_cache_test.dart` — bloc sin red con y sin
  caché, éxito que guarda y fallo que recupera, ida y vuelta en
  `SharedPreferences`, valor corrupto y tarjeta «Desactualizado» → «Actual».

### Reto 3: servicio autenticado (ExchangeRate-API v6 con clave)

- **Petición:** `GET https://v6.exchangerate-api.com/v6/latest/USD` con
  `Authorization: Bearer <clave>`. La clave va en la **cabecera**, no en la
  ruta, para que no aparezca en registros de URL ni en capturas.
- **De dónde sale la clave:** solo de `--dart-define`; si no se pasa, la app
  usa el acceso abierto del Reto 1.

```bash
flutter run --dart-define=EXCHANGE_RATE_API_KEY=<tu clave>
# o desde un archivo local ignorado por git:
flutter run --dart-define-from-file=dart_defines.local.json
```

  `dart_defines.local.json` está en `.gitignore`. La clave no aparece en el
  código, en el README, en las pruebas (usan `clave-de-prueba`, ficticia), en
  la caché ni en `toString()`.
- **Errores de credencial:**

| Caso | Mensaje |
|---|---|
| HTTP 401, o `error-type: invalid-key` (el servicio real lo envía con HTTP 403) | Clave rechazada (401): la clave del tipo de cambio no es válida. Revisa EXCHANGE_RATE_API_KEY. |
| HTTP 403 sin `invalid-key`, o `error-type: inactive-account` | Acceso denegado (403): la clave es válida pero no tiene permiso (cuenta inactiva o plan sin acceso). |
| Sin clave | Falta la clave del tipo de cambio. Ejecuta con --dart-define=EXCHANGE_RATE_API_KEY=<tu clave>. |

  Ninguno se reintenta automáticamente: repetir con la misma clave da el
  mismo resultado.
- **Restringir la clave:** usar una clave exclusiva para esta app (no la de
  otros proyectos), en el plan mínimo necesario, y vigilar en el panel de
  ExchangeRate-API el consumo de cuota. Una clave dentro de un APK se puede
  extraer, así que en producción la llamada debería pasar por un backend
  propio (por ejemplo, una Cloud Function) que guarde la clave en el servidor.
- **Rotar la clave:** si se filtra (commit, captura, chat) o de forma
  periódica: generar una nueva en el panel, actualizar
  `dart_defines.local.json` o el secreto del CI, compilar y probar, y
  después revocar la anterior. Si llegó a un commit, borrarla del código no
  basta: el historial la conserva, por eso se rota.
  El cuerpo de la respuesta tiene prioridad sobre el código HTTP: al probar
  con una clave falsa, ExchangeRate-API respondió **403** con
  `invalid-key`, y sin esa regla la app habría dicho «sin permiso» en vez
  de «clave no válida».
- **Pruebas (7):** `test/s7_reto3_autenticado_test.dart` — cabecera Bearer y
  clave fuera de la URL, 401 sin reintento, 403 con mensaje distinto, 403 con
  `invalid-key`,
  `invalid-key` con HTTP 200, sin clave sin llamar a la red y tarjeta con el
  mensaje del 401.

## Sesión 6: CRUD reactivo y estados de interfaz (cierre de D3)

La app permite **crear, leer, actualizar y eliminar** movimientos desde un
formulario real, y la lista se actualiza sola desde el stream de Firestore.

### Flujo

```
Formulario ─► MovementAdded / MovementUpdated / MovementRemoved ─► MovementsBloc
   ▲                                                                   │
   │                                              WalletRepository (Firestore)
   │                                                                   │
BlocConsumer ◄── MovementsReady ◄── emit.forEach(watchSummary()) ◄── snapshots()
```

La pantalla **no modifica la lista**: envía un evento y espera el estado.

| Operación | Evento | Repositorio |
|---|---|---|
| Leer | `MovementsStarted` | `watchSummary()` con `emit.forEach` |
| Crear | `MovementAdded` | `addMovement` (con auditoría, S5) |
| Actualizar | `MovementUpdated` | `updateMovement` (`update`, conserva `createdAt`) |
| Eliminar | `MovementRemoved` | `softDelete` (papelera, S5) |

### Decisiones

- **Bloc reactivo.** `MovementsStarted` emite `Loading` y se suscribe a
  `watchSummary()` con `emit.forEach`; cada `snapshot` (también los cambios
  hechos desde otro dispositivo) se vuelve `MovementsReady`. El manejador usa
  el transformador **`restartable()`** (`bloc_concurrency`): un reintento o un
  cambio de cuenta cancela la suscripción anterior, así nunca hay dos streams
  vivos. `emit.forEach` cancela la suscripción al cerrar el bloc.
- **Escrituras pesimistas.** El bloc emite el resumen que devuelve el
  repositorio; el stream emite el mismo resumen y, como los estados se
  comparan por valor, BLoC no lo repite.
- **Sesión y stream.** Con Firestore, al cerrar sesión la suscripción termina
  (`permission-denied`); `app.dart` vuelve a enviar `MovementsStarted` al
  entrar de nuevo, aunque sea la misma cuenta.
- **Vacío no es error.** Es un `MovementsReady` con lista vacía: tarjeta con
  explicación y botón «Registrar movimiento».

| Estado | Qué muestra |
|---|---|
| `MovementsLoading` | Indicador «Cargando tus movimientos…» |
| `MovementsReady` vacío | Mensaje y acción para crear |
| `MovementsReady` con datos | Saldo y lista |
| `MovementsFailure` sin lista | Mensaje y «Reintentar» |
| `MovementsFailure` con lista | La lista sigue y un SnackBar con «Reintentar» |

- **Widgets BLoC.** `BlocConsumer` pinta la pantalla y muestra el SnackBar de
  los fallos (`listenWhen`); `BlocSelector` reconstruye la tarjeta de saldo
  solo cuando cambia el resumen y la lista solo cuando cambian los
  movimientos visibles.
- **Formulario** (`movement_form_sheet.dart`). Hoja modal con título (1–120),
  categoría (1–60), monto (> 0, hasta 1 000 000, acepta coma), tipo y fecha.
  Devuelve un `Movement`; **no conoce el bloc**. El mismo formulario sirve
  para alta (`MovementAdded`) y edición (`MovementUpdated`, solo si hubo un
  cambio). Las reglas de Firestore repiten estas validaciones en el servidor.
- **Eliminación con confirmación.** `AlertDialog` con el título del
  movimiento, «Cancelar» y «Eliminar».
- **Lista.** `ListView.builder` con `ValueKey(movement.id)` en cada fila.
- **Saldo en el dominio.** `WalletSummary.income`, `expenses` y `balance`;
  la pantalla solo lo pinta con `MoneyFormat`.
- Los botones rápidos «Ingreso» y «Egreso» se conservan para demostraciones y
  para las pruebas de las sesiones anteriores; el alta real es el botón
  flotante «Nueva transacción».

### Pruebas de la sesión (9 nuevas)

| Archivo | Qué verifica |
|---|---|
| `test/s6_crud_reactivo_test.dart` (5) | Cambio externo por el stream, alta, actualización, baja, error del stream y reintento. |
| `test/movement_form_test.dart` (4) | Estado vacío con acción y alta desde el formulario; validación; cancelar eliminación; edición desde la fila. |

`movements_page_test.dart` se actualizó: eliminar ahora pide confirmación.

### Reglas verificadas con dos usuarios

Con peticiones REST autenticadas como A y como B (mismo método que en la
Sesión 5, ahora con `:commit` y `REQUEST_TIME` para cumplir la auditoría):
A crea un movimiento válido (permitido); B lee la colección de A, A crea un
monto negativo y A crea un tipo desconocido (los tres `403
PERMISSION_DENIED`).

### Reto 1 · Actualización optimista

Al guardar una edición, la lista cambia **de inmediato** y luego se confirma:

1. Si hay una lista visible, el bloc emite `MovementsReady(optimista,
   isSyncing: true)` con el movimiento ya reemplazado; la pantalla muestra
   «Sincronizando cambios…».
2. Envía `updateMovement` al repositorio.
3. **Confirmado:** emite el resumen del repositorio (`isSyncing: false`).
   **Falla:** *rollback*, emite `MovementsFailure` con el **resumen anterior**,
   así la lista vuelve al dato real y el SnackBar avisa el error.

`isSyncing` es parte de la igualdad del estado. Sin lista visible, o si el `id`
no está en ella, se usa el flujo pesimista de la sesión. Con Firestore, la
caché local también emite el cambio enseguida (compensación de latencia); el
rollback cubre el caso en que el servidor lo rechace (por ejemplo, una regla).

Pruebas: `test/s6_reto1_optimista_test.dart` (4): emisión optimista y
confirmación, **rollback** al resumen anterior, `isSyncing` en la igualdad y
una prueba de widget en la que, tras el fallo, la fila vuelve a `- S/ 48.00`.

### Reto 2 · Búsqueda y filtro

- Un `TextField` busca en **título o categoría**, sin distinguir mayúsculas ni
  tildes (`normalizeSearch`). Tres `ChoiceChip` filtran por tipo (Todos,
  Ingresos, Egresos).
- `query` y `filter` viven en `MovementsReady` (estado de presentación):
  `visibleMovements` aplica los dos; **el resumen y el saldo no cambian**. Se
  conservan al agregar, editar o eliminar, y al llegar un `snapshot` nuevo.
- **Estado vacío intacto.** Si la billetera no tiene movimientos se muestra el
  estado vacío con su acción y el buscador no aparece. Si hay movimientos pero
  ninguno coincide, se muestra «No hay movimientos que coincidan…» con
  «Limpiar filtros».
- **Índice.** La búsqueda y el filtro se hacen **en el cliente** sobre la
  colección que ya entrega el stream, así que no hay consulta nueva ni índice.
  Si el filtro por tipo se llevara a Firestore
  (`where('type') + orderBy('date')`), usaría el índice compuesto
  `transactions (type ASC, date DESC)` que ya está en `firestore.indexes.json`.
  Firestore no busca texto dentro de un campo; para eso haría falta un
  servicio de búsqueda externo.

Pruebas: `test/s6_reto2_busqueda_test.dart` (6): título sin tildes, categoría,
búsqueda + tipo, el saldo no cambia, buscador con «Limpiar filtros» (widget) y
el filtro no rompe el estado vacío (widget).

### Reto 3 · Papelera y restauración

Se apoya en el borrado lógico de la Sesión 5 (`deletedAt` y `softDelete`):

- **Modelo y filtro.** `deletedAt` ya existía; `loadSummary`, `watchSummary` y
  `watchMonth` solo entregan activos.
- **Pantalla de papelera** en **Ajustes → Papelera** (`/settings/papelera`):
  se reconstruye con `loadTrash()` (documentos con `deletedAt`, con su `id`
  original) y muestra cuándo se eliminó cada uno.
- **Restaurar.** `restore(id)` en el contrato; `MovementRestored` en el bloc.
  En Firestore es `update({'deletedAt': FieldValue.delete(), 'updatedAt':
  serverTimestamp})`: el documento conserva su `id`, sus datos y su
  auditoría, y las reglas lo aceptan porque `deletedAt` es opcional. El
  stream trae el movimiento de vuelta y la papelera vuelve a leerse.
- Eliminar sigue pidiendo confirmación; el diálogo avisa que el movimiento
  quedará en la papelera.

Pruebas: `test/s6_reto3_papelera_test.dart` (4): ciclo eliminar–restaurar con
el mismo `id` y en su posición, restaurar un activo o inexistente no cambia
nada, `MovementRestored` en el bloc y el ciclo completo en la interfaz
(eliminar → Ajustes → Papelera → Restaurar → Billetera).

### Lista de D3 (cierre)

- [x] CRUD por usuario (`users/{uid}/transactions`).
- [x] Reglas verificadas con dos usuarios.
- [x] Estados de carga, vacío y error.
- [x] Formulario validado.
- [x] Eliminación con confirmación.
- [x] Saldo en dominio.
- [x] Lista con claves.
- [x] Pruebas de bloc y de widget.
- [x] `flutter analyze` y pruebas en verde.
- [x] README y evidencias.

## Sesión 5: Cloud Firestore (base de D3)

Los movimientos dejan de vivir en memoria: con Firebase listo, la app usa
**`FirestoreWalletRepository`** (`cloud_firestore`) y cada cuenta tiene su
propia colección. Sin Firebase, el modo local en memoria sigue funcionando
igual. La presentación no cambió: depende solo del contrato `WalletRepository`.

### Modelo

Ruta: **`users/{uid}/transactions/{txId}`**. El `id` del movimiento no se
guarda como campo: es el identificador del documento.

| Campo | Tipo Firestore | Restricción |
|---|---|---|
| `title` | string | 1 a 120 caracteres |
| `category` | string | hasta 60 caracteres |
| `amount` | number | mayor que 0 y hasta 1 000 000 |
| `type` | string | `income` o `expense` |
| `date` | timestamp | fecha del movimiento |

**Por qué una subcolección y no una colección global con un campo `uid`.** La
ruta expresa de quién es el dato: la consulta no necesita filtrar por `uid`
(no se puede olvidar el filtro) y la regla de aislamiento se escribe una sola
vez comparando `request.auth.uid` con el `{uid}` de la ruta.

**Por qué `Timestamp` y no texto.** `Timestamp` ordena y filtra por rango
correctamente; un texto depende del formato y de la zona horaria.

`MovementFirestoreMapper` (`data/mappers`) es la única pieza que conoce el
documento: `toMap` escribe los cinco campos con su tipo y `fromMap` recibe el
`id` del documento y tolera campos faltantes. La entidad `Movement` no importa
`cloud_firestore`.

### Reglas y matriz de acceso

`firestore.rules` exige sesión, compara `request.auth.uid` con el `uid` de la
ruta y valida que el documento tenga **solo** los cinco campos, con su tipo,
longitud, monto y fecha. Se publican con
`firebase deploy --only firestore:rules,firestore:indexes`.

| Caso | Usuario A | Usuario B |
|---|---|---|
| Lee su colección | Permitido | Permitido |
| Lee la colección ajena | Denegado | Denegado |
| Crea un movimiento válido | Permitido | Permitido |
| Crea datos inválidos (monto 0, campo extra, `type` desconocido) | Denegado | Denegado |
| Crea con `createdBy` de otro usuario (Reto 3) | Denegado | Denegado |
| Elimina su movimiento | Permitido | Permitido |
| Sin sesión, cualquier lectura | Denegado | Denegado |

La prueba de aislamiento se hizo con dos cuentas reales y con el simulador de
reglas de Firebase Console (`permission-denied` al leer la colección ajena).

### Índice compuesto

`firestore.indexes.json` declara `transactions (type ASC, date DESC)`, el
índice que necesita una consulta que filtre por tipo y ordene por fecha.
La consulta actual (`orderBy('date', descending: true)`) usa un solo campo y
Firestore la cubre con su índice automático. **Un índice no es caché:** acelera
la consulta en el servidor.

### Repositorio reactivo y caché sin conexión

- `watchSummary()` se agregó al contrato. En Firestore es
  `snapshots().map(_summary)`; en memoria, un `StreamController.broadcast`
  que emite el estado inicial y cada cambio.
- Las operaciones obtienen el `uid` de `FirebaseAuth.currentUser` y, si la
  sesión aún se está restaurando, la esperan (`waitForSession`).
- En Android, Firestore guarda una **caché local** activada por defecto: sin
  conexión, la app muestra los últimos datos leídos y las escrituras quedan en
  cola hasta recuperar la red. La caché no reemplaza a las reglas: cada
  operación se valida cuando llega al servidor.
- La pestaña **Perfil** muestra la tarjeta «Movimientos sincronizados», un
  `StreamBuilder` sobre `watchSummary()` que se actualiza en vivo. El
  `MovementsBloc` sigue siendo el dueño del estado de la billetera.
- Si entra una cuenta distinta a la anterior, `app.dart` recarga el
  `MovementsBloc` para no mostrar los movimientos de la cuenta previa.

### Configuración local de despliegue

`firebase.json` lo genera FlutterFire con datos del proyecto y está en
`.gitignore`. Para publicar reglas e índices se le agrega la sección de
`firebase.firestore.json` (plantilla versionada, sin identificadores):

```json
"firestore": { "rules": "firestore.rules", "indexes": "firestore.indexes.json" }
```

### Pruebas de la sesión (8 nuevas, sin Firebase)

| Archivo | Qué verifica |
|---|---|
| `test/movement_firestore_mapper_test.dart` (5) | `toMap` escribe `Timestamp` y no guarda el `id`; `fromMap` reconstruye el movimiento, convierte montos enteros y usa valores seguros si faltan campos. |
| `test/in_memory_wallet_repository_test.dart` (+3) | `watchSummary` emite el estado inicial y vuelve a emitir tras alta, baja y limpieza. |

### Reto 1 · Consulta por rango de fechas

`watchMonth(DateTime month)` se agregó al contrato. `MonthRange.of(month)`
calcula el intervalo **`[inicio del mes, inicio del mes siguiente)`**: el
límite superior queda fuera, así un movimiento del 1 de diciembre a las 00:00
no se cuenta en noviembre, y `DateTime(año, 13)` resuelve diciembre → enero.

```dart
_transactions(uid)
    .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(range.start))
    .where('date', isLessThan: Timestamp.fromDate(range.end))
    .orderBy('date', descending: true)
    .snapshots()
```

**Índice necesario.** El rango y el orden usan el **mismo campo** (`date`), así
que Firestore resuelve la consulta con su índice automático de un solo campo y
no hace falta declarar otro. Si además se filtrara por tipo
(`where('type', isEqualTo: 'expense')` + rango en `date`), haría falta el
índice compuesto `transactions (type ASC, date DESC)` que ya está en
`firestore.indexes.json`.

En la interfaz, la pestaña **Perfil** muestra la tarjeta «Este mes · …», un
`StreamBuilder` sobre `watchMonth(DateTime.now())`, junto a la de todos los
movimientos. Pruebas: `test/s5_reto1_rango_mes_test.dart` (4): límites del
rango, diciembre → enero, la consulta excluye otros meses y ordena descendente,
y se actualiza solo con altas del mismo mes.

### Reto 2 · Borrado lógico

Eliminar un movimiento ya no borra el documento: `softDelete(movementId)` hace
`update({'deletedAt': Timestamp})` y el `MovementsBloc` lo usa en
`MovementRemoved`. El documento conserva su `id` y todos sus campos.

- **Activos.** `_summary` (Firestore) y `_snapshot` (memoria) descartan los
  movimientos con `deletedAt`, así `loadSummary`, `watchSummary` y
  `watchMonth` solo entregan activos. Se filtra al leer porque
  `where('deletedAt', isNull: true)` no encuentra los documentos que **no
  tienen** el campo, que son todos los creados antes del reto.
- **Papelera.** `loadTrash()` devuelve los movimientos con `deletedAt`, con
  su `id` original: la papelera se puede reconstruir (y restaurar en el
  futuro quitando el campo).
- **Mapper.** `toMap` solo escribe `deletedAt` si existe; `fromMap` lo lee
  como `Timestamp`.
- **Reglas.** `deletedAt` se agregó a `hasOnly` y se valida como
  `timestamp` o ausente. El borrado físico (`delete`) sigue permitido solo al
  dueño, para «vaciar historial».

Pruebas: `test/s5_reto2_borrado_logico_test.dart` (4): desaparece de la lista
pero queda en la papelera con su `id`, `watchSummary` deja de emitirlo, el
mapper escribe y lee `deletedAt`, y `MovementRemoved` hace borrado lógico.

### Reto 3 · Auditoría de escrituras

Cada documento nuevo guarda **`createdAt`**, **`updatedAt`** y **`createdBy`**.

| Operación | Qué escribe el cliente | Qué exige la regla |
|---|---|---|
| Alta (`set` con `toCreateMap`) | `createdAt` y `updatedAt` = `FieldValue.serverTimestamp()`; `createdBy` = `uid` de la sesión | `createdBy == request.auth.uid` y las dos fechas `== request.time` |
| Edición (`update` con `toUpdateMap`) | Campos del movimiento + `updatedAt` del servidor | `createdAt` y `createdBy` iguales a los guardados; `updatedAt == request.time` |
| Borrado lógico (`update`) | `deletedAt` + `updatedAt` del servidor | Igual que la edición |

- **Por qué el cliente no debe poder cambiar `createdBy`.** El cliente es
  código que el usuario controla: cualquiera puede modificar la app o llamar a
  la API REST con su token. Si la regla confiara en el valor enviado, un
  usuario podría registrar movimientos a nombre de otro o borrar la huella de
  quién creó un dato, y la auditoría perdería su valor como prueba. Por eso la
  regla lo compara con `request.auth.uid`, que viene del token firmado por
  Firebase, y en una edición exige que no cambie.
- **Por qué la hora del servidor.** La hora del teléfono se puede cambiar;
  `request.time` no.
- **Documentos anteriores al reto.** No tienen auditoría; las reglas usan
  `get('createdAt', null)` para permitir editarlos sin inventar una fecha.
- **Mapper.** `fromMap` conserva las tres marcas. En la entidad quedan fuera
  de `props`: son metadatos del servidor y no deben hacer que el mismo
  movimiento parezca «cambiado».
- **Interfaz.** El detalle del movimiento muestra «Auditoría: creado,
  modificado y autor (uid)».

Pruebas: `test/s5_reto3_auditoria_test.dart` (4): el alta agrega autor y
fechas del servidor, la edición no envía `createdAt` ni `createdBy`,
`fromMap` conserva las marcas y `copyWith`/`markDeleted` no las pierden.

### Lista de D3

- [x] Colección por usuario operativa (`users/{uid}/transactions`).
- [x] Reglas publicadas y probadas con dos usuarios.
- [x] Mapper y modelo documentados y probados.
- [x] Repositorio con `snapshots()` (`watchSummary`).
- [x] Stream consumido por la interfaz (`StreamBuilder` en Perfil).
- [x] Caché sin conexión explicada.
- [x] Índice compuesto declarado.
- [x] `flutter analyze` sin observaciones y pruebas en verde.

## Sesión 4: navegación protegida con GoRouter (cierre de D2)

La navegación imperativa (`Navigator.push` y el `AuthGate`) se reemplazó por
una **tabla declarativa de rutas** con `go_router ^18.1.3`. Un único guardián
(`redirect`) decide a qué pantalla puede entrar cada usuario.

### Rutas

| Ruta | Nombre | Pantalla | Acceso |
|---|---|---|---|
| `/splash` | `splash` | `SplashPage` (espera mientras se resuelve la sesión) | Pública |
| `/login` | `login` | `LoginPage` | Pública |
| `/register` | `register` | `RegisterPage` | Pública |
| `/home` | `home` | `WalletHomePage` (rama 1 del shell) | Privada |
| `/profile` | `profile` | `ProfilePage` (rama 2 del shell) | Privada |
| `/settings` | `settings` | `SettingsPage` (rama 3 del shell, Reto 3) | Privada |
| `/settings/:section` | `settingsSection` | `SettingsSectionPage` (`tema`, `privacidad`, `acerca`) | Privada |
| `/movement/:id` | `movementDetail` | `MovementDetailPage` (parámetro `id`) | Privada |
| cualquier otra | — | `RouteErrorPage` (`errorBuilder`) | — |

Las rutas viven solo en `lib/core/router/app_routes.dart`; las pantallas
navegan por **nombre** (`goNamed`, `pushNamed`), nunca con cadenas sueltas.

### Matriz de accesos

| Estado | `/login` | `/register` | `/home` | `/profile` | `/movement/tx-001` | Ruta inválida |
|---|---|---|---|---|---|---|
| Sin sesión | Permitido | Permitido | → `/login` | → `/login` | → `/login` | → `/login` |
| Con sesión | → `/home` | → `/home` | Permitido | Permitido | Permitido | Página de error |
| Sesión expirada | Permitido (con aviso) | Permitido | → `/login` | → `/login` | → `/login` | → `/login` |
| Cargando (`AuthLoading`) | Se conserva la ruta actual | | | | | |

`AuthInitial` siempre lleva a `/splash`. No hay bucles: cada estado tiene una
salida distinta y nunca se redirige a la misma ruta.

### `refreshListenable`

`redirect` solo se evalúa cuando cambia la ruta. Para que también reaccione al
**estado de sesión**, `GoRouterRefreshStream` convierte `authBloc.stream` en un
`Listenable`: cada emisión del bloc vuelve a ejecutar el guardián. Así, iniciar
o cerrar sesión navega sin que ninguna pantalla llame a `context.go`. El
adaptador cancela su suscripción en `dispose`.

### `go`, `push` y `pop`

| Método | Qué hace | Dónde se usa |
|---|---|---|
| `go` / `goNamed` | **Reemplaza** la ubicación (la pila se recalcula). | Guardián, página de error, volver al login. |
| `push` / `pushNamed` | **Apila** una pantalla encima de la actual. | Login → registro; billetera → detalle. |
| `pop` | Vuelve a la pantalla anterior de la pila. | Registro y detalle (con `canPop`; si no hay pila, `goNamed`). |

### Decisiones

- El `AppRouter` se crea en `initState` de `_WalletView`, **no en `build`**: si
  no, cada cambio de tema crearía un enrutador nuevo y perdería la pila.
- `StatefulShellRoute.indexedStack` conserva el estado de cada pestaña
  (Billetera y Perfil) con `NavigationBar` y `goBranch`.
- El shell **no protege** nada: el acceso lo decide `redirect` y los datos los
  protege el backend.
- Los mensajes de sesión (errores, «Cerraste sesión.», sesión expirada) se
  muestran desde la raíz con un `scaffoldMessengerKey`: el guardián solo decide.

### Reto 1: enlace profundo `wallet://unsaac/<ruta>`

- `AndroidManifest.xml` declara un `intent-filter` con `scheme="wallet"` y
  `host="unsaac"`, y `flutter_deeplinking_enabled`. Flutter entrega la ruta a
  GoRouter, que la pasa **por el guardián**: el enlace no salta la protección.
- Sin sesión, el guardián guarda la ruta pedida en `/login?from=…`. Al iniciar
  sesión, vuelve a ella. `_safeFrom` solo acepta rutas internas (una `/`, no
  `//sitio.com`) y nunca login, registro o splash: evita redirecciones abiertas
  y bucles.
- Probarlo en el emulador (con la app instalada):

  ```bash
  adb shell am start -a android.intent.action.VIEW -d "wallet://unsaac/movement/tx-001" pe.edu.unsaac.wallet_unsaac
  ```

  Con sesión abre el detalle; sin sesión, el login, y después de entrar, el detalle.
- Pruebas: `test/s4_reto1_enlace_test.dart` (3).

### Reto 2: sesión expirada en `/profile`

- Cuando `authStateChanges` emite `null` sin que el usuario lo pidiera, el
  `AuthBloc` emite `AuthUnauthenticated(reason: expired)`. `refreshListenable`
  reevalúa el guardián y lleva a `/login?from=/profile`; al volver a entrar,
  el usuario regresa al perfil.
- Los mensajes son distintos: **«Cerraste sesión.»** (sin acción) frente a
  **«Tu sesión expiró…»** con **Volver a iniciar sesión**. Tras un cierre
  voluntario no se recuerda la ruta anterior.
- **¿Por qué el token no se guarda en la app?** Firebase Auth gestiona el ID
  token (vida corta, ~1 h) y el token de actualización en el almacenamiento
  seguro de su SDK, y los renueva solo. Si la app copiara el token en
  `shared_preferences` o en un estado, quedaría en texto plano, podría
  sobrevivir a un cierre de sesión o a una revocación en el servidor, y
  cualquiera con acceso al dispositivo o a un respaldo podría reutilizarlo.
  La app solo escucha `authStateChanges`; la autorización real la decide el
  backend al validar el token en cada petición (OWASP).
- Demostración en el emulador: `flutter run --dart-define=SIMULAR_EXPIRACION=true`,
  entrar con `estudiante@unsaac.edu.pe` / `wallet123`, ir a **Perfil** y esperar 15 s.
- Pruebas: `test/s4_reto2_sesion_expirada_test.dart` (3).

### Reto 3: ruta de ajustes con parámetro

- Tercera rama del shell (**Ajustes**) con la subruta `/settings/:section`.
  `SettingsPage` navega con `goNamed('settingsSection', pathParameters: …)`.
- El parámetro llega como texto libre (cualquiera puede escribir la URL), así
  que se valida con `SettingsSection.tryParse`: `tema`, `privacidad` o
  `acerca`. Un valor inválido muestra «Sección no válida» con salida, sin fallar.
- `StatefulShellRoute.indexedStack` mantiene el estado de las **tres** ramas:
  si se sale de `/settings/privacidad` a la billetera y se vuelve, se regresa a
  la misma subruta.
- Pruebas: `test/s4_reto3_ajustes_test.dart` (2: navegación y parámetro inválido).

### Pruebas de navegación (`test/navigation_test.dart`)

| # | Prueba |
|---|---|
| 1 | Sin sesión, una ruta privada redirige al login. |
| 2 | Con sesión, el login redirige a la billetera. |
| 3 | El cierre de sesión desde perfil vuelve al login. |
| 4 | El detalle recibe el identificador por parámetro de ruta. |
| 5 | Una ruta inexistente muestra la página de error. |

```bash
flutter test test/navigation_test.dart   # +5: All tests passed!
```

### Lista de D2

- [x] Registro, acceso y cierre funcionan.
- [x] Sesión persistente al reiniciar.
- [x] Rutas protegidas con `redirect`.
- [x] `refreshListenable` conectado.
- [x] Shell con navegación inferior.
- [x] Detalle con parámetro.
- [x] Página de error.
- [x] Cinco pruebas de navegación.
- [x] Suite completa y `flutter analyze` en verde.
- [x] README, matriz de accesos y sin credenciales.

## Sesión 3: autenticación con Firebase (avance de D2)

La billetera está protegida: al abrir la app, el guardián de rutas (desde la
Sesión 4; en la Sesión 3 era el `AuthGate`) muestra el
acceso o la billetera según la sesión. El **`AuthBloc`** gobierna la sesión y
se prueba sin Firebase.

| Requisito | Valor |
|---|---|
| Proveedor de Authentication | **Email/Password** (Firebase Console → Authentication → Sign-in method) |
| `applicationId` (Android) | `pe.edu.unsaac.wallet_unsaac` |
| Dependencia nueva | `firebase_auth: ^7.0.1` (con `firebase_core: ^5.1.0`) |
| SHA-1 | No se necesita para Email/Password |

### Configurar Firebase Authentication

1. Completar «Configurar Firebase» (más abajo) para tener `lib/firebase_options.dart` con claves reales **solo en local**.
2. En Firebase Console, abrir el **mismo** proyecto que figura como `projectId` en `firebase_options.dart`.
3. **Authentication → Sign-in method → Email/Password → Habilitar → Guardar.**
4. `flutter run`: registrar una cuenta, cerrar la app y volver a abrirla. La sesión se conserva porque Firebase la restaura y `authStateChanges` la emite al arrancar.

### Modo local (sin Firebase)

Si `firebase_options.dart` tiene los marcadores `REEMPLAZAR_...`, la app usa
`InMemoryAuthRepository`: la pantalla de acceso muestra el aviso «Modo local»
con la cuenta de demostración **`estudiante@unsaac.edu.pe` / `wallet123`**. Las
cuentas creadas en este modo viven solo en memoria y se pierden al cerrar la app.
No es autenticación real.

### Arquitectura

```text
lib/features/auth/
├── domain/      # AuthUser, AuthException/AuthMessages, contrato AuthRepository (sin firebase_auth)
├── data/        # firebase_auth_error_mapper, FirebaseAuthRepository, InMemoryAuthRepository
└── presentation/
    ├── blocs/auth/   # auth_event, auth_state, auth_bloc
    ├── pages/        # splash_page, login_page, register_page
    ├── utils/        # auth_validators
    └── widgets/      # auth_form_field, auth_scaffold
```

- `AuthStarted` conecta `authStateChanges()` con `emit.forEach`: la sesión persistida se refleja sola.
- El guardián (antes el `AuthGate`) **ignora `AuthLoading`**: el formulario no se desmonta mientras se envía.
- Si falla el cierre de sesión, el bloc **conserva al usuario** y muestra el error (no miente mostrando el login).
- La contraseña viaja en el evento hasta el bloc; **nunca** se guarda en un estado ni en disco.

### Errores y mensajes

| Código de Firebase | Mensaje que ve el usuario |
|---|---|
| `invalid-email` | El correo no tiene un formato válido. |
| `user-not-found`, `wrong-password`, `invalid-credential` | Correo o contraseña incorrectos. *(mismo texto: no revela si la cuenta existe)* |
| `user-disabled` | Esta cuenta está deshabilitada. Contacta al administrador. |
| `email-already-in-use` | Ya existe una cuenta con este correo. |
| `weak-password` | La contraseña es demasiado débil. Usa al menos 6 caracteres. |
| `operation-not-allowed` | El acceso con correo y contraseña no está habilitado en Firebase. |
| `too-many-requests` | Demasiados intentos. Espera unos minutos y vuelve a intentarlo. |
| `network-request-failed` | No se pudo conectar. Revisa tu conexión a Internet. |
| otro | Ocurrió un error inesperado. Inténtalo de nuevo. |

### Pruebas de autenticación

| Archivo | Pruebas | Qué verifica |
|---|---|---|
| `auth_bloc_test.dart` | 9 | Estado inicial, sesión persistida (con y sin usuario), acceso correcto y fallido, registro correcto y con correo existente, cierre y cierre fallido. |
| `auth_units_test.dart` | 8 | Validadores, traducción de códigos de Firebase e igualdad de estados. |
| `auth_widget_test.dart` | 5 | Formulario vacío, acceso que abre la billetera, mensaje de error, confirmación del registro y cierre de sesión. |
| `helpers/fake_auth_repository.dart` | — | Doble de prueba: stream y resultados controlados, sin Firebase. |

Las pruebas de la billetera (Sesiones 1 y 2) arrancan autenticadas con
`helpers/signed_in_auth.dart`.

### Retos de la Sesión 3

| Reto | Rama | Qué se implementó | Decisión documentada |
|---|---|---|---|
| 1. Recuperar contraseña | `reto-1-s3` | `sendPasswordResetEmail` en el contrato y ambos repositorios; evento `AuthPasswordResetRequested`; enlace «¿Olvidaste tu contraseña?» con diálogo. | El mensaje es **genérico** («Si el correo está registrado…») y es el mismo cuando Firebase responde que el correo no existe: no revela qué cuentas están registradas. Solo red, formato o exceso de intentos se informan como error. |
| 2. Perfil con nombre | `reto-2-s3` | `AuthUser.visibleName`, `initial` y `copyWith` (sin `uid` ni `email`); `updateDisplayName` + `reload`; evento `AuthDisplayNameChanged`; saludo y avatar con `BlocSelector`. | No se emite `AuthLoading` al cambiar el nombre (la billetera no se desmonta). Un nombre vacío se rechaza en el bloc sin llamar al repositorio. El stream conserva el estado si llega el mismo `uid`, para no perder el nombre actualizado. |
| 3. Mensajes de sesión | `reto-3-s3` | `SignOutReason { none, userRequested, expired }` en `AuthUnauthenticated`; bandera `_logoutInProgress`; SnackBar con «Volver a iniciar sesión» (`AuthReauthenticationRequested`). | Si `authStateChanges` emite `null` sin que el usuario lo pidiera, la sesión expiró (token revocado, cuenta deshabilitada). La bandera distingue ambos casos sin depender del orden en que llegan el stream y el `signOut`. |

Demostración de la expiración (modo local, 15 s después de entrar):

```bash
flutter run --dart-define=SIMULAR_EXPIRACION=true   # estudiante@unsaac.edu.pe / wallet123
```

| Archivo de prueba | Pruebas |
|---|---|
| `s3_reto1_recuperacion_test.dart` | 4 |
| `s3_reto2_perfil_test.dart` | 6 |
| `s3_reto3_expiracion_test.dart` | 6 |

### Lista de verificación de D2 parcial

- [x] Registro, acceso y cierre funcionan con Firebase real o modo local.
- [x] La sesión persiste al reiniciar la app (con Firebase).
- [x] El acceso o la billetera se muestran según el estado de sesión.
- [x] Los errores tienen mensajes comprensibles y estables.
- [x] Pruebas del bloc y de widget.
- [x] `flutter analyze` y `flutter test` en verde.
- [x] README con configuración y modo local.
- [x] Sin contraseñas, tokens ni credenciales en el repositorio.

## Requisitos

- Flutter 3.41 o superior (verificado con 3.47.5) y Dart 3.11 o superior.
- Android Studio con Android SDK y un emulador, o un dispositivo con
  depuración USB.
- Si Gradle pide un NDK que no está instalado, instalarlo desde
  *SDK Manager → SDK Tools → NDK (Side by side)*. Este proyecto fija
  `ndkVersion = "30.0.16248370"` en `android/app/build.gradle.kts`.
- Git. Para conectar Firebase: cuenta de Google, Node.js y Firebase CLI.

## Puesta en marcha

```bash
git clone https://github.com/HUALWILL-ia/wallet-unsaac-huanca-alcca.git
cd wallet-unsaac-huanca-alcca
flutter pub get
flutter analyze
flutter test
flutter run
```

La app abre con saldo `S/ 1,274.60` y siete movimientos. **Ingreso** y
**Egreso** registran un movimiento de demostración, el ícono de papelera de
cada fila lo elimina, el lápiz lo edita (Reto 1), el selector **Todos /
Ingresos / Egresos** filtra la lista (Reto 4) y el menú ⋮ → **Vaciar
historial** borra todo tras una confirmación.

Modos de demostración de errores (no necesitan red ni Firebase):

```bash
flutter run --dart-define=SIMULAR_ERROR=carga   # la primera carga falla
flutter run --dart-define=SIMULAR_ERROR=alta    # la primera escritura falla (Retos 2 y 3)
```

## Configurar Firebase

El repositorio **no contiene credenciales**: `lib/firebase_options.dart` se
publica como plantilla con marcadores `REEMPLAZAR_...`. Con la plantilla, la app
arranca en modo local y la tarjeta inferior dice «Firebase: no configurado».
Para conectarla a un proyecto propio:

1. Crear (o elegir) un proyecto en <https://console.firebase.google.com/>.
2. Instalar las herramientas y autenticarse:

   ```bash
   npm install -g firebase-tools
   firebase login
   flutter pub global activate flutterfire_cli
   ```

3. Generar la configuración (registra la app Android si no existe):

   ```bash
   flutter pub global run flutterfire_cli:flutterfire configure \
     --platforms=android --android-package-name=pe.edu.unsaac.wallet_unsaac
   ```

4. Si FlutterFire modifica `android/settings.gradle.kts` y
   `android/app/build.gradle.kts` para usar `google-services.json`, **revertir
   esos cambios** (`git restore android/`): la app recibe las opciones desde
   `firebase_options.dart` y el JSON está excluido del repositorio, así que un
   clon nuevo no compilaría.
5. `flutter run` → la tarjeta debe decir «Firebase: conectado».
6. **No versionar las credenciales.** Para que Git ignore el archivo local con
   claves reales sin borrar la plantilla publicada:

   ```bash
   git update-index --skip-worktree lib/firebase_options.dart
   ```

   (Para deshacerlo: `git update-index --no-skip-worktree lib/firebase_options.dart`.)

`.gitignore` excluye `google-services.json`, `GoogleService-Info.plist`,
`firebase.json`, `key.properties`, `*.jks`, `*.keystore` y
`serviceAccountKey.json`.

## Estructura y regla de dependencia

```text
lib/
├── main.dart              # Firebase y tema guardado antes de runApp
├── app.dart               # RepositoryProvider → BlocProviders → MaterialApp
├── core/                  # tema, configuración de Firebase, utilidades
└── features/wallet/
    ├── domain/            # Movement, WalletSummary (Equatable), WalletRepository
    ├── data/repositories/ # InMemoryWalletRepository, FlakyWalletRepository
    └── presentation/
        ├── blocs/movements/  # movements_event, movements_state, movements_bloc
        ├── cubit/            # privacy_cubit (Sesión 1)
        ├── pages/            # wallet_home_page
        └── widgets/          # balance_card, movement_tile, ...
```

**Regla de dependencia:** `presentation → domain ← data`. El dominio no importa
Flutter, Firebase ni la capa de datos. El bloc depende del contrato
`WalletRepository`, nunca de `InMemoryWalletRepository`; la implementación
concreta solo se nombra en `app.dart` y `main.dart`.

## Flujo BLoC de movimientos

```text
Interfaz ──evento──▶ MovementsBloc ──operación──▶ WalletRepository
   ▲                      │
   └────── estado ◀───────┘
```

| Eventos (`sealed MovementsEvent`) | Qué pide |
|---|---|
| `MovementsStarted` | Carga inicial (también el botón Reintentar). |
| `MovementAdded(movement)` | Registrar un movimiento. |
| `MovementRemoved(movementId)` | Eliminar un movimiento (idempotente). |
| `MovementsCleared` | Vaciar el historial. |
| `MovementUpdated(movement)` | Reemplazar un movimiento editado (Reto 1). |
| `MovementsFilterChanged(filter)` | Cambiar el filtro por tipo (Reto 4). |

| Estados (`sealed MovementsState`) | Vista |
|---|---|
| `MovementsInitial` / `MovementsLoading` | Indicador de progreso. |
| `MovementsReady(summary, isSaving, filter)` | Saldo, acciones y lista; «Guardando…» si `isSaving`. |
| `MovementsFailure(message, summary)` | Sin `summary`: vista de error. Con `summary`: lista + SnackBar. |

Decisiones:

1. **Eventos explícitos en lugar de métodos de un Cubit.** Cada intención
   queda nombrada y tipada; el bloc registra un manejador por evento y las
   pruebas pueden enviar exactamente lo que enviaría la interfaz.
2. **El repositorio devuelve el resumen actualizado.** El bloc no vuelve a
   leer ni calcula totales: el saldo se calcula en `WalletSummary` (dominio).
3. **Solo la carga inicial emite `MovementsLoading`.** En alta, baja y
   limpieza la lista ya está visible; reemplazarla por un indicador de pantalla
   completa sería peor experiencia.
4. **Igualdad por valor (`Equatable`) en entidades y estados.** Permite que
   el bloc no emita un estado idéntico al actual (prueba «no emite si el
   resumen no cambia»).
5. **`emit.isDone` antes y después de cada `await`.** Si el bloc se cierra
   mientras espera al repositorio, no se emite y se evita un `StateError`.
6. **Vista inmutable del repositorio.** `_snapshot()` entrega
   `List.unmodifiable`, y el constructor copia la semilla con `List.of` para
   que una prueba no contamine a otra.

## Retos

| Reto | Rama | Qué se implementó | Decisión documentada |
|---|---|---|---|
| 1. Edición | `reto-1` | `Movement.copyWith` (sin `id`), `MovementUpdated`, `updateMovement`, formulario con validación. | `copyWith` no acepta `id`: si cambiara, la edición crearía otro movimiento. El repositorio reemplaza en la misma posición y es idempotente. |
| 2. Guardado visible | `reto-2` | `isSaving` en `MovementsReady` con `copyWith` y `props`; «Guardando…» con `LinearProgressIndicator`. | Si el alta falla se emite `MovementsFailure`: una copia de Ready ocultaría que el movimiento no se guardó. Los botones se desactivan mientras guarda para evitar dobles altas. |
| 3. Error visible | `reto-3` | `BlocListener` con `listenWhen`, SnackBar con «Reintentar» (`MovementsStarted`), repositorio inyectable en `WalletApp`. | `MovementsFailure` guarda el último resumen visible: así la pantalla distingue un fallo de carga inicial (vista de error) de uno de alta/baja (lista + SnackBar) sin banderas extra. |
| 4. Filtro | `reto-4` | `MovementFilter`, `filter` y `visibleMovements` en Ready, `MovementsFilterChanged`, `SegmentedButton`. | El filtro es estado de presentación, no del dominio. `BlocSelector` reconstruye solo la lista y `buildWhen` evita reconstruir la tarjeta de saldo. Tras un error vuelve a «Todos». |

Accesibilidad: tooltips descriptivos en editar, eliminar y cada segmento del
filtro; `Semantics(liveRegion: true)` anuncia «Guardando…» a los lectores de
pantalla.

## Pruebas

| Archivo | Pruebas | Qué verifica |
|---|---|---|
| `movements_bloc_test.dart` | 9 | Estado inicial, carga, **alta**, **baja**, supresión de estado repetido, limpieza y errores de lectura, alta y baja. |
| `movements_state_test.dart` | 5 | Igualdad por valor de `Movement`, `WalletSummary` y estados. |
| `movements_page_test.dart` | 5 | Pantalla: carga → lista, error → Reintentar, Ingreso, eliminar y vaciar con diálogo. |
| `reto1_edicion_test.dart` | 7 | `copyWith` conserva el id, posición y saldo tras editar, id inexistente, error y formulario. |
| `reto2_guardado_test.dart` | 6 | Secuencia `[Ready(isSaving: true), Ready(isSaving: false)]`, sin emisiones repetidas, error e indicador en pantalla. |
| `reto3_error_visible_test.dart` | 5 | Fallo con resumen, fallo de carga inicial, reintento, SnackBar único y botón Reintentar. |
| `reto4_filtro_test.dart` | 7 | Filtros ingresos, egresos y todos (saldo intacto), filtro conservado al agregar, evento ignorado sin lista y widget. |
| `in_memory_wallet_repository_test.dart` | 1 | Totales de los datos de demostración. |
| `wallet_summary_test.dart`, `money_format_test.dart` | 5 | Cálculos del dominio y formato (Sesión 1). |
| `theme_*`, `seed_color_test.dart`, `privacy_*`, `widget_test.dart` | 25 | Retos de la Sesión 1. |

Las tres pruebas obligatorias de D1 son *inicia en MovementsInitial*, *emite el
resumen con el movimiento nuevo al agregar* y *emite el resumen sin el
movimiento al eliminar*.

```bash
flutter test test/movements_bloc_test.dart   # +9: All tests passed!
flutter test                                 # todas las pruebas
```

## Errores frecuentes

| Síntoma | Causa | Solución |
|---|---|---|
| La prueba espera `[Loading, Ready]` en un alta y falla | El alta no emite `Loading` por diseño | Esperar solo `[Ready]`. |
| El bloc emite dos estados iguales | Falta un campo en `props` | Completar `Equatable` en entidad y estado. |
| `ProviderNotFoundException` al crear el bloc | `BlocProvider` por encima de `RepositoryProvider` | Respetar el orden de `app.dart`. |
| «Firebase: no configurado» | `firebase_options.dart` con marcadores | Ejecutar `flutterfire configure`. |
| Gradle: *did not install NDK* | Falta la versión de NDK pedida | Instalar una NDK y fijarla con `ndkVersion`. |
| La prueba de widget se cuelga | Latencia del repositorio en la prueba | Usar `InMemoryWalletRepository(latency: Duration.zero)`. |

## Historial y ramas

- `main`: versión entregada. `sesion-02`: taller de la sesión.
- `reto-1` … `reto-4`: un reto por rama, integrado con un commit descriptivo.
- `sesion-03`: autenticación (avance de D2); `reto-1-s3` … `reto-3-s3`.
- Etiqueta `sesion-03-d2-avance`.
- `sesion-04`: navegación con GoRouter (cierre de D2). Etiqueta `sesion-04-d2`.
- Etiquetas: `sesion-01-retos` (Sesión 1) y `sesion-02-d1` (D1).

## Uso de IA

Usé Claude (Anthropic) como asistente para guiar los pasos, proponer código y
pruebas, diagnosticar errores del entorno y redactar documentación. Revisé el
código, lo ejecuté en el emulador y verifiqué `flutter analyze` y `flutter test`
antes de cada commit; puedo explicar cada archivo del repositorio.

## Referencias

- Angelov, F. (2026). *bloc_test* [Paquete de software]. pub.dev. https://pub.dev/packages/bloc_test
- Bloc Library. (s. f.). *Bloc library documentation*. https://bloclibrary.dev/
- Collantes Valer, Y. (2026). *Guía de aplicación — Sesión 2: Primer flujo BLoC y pruebas unitarias* [Material de curso]. UNSAAC.
- Google. (2026). *Firebase documentation*. https://firebase.google.com/docs
- Google. (2026). *Testing Flutter apps*. https://docs.flutter.dev/testing/overview
