# Ficha de Google Play (preparada) — Sesión 10

## Datos de la app

| Campo | Valor |
|---|---|
| Nombre | Wallet UNSAAC |
| Paquete | `pe.edu.unsaac.wallet_unsaac` |
| Categoría | Finanzas |
| Precio | Gratuita, sin anuncios ni compras |
| Versión | 10.0.0 (10) |

**Descripción corta (máx. 80):**
Registra ingresos y gastos, y mira tu saldo y tus gráficas en un solo lugar.

**Descripción larga:**
Wallet UNSAAC es una billetera personal hecha por estudiantes de Ingeniería
Informática y de Sistemas de la UNSAAC.

- Registra ingresos y egresos con categoría y fecha, y edítalos o elimínalos.
- Mira tu saldo, busca movimientos y filtra por tipo.
- Panel con indicadores, distribución por categoría, barras por mes, saldo
  acumulado y comparación con el mes anterior.
- Exporta el resumen por categoría como CSV.
- Clima de Cusco y tipo de cambio del dólar como referencia.
- Tus movimientos se guardan en tu cuenta y solo tú puedes verlos.

Proyecto académico del curso Desarrollo de Software II (2026-II).

**Recursos gráficos:** ícono de 512 × 512 PNG, gráfico destacado de
1024 × 500 y de 2 a 8 capturas reales de teléfono **sin datos personales**
(cuenta de demostración).

## Seguridad de los datos

Se declara lo que la app hace de verdad, revisando el código.

| Tipo de dato (Play) | ¿Se recopila? | Uso | ¿Se comparte? | Notas |
|---|---|---|---|---|
| Información personal → Correo electrónico | Sí | Administración de la cuenta (inicio de sesión) | No | Firebase Authentication |
| Información personal → ID de usuario | Sí | Administración de la cuenta | No | `uid` de Firebase |
| Información personal → Nombre | Opcional | Funcionalidad (saludo) | No | Nombre visible editable |
| Información financiera → Otra información financiera | Sí | Funcionalidad de la app | No | Movimientos en Firestore, `users/{uid}` |
| Ubicación (aproximada o precisa) | **No** | — | — | El clima usa coordenadas fijas de Cusco; la app no pide permiso de ubicación |

- **Cifrado en tránsito:** sí (HTTPS/TLS de Firebase, Open-Meteo y
  ExchangeRate-API).
- **Eliminación de datos:** el usuario puede borrar sus movimientos. **Brecha:**
  no hay borrado de cuenta en la app, y Play lo exige a las apps que permiten
  crear cuentas (ver la brecha B1 en `docs/checklist_publicacion.md`).
- Preferencias y caché del clima quedan **en el dispositivo**
  (`shared_preferences`) y no se envían.

> La guía propone declarar «ubicación aproximada (Cusco)». Wallet UNSAAC no
> recopila la ubicación del dispositivo: consulta siempre Cusco con
> coordenadas fijas. Declararla sería inexacto, y la declaración debe
> coincidir con el comportamiento real.

## Clasificación de contenido (respuestas del cuestionario)

| Pregunta | Respuesta |
|---|---|
| Categoría | Utilidades / productividad (no es un juego) |
| Violencia, sexo, lenguaje, drogas | No |
| Interacción entre usuarios o contenido generado compartido | No (cada usuario solo ve sus datos) |
| Comparte la ubicación del usuario | No |
| Compras digitales o apuestas | No |
| Resultado esperado | Apta para todo público |
