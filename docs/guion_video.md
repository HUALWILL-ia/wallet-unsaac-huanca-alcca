# Guion del video E4 (3–5 min)

Grabar el emulador o el teléfono con el APK firmado y la **cuenta de demostración** (sin datos personales). Publicarlo en YouTube como **no listado**.

| Tiempo | Escena | Qué se muestra | Qué se dice |
|---|---|---|---|
| 0:00–0:30 | Problema y usuario | Portada | Un estudiante necesita saber cuánto gasta y en qué; Wallet UNSAAC lo registra y lo muestra |
| 0:30–1:00 | Acceso | Login, error de contraseña, inicio de sesión | Firebase Auth; mensajes que no revelan si una cuenta existe |
| 1:00–1:50 | CRUD | Alta, edición, borrado con confirmación, búsqueda y filtro | Firestore por usuario; la lista se actualiza sola (`emit.forEach`) |
| 1:50–2:20 | Clima y tipo de cambio | Consultar, modo avión → «Desactualizado» → Reintentar | Errores tipados, reintento acotado y caché |
| 2:20–3:10 | Panel | Filtros, rango, gráficas, comparación mensual, copiar CSV | El cálculo vive en el dominio; benchmark de 10 000 movimientos |
| 3:10–4:10 | Arquitectura y pruebas | Diagrama de capas, `flutter test`, reglas 13/13, gitleaks | 251 pruebas, cobertura de 87 %, reglas probadas en el emulador |
| 4:10–4:50 | Brechas y cierre | Checklist de publicación | AAB firmado; falta la cuenta de Play y el borrado de cuenta (B1) |
