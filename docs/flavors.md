# Flavors de entorno — Sesión 10 · Reto 3

## Configuración

| | dev | prod |
|---|---|---|
| `applicationId` | `pe.edu.unsaac.wallet_unsaac.dev` | `pe.edu.unsaac.wallet_unsaac` |
| Nombre en el teléfono | Wallet UNSAAC Dev | Wallet UNSAAC |
| `versionName` | `10.0.0-dev` | `10.0.0` |
| Firebase | **No se inicializa** | Sí |
| Datos | En memoria (cuenta de demostración) | Firestore del usuario |
| URL de APIs | `env/dev.json` | `env/prod.json` |

- `android/app/build.gradle.kts`: `flavorDimensions += "env"` y
  `productFlavors { dev; prod }`, con `manifestPlaceholders["appLabel"]` (el
  manifiesto usa `android:label="${appLabel}"`).
- `pubspec.yaml`: `default-flavor: prod`. `flutter run`, `flutter test` y los
  comandos de sesiones anteriores siguen funcionando sin `--flavor`.
- `lib/core/config/app_env.dart`: `AppEnv.current` lee `appFlavor` (lo define
  Flutter al compilar con un flavor). `lib/main.dart` inicializa Firebase solo
  si `AppEnv.current.usesFirebase`.
- URL y claves: siguen llegando por `--dart-define`. Las URL, que no son
  secretas, van en `env/*.json`. Las claves van en `dart_defines.local.json`,
  que está en `.gitignore`.

## Comandos

```bash
flutter run --flavor dev  --dart-define-from-file=env/dev.json
flutter run --flavor prod --dart-define-from-file=env/prod.json
flutter build appbundle --flavor prod --release --obfuscate --split-debug-info=build/symbols
# Salida: build/app/outputs/bundle/prodRelease/app-prod-release.aab
```

## Por qué no se mezclan los datos

1. **Otra app para Android:** un `applicationId` distinto da otra instalación,
   con su propio almacenamiento (`shared_preferences`, caché del clima). Las
   dos pueden estar instaladas a la vez.
2. **Sin Firebase en dev:** si `Firebase.initializeApp` no se llama,
   `WalletApp` usa los repositorios en memoria. El código de dev no puede
   escribir en Firestore.
3. **Doble barrera:** la API key de Android está restringida al paquete
   `pe.edu.unsaac.wallet_unsaac` (S9). Aunque dev intentara usar Firebase, la
   clave rechazaría el paquete `.dev`.
4. **Pruebas:** `test/s10_reto3_flavors_test.dart` verifica que dev no usa
   Firebase, que prod sí, y que sin flavor se asume prod.

Para un entorno dev con backend propio se crearía un segundo proyecto de
Firebase y se registraría la app `.dev`. Para el curso no hace falta.
