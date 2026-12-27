# Checklist de publicación — Sesión 10 (E4)

Se marca solo lo que tiene evidencia.

| N.º | Verificación | Estado | Evidencia |
|---|---|---|---|
| 1 | versionCode incrementado (`10.0.0+10`) | ☐ | `pubspec.yaml` |
| 2 | Keystore generado y respaldado fuera del equipo | ☐ | `docs/publicacion.md` §2 |
| 3 | `key.properties` fuera de git | ☐ | `git status` / `git check-ignore` |
| 4 | Firma release configurada en Gradle | ☐ | `android/app/build.gradle.kts` |
| 5 | AAB compilado | ☐ | `app-prod-release.aab` |
| 6 | AAB verificado (firma y bundletool) | ☐ | `keytool -printcert`, `bundletool validate` |
| 7 | APK firmado instalado y flujo completo probado | ☐ | Capturas |
| 8 | App creada en Play Console | ✘ sin cuenta | — |
| 9 | Ficha de la tienda | Preparada | `docs/ficha_play.md` |
| 10 | Seguridad de datos y clasificación | Preparadas | `docs/ficha_play.md` |
| 11 | AAB en pista de prueba interna | ✘ sin cuenta | — |
| 12 | Instalación desde Play | ✘ sin cuenta | Sustituida por el punto 7 |
| 13 | Manuales, guion de video y póster | ☐ | `docs/` |
| 14 | `flutter analyze` y pruebas en verde | ☐ | Capturas |

## Brechas antes de una publicación real

| # | Brecha | Por qué importa | Plan |
|---|---|---|---|
| B1 | No hay borrado de cuenta dentro de la app | Play exige que las apps con creación de cuenta permitan eliminarla desde la app y desde la web | Opción «Eliminar cuenta» en Ajustes (borrar `users/{uid}/transactions` y la cuenta de Auth) |
| B2 | Sin cuenta de desarrollador | Sin ella no hay pista interna ni producción | Usar la cuenta del docente o del grupo |
| B3 | Rendimiento medido solo en el emulador (S9) | El raster del emulador no representa un teléfono | Perfilar el APK de release en un teléfono real |
| B4 | Selector de fechas en inglés | Experiencia del usuario | `flutter_localizations` con `es` |
| B5 | Clave de ExchangeRate si se compila con `--dart-define` (S9, H3) | Quedaría dentro del APK | Publicar sin esa clave (acceso abierto) |
