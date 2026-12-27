# Cobertura de pruebas — Sesión 9 (D5)

## Cómo se genera

```bash
flutter test --coverage              # 244 pruebas → coverage/lcov.info
dart run tool/coverage_summary.dart  # resumen en Markdown (funciona en Windows)
```

`coverage/` está en `.gitignore`: el reporte se regenera, no se versiona.

## Resumen (27/12/2026, rama `sesion-09`)

| Alcance | Archivos | Líneas | Cubiertas | Cobertura |
|---|---|---|---|---|
| Todo `lib/` cargado por las pruebas | 79 | 3129 | 2733 | **87.3 %** |
| Sin archivos de Firebase nativo | 77 | 3010 | 2733 | **90.8 %** |

## Por capa (sin Firebase nativo)

| Capa | Archivos | Líneas | Cobertura |
|---|---|---|---|
| Dominio | 14 | 273 | 91.6 % |
| Blocs y cubits | 13 | 351 | 84.3 % |
| Datos (repositorios y mappers) | 11 | 411 | 88.1 % |
| Pantallas y widgets | 28 | 1716 | 92.2 % |
| Núcleo (core, app, router) | 11 | 259 | 93.8 % |

## Archivos con menos cobertura (≥ 10 líneas)

| Archivo | Líneas | Cobertura | Lectura |
|---|---|---|---|
| `lib/features/wallet/presentation/blocs/movements/movements_event.dart` | 22 | 40.9 % | Lo no cubierto son los `props` de Equatable y eventos que nunca se comparan; no es lógica. |
| `lib/features/auth/presentation/blocs/auth/auth_event.dart` | 17 | 47.1 % | Igual que el anterior. |
| `lib/core/config/firebase_status.dart` | 14 | 50.0 % | Ramas de `failed(...)` que solo ocurren al arrancar con Firebase roto. |
| `lib/features/wallet/data/repositories/flaky_wallet_repository.dart` | 34 | 55.9 % | Repositorio de demostración de errores; las pruebas usan solo la falla de carga. |
| `lib/features/wallet/presentation/pages/movement_detail_page.dart` | 72 | 65.3 % | Ramas de diseño (ingreso o egreso, con o sin auditoría). |
| `lib/features/auth/data/repositories/in_memory_auth_repository.dart` | 53 | 66.0 % | Modo local; el registro y la expiración se prueban, la recuperación local no. |
| `lib/features/navigation/presentation/pages/settings_page.dart` | 67 | 68.7 % | Opciones de ajustes poco críticas. |
| `lib/features/auth/presentation/pages/register_page.dart` | 54 | 74.1 % | Validaciones del formulario cubiertas; faltan ramas de error del registro. |
| `lib/features/auth/presentation/blocs/auth/auth_bloc.dart` | 110 | 78.2 % | Faltan ramas de `Exception` genérica (no `AuthException`) en registro y recuperación. |

## Cómo leer estos números

- `lcov` solo lista los archivos que alguna prueba **carga**. `main.dart` y
  `firebase_options.dart` no figuran ni como cubiertos ni como no cubiertos:
  el 87.3 % es sobre los 79 archivos cargados.
- La cobertura mide líneas ejecutadas, no comportamientos. Un 90 % no
  garantiza que estén probados los casos límite. Por eso la suite se revisó
  por comportamiento: caminos de error del clima y del tipo de cambio,
  sesión expirada, reglas de Firestore (Reto 1) y división por cero del
  panel.
- **Prioridad**, si se busca subirla: las ramas de error de `auth_bloc.dart`
  (es un bloc crítico) y las de registro. Los `props` de eventos y las ramas
  de diseño no se persiguen: agregan pruebas sin agregar confianza.

## Excluidos del segundo total

| Archivo | Motivo |
|---|---|
| `lib/main.dart` | Arranque real (Firebase y SharedPreferences nativos). |
| `lib/firebase_options.dart` | Configuración generada por FlutterFire. |
| `lib/core/config/firebase_bootstrap.dart` | `Firebase.initializeApp` nativo. |
| `lib/features/auth/data/repositories/firebase_auth_repository.dart` | Firebase Auth real; cubierto por la prueba manual. |
| `lib/features/wallet/data/repositories/firestore_wallet_repository.dart` | Firestore real; cubierto por la prueba manual y las reglas (Reto 1). |
