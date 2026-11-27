# Wallet UNSAAC — Sesión 2: flujo BLoC de movimientos (entregable D1)

Aplicativo de finanzas personales del curso **Desarrollo de Software II
(IF616BIN)**, Escuela Profesional de Ingeniería Informática y de Sistemas,
UNSAAC. Autor: **Jhon William Huanca Alcca** (código 225421).

Sobre el proyecto de la Sesión 1 (arquitectura por capas, `ThemeCubit`, tema
persistente, saldo privado y color semilla), la Sesión 2 agrega un
**`MovementsBloc`** con eventos y estados sellados, un repositorio con alta,
baja y limpieza, una pantalla sin lógica de negocio y pruebas con `bloc_test`.
Los datos siguen siendo de demostración en memoria; Firestore llega en la
Sesión 5.

## Estado verificado

| Verificación | Resultado |
|---|---|
| `flutter --version` | Flutter 3.47.5 · Dart 3.13.4 (canal estable) |
| `flutter analyze` | Sin observaciones |
| `flutter test` | 50 pruebas aprobadas (ver tabla de pruebas) |
| Plataforma | Android (`applicationId` `pe.edu.unsaac.wallet_unsaac`) |

> **Punto de partida distinto a 13 pruebas.** La guía espera 13 pruebas al
> empezar la sesión; este proyecto partió de **39** porque ya incluía los
> cuatro retos de la Sesión 1. Las 8 pruebas del antiguo `BalanceCubit` (Reto 3
> de la Sesión 1) se retiraron porque el `MovementsBloc` asumió esa
> responsabilidad; su comportamiento (carga, error, reintento) quedó cubierto
> por las pruebas nuevas.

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
cada fila lo elimina y el menú ⋮ → **Vaciar historial** borra todo tras una
confirmación.

Modos de demostración de errores (no necesitan red ni Firebase):

```bash
flutter run --dart-define=SIMULAR_ERROR=carga   # la primera carga falla
flutter run --dart-define=SIMULAR_ERROR=alta    # la primera escritura falla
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

| Estados (`sealed MovementsState`) | Vista |
|---|---|
| `MovementsInitial` / `MovementsLoading` | Indicador de progreso. |
| `MovementsReady(summary)` | Saldo, acciones y lista. |
| `MovementsFailure(message)` | Mensaje y botón Reintentar. |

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

## Pruebas

| Archivo | Pruebas | Qué verifica |
|---|---|---|
| `movements_bloc_test.dart` | 9 | Estado inicial, carga, **alta**, **baja**, supresión de estado repetido, limpieza y errores de lectura, alta y baja. |
| `movements_state_test.dart` | 5 | Igualdad por valor de `Movement`, `WalletSummary` y estados. |
| `movements_page_test.dart` | 5 | Pantalla: carga → lista, error → Reintentar, Ingreso, eliminar y vaciar con diálogo. |
| `in_memory_wallet_repository_test.dart` | 1 | Totales de los datos de demostración. |
| `wallet_summary_test.dart`, `money_format_test.dart` | — | Cálculos del dominio y formato (Sesión 1). |
| `theme_*`, `seed_color_test.dart`, `privacy_*`, `widget_test.dart` | — | Retos de la Sesión 1. |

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
- Etiquetas: `sesion-01-retos` (Sesión 1) y `sesion-02-d1` (este entregable).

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
