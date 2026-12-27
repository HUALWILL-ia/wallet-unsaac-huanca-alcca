# Pruebas de reglas de Firestore (Sesión 9 · Reto 1)

Prueban `../firestore.rules` contra el **emulador** de Firestore con el
proyecto ficticio `demo-wallet-unsaac`. El prefijo `demo-` hace que el CLI
nunca contacte un proyecto real: no se toca producción ni se necesita
iniciar sesión en Firebase.

## Requisitos

| Herramienta | Versión | Para qué |
|---|---|---|
| Node.js | 22 LTS o superior | `node --test` y el CLI |
| Java (JDK) | 21 o superior | El emulador de Firestore es un `.jar` |
| Internet (solo la primera vez) | — | `npm install` y la descarga del emulador (~60 MB) |

`firebase-tools` se instala como dependencia local (`npx`), no hace falta
instalarlo globalmente.

## Ejecutar

```bash
cd firestore-tests
npm install          # solo la primera vez
npm test             # arranca el emulador, corre las pruebas y lo apaga
```

Salida esperada: `# pass 13` y `# fail 0`.

`npm test` equivale a:

```bash
npx firebase emulators:exec --config firebase.emulator.json --only firestore \
  --project demo-wallet-unsaac "node --test"
```

Las reglas se cargan desde `../firestore.rules` dentro de la prueba
(`initializeTestEnvironment`), así que el aviso «Did not find a Cloud
Firestore rules file» del emulador es esperado.

## Qué se prueba (13)

| Grupo | Caso | Esperado |
|---|---|---|
| Lectura | El dueño lee sus movimientos | Permitido |
| Lectura | Otro usuario los lee | Denegado |
| Lectura | Sin sesión | Denegado |
| Alta | Movimiento válido con `serverTimestamp()` | Permitido |
| Alta | Monto negativo | Denegado |
| Alta | Tipo desconocido (`transfer`) | Denegado |
| Alta | Campo no permitido (`admin`) | Denegado |
| Alta | `createdBy` de otro usuario | Denegado |
| Alta | Escribir en la billetera de otro | Denegado |
| Edición | Cambiar el monto con `updatedAt` del servidor | Permitido |
| Edición | Cambiar `createdBy` | Denegado |
| Perfil (H2) | El dueño lee `users/{uid}` | Permitido |
| Perfil (H2) | Escribir campos arbitrarios en `users/{uid}` | Denegado |

## Comparación con la prueba manual (Sesión 5)

| | Prueba manual | Pruebas automáticas |
|---|---|---|
| Dónde | Firestore real, dos cuentas en el emulador Android | Emulador local, proyecto `demo-` |
| Casos | 3–4, los que alcanza el tiempo | 13, siempre los mismos |
| Datos inválidos | Difícil (la app valida antes) | Directo: se envía el documento que se quiera |
| Repetible | No; depende de quien la hace | Sí; `npm test` en segundos |
| Riesgo | Escribe datos de prueba en producción | Ninguno |
| Detectó H2 | No | Sí |
