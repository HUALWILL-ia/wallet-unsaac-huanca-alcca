# Revisión de seguridad antes de la entrega — Sesión 9 (D5)

Revisión del repositorio en la rama `sesion-09`, contrastada con la
*Firebase security checklist* (Google, 2026) y el MASVS de OWASP (OWASP
Foundation, 2026).

## Checklist

| Área | Verificación | Estado | Evidencia |
|---|---|---|---|
| Auth | Inicio y cierre de sesión funcionan; la expiración se detecta | ✔ | Pruebas `mocktail_auth_bloc_test.dart` y `auth_widget_test.dart` (S3) |
| Auth | Mensajes de error genéricos (no revelan si una cuenta existe) | ✔ | Recuperación de contraseña, S4 · Reto 1 |
| Firestore | Reglas exigen `request.auth != null` | ✔ | `firestore.rules`, función `signedIn()` |
| Firestore | Aislamiento por usuario: `request.auth.uid == uid` de la ruta | ✔ | Función `owns(uid)` en todas las reglas |
| Firestore | Campos y tipos validados en `transactions` | ✔ | `validTransaction`: `hasOnly`, tipos, tamaños y montos |
| Firestore | Auditoría con hora del servidor y autor | ✔ | `validCreateAudit` / `validUpdateAudit` (S6 · Reto 3) |
| Firestore | Reglas publicadas, no en modo de prueba | ✔ | Se publicaron en S5; revisar en la consola que no haya `allow read, write: if true` |
| Firestore | Probadas con dos usuarios | ✔ | Prueba manual de S5 y 13/13 pruebas con el emulador en `firestore-tests/` |
| Secretos | Sin claves en el árbol actual | ✔ | `lib/firebase_options.dart` es plantilla `REEMPLAZAR_...`; escaneo del Reto 3 |
| Secretos | Sin claves válidas en el historial | ✔ | La única clave del historial (H1) se regeneró y la anterior se eliminó; `gitleaks git`: «no leaks found» |
| Secretos | Configuración con `--dart-define` | ✔ | `lib/core/config/api_config.dart` (S7) |
| Secretos | `.gitignore` cubre credenciales | ✔ | `google-services.json`, `GoogleService-Info.plist`, `key.properties`, `*.jks`, `*.keystore`, `serviceAccountKey.json`, `firebase.json`, `dart_defines.local.json`, `/coverage/`, `/build/` |
| Código | Sin `print`/`debugPrint` ni registro de tokens o cabeceras | ✔ | `grep` en `lib/` sin resultados |
| Código | El usuario nunca ve trazas técnicas | ✔ | `AuthMessages`, `WeatherMessages`, `RatesMessages` |
| Red | Solo HTTPS, con timeout y errores controlados | ✔ | Open-Meteo y ExchangeRate-API (S7) |
| Red | Clave de terceros fuera de la URL | ✔ | `Authorization: Bearer` (S7 · Reto 3) |
| Release | Ofuscación y símbolos guardados | 📄 documentado | Sección «Ofuscación» |

## Hallazgos priorizados

Orden de la guía: seguridad → crashes → pruebas inestables → rendimiento →
documentación.

| # | Prioridad | Hallazgo | Corrección |
|---|---|---|---|
| H1 | Alta (seguridad) | El commit `05c5718` (Sesión 1) y la etiqueta `sesion-01-retos` contienen la API key de Android en `lib/firebase_options.dart`. El árbol actual ya no la tiene. | **Corregido** en el Reto 3: la clave, que no tenía restricciones, se restringió a la app Android, se regeneró y la anterior se eliminó (27/12/2026, ver el registro en `docs/escaneo_secretos.md`). Historial sin reescribir. |
| H2 | Media (seguridad) | `users/{uid}` permite al dueño crear o editar el documento de perfil con cualquier campo (sin `hasOnly`). La app no escribe ese documento. | **Corregido** en el Reto 1: `allow create, update, delete: if false;`, 13/13 pruebas en el emulador y regla publicada en la consola el 27/12/2026, 10:27. La app sigue registrando movimientos. |
| H3 | Media (seguridad) | Si se compila con `EXCHANGE_RATE_API_KEY`, la clave queda dentro del APK y se puede extraer. | Para Play Store, no compilar con la clave (se usa el acceso abierto) o mover la llamada a un backend propio. |
| H4 | Baja (calidad) | Las reglas solo se habían probado a mano. | **Corregido** en el Reto 1: 13 pruebas con el emulador (`firestore-tests/`), 13/13 aprobadas. |
| H5 | Baja (documentación) | La corrección de colores del panel (`c8aeb12`) se perdió al integrar los retos de la S8. | Reaplicar antes de la compilación de release de la S10. |
| H6 | Baja (calidad) | La billetera dice «resumen de tus finanzas en noviembre de 2026» con texto fijo (`wallet_home_page.dart:425`), aunque ya es diciembre. | Calcular el mes actual con la fecha del dispositivo antes de la release (S10). |

## Ofuscación

```bash
flutter build apk --release --obfuscate --split-debug-info=build/symbols
# o, para Play Store:
flutter build appbundle --release --obfuscate --split-debug-info=build/symbols
```

- `--obfuscate` renombra clases y funciones de Dart en el binario: dificulta
  la ingeniería inversa del cliente.
- `--split-debug-info` saca los símbolos a `build/symbols/`. **Se guardan**
  (fuera del repositorio, porque `/build/` está en `.gitignore`) junto con la
  versión publicada; sin ellos no se pueden leer los *stack traces*:
  `flutter symbolize -i traza.txt -d build/symbols/app.android-arm64.symbols`.
- La ofuscación **no** protege los datos: las reglas de Firestore viven en el
  servidor y son la defensa real. Tampoco oculta cadenas: una clave
  compilada en el APK sigue siendo legible (hallazgo H3).

## Revisión por pares

| Revisor | Repositorio revisado | `flutter analyze` | `flutter test` | Hallazgos registrados |
|---|---|---|---|---|
| *(completar con el compañero)* | | | | 1. … 2. … 3. … |
