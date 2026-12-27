# Manual técnico — Wallet UNSAAC 10.0.0

## 1. Arquitectura
Capas por *feature* (`lib/features/<x>/{domain,data,presentation}`):
- **Dominio** en Dart puro: entidades, contratos de repositorio, calculadoras y fallos.
- **Datos:** Firestore, Firebase Auth, Open-Meteo y ExchangeRate-API (`http`), y repositorios en memoria para el modo local.
- **Presentación:** BLoC/Cubit (`flutter_bloc`), pantallas y widgets. La navegación usa `go_router` con `StatefulShellRoute` y un guardián de sesión.

| Feature | Bloc / Cubit | Fuente |
|---|---|---|
| auth | `AuthBloc` | Firebase Auth / memoria |
| wallet | `MovementsBloc` (reactivo, `emit.forEach`) | Firestore `users/{uid}/transactions` / memoria |
| weather | `WeatherBloc` + caché | Open-Meteo + `shared_preferences` |
| rates | `RatesBloc` | ExchangeRate-API (abierta o con Bearer) |
| dashboard | — (cálculo en el dominio) | `MovementsBloc` |
| theme / profile | `ThemeCubit`, `PrivacyCubit` | `shared_preferences` |

## 2. Configuración
| Elemento | Dónde | Notas |
|---|---|---|
| Firebase | `lib/firebase_options.dart` | En git es una plantilla `REEMPLAZAR_...`; la real es local (`--skip-worktree`). Sin claves, la app arranca en modo local |
| Reglas | `firestore.rules` | Aislamiento por `uid`, validación y auditoría; se prueban en `firestore-tests/` |
| URL y claves de API | `--dart-define` (`lib/core/config/api_config.dart`) | `OPEN_METEO_BASE_URL`, `EXCHANGE_RATE_API_KEY`, … |
| Firma | `android/key.properties` (local) | Plantilla en `android/key.properties.example` |
| Versión | `pubspec.yaml` | `10.0.0+10` |

## 3. Comandos
```bash
flutter pub get
flutter analyze
flutter test                                        # unitarias, bloc y widget
flutter test --coverage && dart run tool/coverage_summary.dart
flutter test integration_test/app_test.dart -d <emulador>
cd firestore-tests && npm install && npm test       # reglas (Node 22+, JDK 21+)
dart compile exe benchmark/dashboard_benchmark.dart -o build/bench.exe
flutter build appbundle --release --obfuscate --split-debug-info=build/symbols
```

## 4. Pruebas
Pirámide: unitarias (dominio, mappers, calculadoras), bloc (con `bloc_test` y `mocktail`), widget, una de integración (acceso → billetera → panel) y 13 de reglas con el emulador. La cobertura y su lectura están en `docs/cobertura.md`.

## 5. Seguridad
Ver `docs/seguridad.md` (hallazgos H1–H6) y `docs/escaneo_secretos.md` (gitleaks y rotación). Antes de cada push: `gitleaks git . --redact`.

## 6. Publicación
Ver `docs/publicacion.md`, `docs/ficha_play.md` y `docs/checklist_publicacion.md`.
