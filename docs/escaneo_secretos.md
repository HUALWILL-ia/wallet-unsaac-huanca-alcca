# Escaneo de secretos — Sesión 9 · Reto 3

## Herramienta y comandos

[gitleaks](https://github.com/gitleaks/gitleaks) 8.21.2, con sus reglas por
defecto (más de 150 tipos de clave: Google Cloud, AWS, GitHub, Stripe,
claves privadas, etc.).

**Instalación en Windows (sin instalador):** descargar
`gitleaks_8.21.2_windows_x64.zip` de la página de *Releases* de GitHub y
extraer `gitleaks.exe` en `C:\dev\gitleaks\`.

```powershell
# Todo el historial (todas las ramas y etiquetas)
C:\dev\gitleaks\gitleaks.exe git . --redact -v

# Solo los archivos actuales (incluye lo que aún no tiene commit)
C:\dev\gitleaks\gitleaks.exe dir . --redact -v
```

`--redact` oculta el valor encontrado en la salida, para que la captura o el
registro del escaneo no vuelvan a filtrar la clave.

## Resultado del primer escaneo

| Alcance | Commits / archivos | Hallazgos |
|---|---|---|
| Historial (`git`) | 45 commits | **1** |
| Árbol actual (`dir`) | archivos del repositorio | 0 |

| Hallazgo | Regla | Archivo | Commit | Valoración |
|---|---|---|---|---|
| H1 | `gcp-api-key` | `lib/firebase_options.dart`, línea 34 | `05c5718` (Sesión 1, 16/11/2026) | Real: API key de Android de Firebase. Desde la Sesión 2 el archivo se publica como plantilla `REEMPLAZAR_API_KEY`, pero el commit de la Sesión 1 y su etiqueta `sesion-01-retos` la conservan, y ese commit está en la historia de todas las etiquetas posteriores. |

Una API key de Firebase identifica el proyecto ante Google; no da acceso a
los datos por sí sola, porque las reglas de Firestore exigen sesión y
aislamiento por `uid`. Aun así, una clave publicada sin restricciones permite
consumir la cuota del proyecto o abusar de las API habilitadas, así que se
trata como secreto expuesto (OWASP MASVS-STORAGE / MASVS-CODE).

## Decisión

**Regenerar y restringir la clave, y no reescribir el historial.**

| Opción | Ventaja | Costo | Decisión |
|---|---|---|---|
| Regenerar + restringir + `.gitleaksignore` | El valor del historial deja de funcionar; ningún commit cambia | El texto viejo sigue visible en el historial, aunque ya no sirve | ✔ Elegida |
| Además reescribir el historial (`git filter-repo` y *force push*) | El valor desaparece de GitHub | Cambian todos los hashes y etiquetas desde la S1; los informes S2–S8 citan hashes que dejarían de existir; las copias ya clonadas o en caché conservan la clave igual | ✘ |
| Solo restringir | Lo más rápido | La clave expuesta sigue activa | ✘ |

La rotación es lo que neutraliza la filtración: borrar el valor del
historial no sirve de nada si la clave sigue activa, y deja de ser necesario
cuando ya no lo está.

## Procedimiento de rotación

1. **Google Cloud Console** → proyecto `pro-sylph-463700-a2` → *APIs y
   servicios* → *Credenciales* → «Android key (auto created by Firebase)».
2. **Restringir:** *Restricciones de aplicación* → *Apps para Android* →
   paquete `pe.edu.unsaac.wallet_unsaac` y la huella SHA-1 del keystore de
   depuración:
   ```powershell
   keytool -list -v -keystore "$env:USERPROFILE\.android\debug.keystore" -alias androiddebugkey -storepass android
   ```
   (En la S10 se agrega también la SHA-1 de la clave de subida de Play.)
3. **Regenerar:** botón *Regenerar clave* y confirmar. Copiar la clave nueva
   **solo** a los archivos locales:
   - `android/app/google-services.json` (descargarlo de nuevo desde
     *Configuración del proyecto* → app Android en la consola de Firebase), y
   - `C:\dev\firebase_options.real.dart` → `android: apiKey`, y copiarlo a
     `lib/firebase_options.dart` (protegido con `--skip-worktree`).
4. **Probar** la app con Firebase: iniciar sesión, crear y borrar un
   movimiento.
5. **Registrar** el hallazgo en `.gitleaksignore` (huella
   `commit:archivo:regla:línea`) y volver a escanear.

## Registro de la rotación

| Paso | Fecha | Responsable | Resultado |
|---|---|---|---|
| Restricción a la app Android (paquete `pe.edu.unsaac.wallet_unsaac` + SHA-1 de depuración) | 27/12/2026 | J. W. Huanca Alcca | Guardada en Google Cloud. Antes la clave no tenía ninguna restricción («se puede usar con cualquier aplicación»). |
| Clave regenerada | 27/12/2026 | J. W. Huanca Alcca | Clave nueva copiada solo a `android/app/google-services.json` y `C:\dev\firebase_options.real.dart`, que son locales y quedan fuera de git. |
| Clave anterior eliminada | 27/12/2026 | J. W. Huanca Alcca | Eliminada en Google Cloud después de probar la nueva. |
| App probada con la clave nueva | 27/12/2026 | J. W. Huanca Alcca | Inicio de sesión y alta de movimientos en Firestore correctos (9 registros). |
| Escaneo antes del registro | 27/12/2026 | J. W. Huanca Alcca | `gitleaks git`: 51 commits, 1 hallazgo (H1, commit `05c5718`). |
| Reescaneo con `.gitleaksignore` | 27/12/2026 | J. W. Huanca Alcca | `gitleaks git`: 51 commits, «no leaks found». |

## Prevención

- `lib/firebase_options.dart` se publica como plantilla y la copia real se
  protege con `git update-index --skip-worktree` (desde la S2).
- `.gitignore` cubre `google-services.json`, `GoogleService-Info.plist`,
  keystores, `key.properties`, `serviceAccountKey.json` y
  `dart_defines.local.json`.
- Antes de cada `git push`: `gitleaks git . --redact`. Debe responder
  «no leaks found».
