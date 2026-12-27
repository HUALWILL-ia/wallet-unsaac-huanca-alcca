# Integración continua — Sesión 10 · Reto 2

Archivo: `.github/workflows/ci.yml` (GitHub Actions).

## Trabajos

| Trabajo | Cuándo | Qué hace |
|---|---|---|
| `quality` | Cada push y pull request | `flutter pub get`, `flutter analyze`, `flutter test --coverage`; resumen de cobertura en la página del run y `lcov.info` como artefacto |
| `rules` | Cada push y pull request | Node 22 + JDK 21: `npm ci` y `npm test` en `firestore-tests/` (13 reglas con el emulador) |
| `secrets` | Cada push y pull request | gitleaks 8.21.2 sobre **todo** el historial (`fetch-depth: 0`) |
| `release` | Solo a mano (*Run workflow*) o con una etiqueta `v*`, y si los tres anteriores pasan | Arma la firma desde secretos, `flutter build appbundle --release --obfuscate --split-debug-info=build/symbols` y guarda el AAB y los símbolos 7 días |

El AAB no se genera en cada push. En un repositorio **público**, cualquier
persona con sesión en GitHub puede descargar los artefactos, y los símbolos
no deben quedar públicos. Por eso `release` es manual y sus artefactos
duran 7 días.

## Secretos

*Settings → Secrets and variables → Actions → New repository secret.* GitHub
los guarda cifrados y los oculta (`***`) si aparecen en un log.

| Secreto | Contenido | Cómo obtenerlo (PowerShell) |
|---|---|---|
| `KEYSTORE_BASE64` | `wallet-unsaac.jks` en base64 | `[Convert]::ToBase64String([IO.File]::ReadAllBytes("android\keystore\wallet-unsaac.jks")) \| Set-Clipboard` |
| `KEYSTORE_PASSWORD` | Contraseña del almacén | La del keystore |
| `KEY_PASSWORD` | Contraseña de la clave | La de la clave |
| `KEY_ALIAS` | `wallet-unsaac` | — |
| `FIREBASE_OPTIONS_BASE64` | `firebase_options.dart` real en base64 (opcional) | `[Convert]::ToBase64String([IO.File]::ReadAllBytes("C:\dev\firebase_options.real.dart")) \| Set-Clipboard` |

- **base64 no cifra**: solo permite guardar un binario como texto. La
  protección la da el almacén de secretos de GitHub.
- Sin `KEYSTORE_BASE64`, el AAB se firma con la clave de depuración y el run
  muestra un aviso: sirve para comprobar que compila, no para Play.
- Sin `FIREBASE_OPTIONS_BASE64`, el AAB usa la plantilla `REEMPLAZAR_...` y la
  app arranca en modo local.
- Al terminar, el paso «Borrar credenciales del runner» elimina
  `key.properties` y el `.jks`, aunque el build falle.
- Los secretos **no** llegan a los pull requests que vienen de forks.

## Entorno limpio

Cada run empieza en una máquina Ubuntu nueva, con Flutter 3.47.5 fijado en
`FLUTTER_VERSION`. Si compila ahí, no depende de nada instalado en el equipo
del desarrollador. Así se detecta, por ejemplo, un archivo que existe en local
pero que no se subió.
