# Publicación — Sesión 10 (E4)

## Alcance

No hay cuenta de desarrollador de Google Play (tiene costo). Según la guía,
la publicación pública es opcional y no se califica. Por eso:

| Parte | Se ejecuta | Evidencia |
|---|---|---|
| Versionado, keystore, firma, AAB | Sí | Este documento y capturas del informe |
| Verificación con bundletool e instalación del APK firmado | Sí | Capturas del informe |
| Play Console (app, ficha, seguridad de datos, clasificación, pista interna) | **No**, sin cuenta | Contenido preparado en `docs/ficha_play.md` y `docs/politica_privacidad.md` |

## 1. Versionado

`pubspec.yaml`: `version: 10.0.0+10`. 10.0.0 es el *versionName* que ve el
usuario y 10 es el *versionCode*, el entero con que Play ordena las
versiones. Cada subida necesita un versionCode mayor: si Play rechaza un
AAB, se corrige y se sube con 11, nunca de nuevo con 10.

## 2. Keystore de release

```powershell
New-Item -ItemType Directory -Force android\keystore | Out-Null
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkeypair -v `
  -keystore android\keystore\wallet-unsaac.jks -storetype JKS `
  -alias wallet-unsaac -keyalg RSA -keysize 2048 -validity 10000
```

- Clave RSA de 2048 bits, vigencia de 10 000 días (unos 27 años).
- `keytool` pide las contraseñas por consola: no quedan en el historial de
  PowerShell.
- **Respaldo:** copiar `wallet-unsaac.jks` y las contraseñas a un lugar fuera
  del equipo (gestor de contraseñas o unidad cifrada). Si se pierde, no se
  pueden publicar actualizaciones con la misma firma.
- `android/keystore/`, `*.jks` y `android/key.properties` están en
  `.gitignore`.

## 3. key.properties

```powershell
Copy-Item android\key.properties.example android\key.properties
code android\key.properties    # completar storePassword y keyPassword
```

`storeFile=../keystore/wallet-unsaac.jks` se resuelve desde `android/app/`.
El error *Keystore file not found* casi siempre se debe a esa ruta.

## 4. Firma en Gradle

`android/app/build.gradle.kts` lee `android/key.properties` si existe y crea
la firma `release`. Si no existe, el *build type* release usa la firma de
depuración para no bloquear el desarrollo local. **Ese AAB no sirve para
Play**, porque Play rechaza actualizaciones firmadas con otra clave.

## 5. Clave de API restringida (de la S9)

En la S9 la API key de Android quedó restringida al paquete y a la SHA-1 de
**depuración**. Una app firmada con la clave de release tiene otra SHA-1, y
Firebase la rechazaría. Antes de probar el release:

```powershell
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -list -v `
  -keystore android\keystore\wallet-unsaac.jks -alias wallet-unsaac | Select-String "SHA1"
```

y agregar esa SHA-1 (mismo paquete) en Google Cloud → Credenciales →
Android key → Restricciones de Android.

## 6. Compilar el AAB

```powershell
flutter clean
flutter pub get
flutter build appbundle --flavor prod --release --obfuscate --split-debug-info=build/symbols
```

- Salida: `build/app/outputs/bundle/prodRelease/app-prod-release.aab`.
- `build/symbols/` se guarda junto al AAB (no en git) para leer *stack traces*.
- El AAB se compila con las claves reales de `lib/firebase_options.dart`
  (local, `--skip-worktree`), así que usa Firestore.

## 7. Verificar

```powershell
# Firma: debe mostrar el certificado de wallet-unsaac, no "Android Debug"
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -printcert -jarfile build\app\outputs\bundle\prodRelease\app-prod-release.aab

# bundletool 1.18.3
java -jar C:\dev\bundletool\bundletool-all-1.18.3.jar validate --bundle=build\app\outputs\bundle\prodRelease\app-prod-release.aab
java -jar C:\dev\bundletool\bundletool-all-1.18.3.jar build-apks `
  --bundle=build\app\outputs\bundle\prodRelease\app-prod-release.aab `
  --output=build\wallet-unsaac.apks --mode=universal `
  --ks=android\keystore\wallet-unsaac.jks --ks-key-alias=wallet-unsaac
```

Sin `--ks-pass`, bundletool pide las contraseñas por consola. Para instalar:
extraer `universal.apk` del `.apks` (es un zip) y `adb install`.

## 8. Prueba local del APK firmado

Login, alta, edición y borrado de un movimiento, clima, tipo de cambio,
panel con filtros, exportar CSV y cierre de sesión. Reglas de Firestore
publicadas (S9).

## 9. Play Console (preparado, no ejecutado)

Pasos que se harían con una cuenta, en orden:

1. **Crear app:** nombre «Wallet UNSAAC», idioma español (Latinoamérica), app,
   gratuita, categoría Finanzas.
2. **Ficha:** textos, ícono de 512 × 512, gráfico de 1024 × 500 y capturas
   (`docs/ficha_play.md`).
3. **Política de privacidad:** `docs/politica_privacidad.md`, publicada en una
   URL pública.
4. **Seguridad de los datos** y **clasificación de contenido**: respuestas en
   `docs/ficha_play.md`.
5. **Pruebas → Prueba interna → Crear versión:** subir `app-prod-release.aab`,
   agregar testers por correo y compartir el enlace de participación.
6. Instalar desde Play con la cuenta tester y repetir la prueba del punto 8.
7. **Play App Signing:** Play guarda la clave de firma de la app y
   `wallet-unsaac.jks` pasa a ser la clave de subida. Si esa clave se pierde
   o se filtra, se pide a Play un restablecimiento.

## Errores frecuentes

| Síntoma | Causa | Solución |
|---|---|---|
| `Keystore file not found` | Ruta de `storeFile` | Es relativa a `android/app/`: `../keystore/...` |
| El AAB aparece firmado por «Android Debug» | No existe `android/key.properties` | Crearlo desde el ejemplo |
| Play: «versionCode ya usado» | Se repitió el número | Subir el `+N` de `pubspec.yaml` |
| La app de release no inicia sesión | La API key restringida no tiene la SHA-1 de release | Agregarla en Google Cloud (paso 5) |
| `adb install` del `.aab` falla | Un AAB no se instala directo | `bundletool build-apks --mode=universal` |
