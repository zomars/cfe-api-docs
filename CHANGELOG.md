# Changelog

Cambios visibles para consumidores de la CFE API. Fechas en horario de México.

## 2026-12-01

### Cambiado
- **`total_a_pagar` acepta `.00`, `$`, comas y espacios.** Un total entero como `"11103.00"` o `"$11,103"` se envía a CFE como `"11103"`; antes CFE lo rechazaba con `400 total_format`. Un total con centavos (`"1722.80"`) sigue respondiendo `total_format`, porque CFE redondea sin regla fija y la API no adivina el entero.

## 2026-11-28

### Corregido
- **502 `unavailable` al consultar un RPU nuevo.** Del 8 al 28 de noviembre, las consultas que tenían que enrolar un servicio nuevo respondían `502 unavailable`. Cuando las cuentas de CFE del servicio están llenas, la API quita el servicio menos usado antes de enrolar el nuevo; ese servicio ya no estaba en la cuenta (CFE lo había movido a otra), así que la baja fallaba siempre y bloqueaba todas las altas. Las consultas de RPUs ya enrolados y las servidas de caché no se vieron afectadas. Ahora, si el servicio a quitar ya no está, la API lo da por quitado y continúa con el alta. No se cobraron los 502.

## 2026-11-07

### Corregido
- **502 `unavailable` en RPUs que ya habían funcionado.** CFE admite cada servicio en una sola cuenta de MiCFE: si el titular u otra persona lo registra en la suya, CFE lo saca de la nuestra sin avisar. Desde el 4 de noviembre, las consultas de esos RPUs respondían `502 unavailable` en pocos segundos, incluso con un `periodo` inexistente, porque la API seguía tratando el servicio como enrolado. Ahora la consulta detecta que el servicio ya no está y lo vuelve a enrolar con el `total_a_pagar` que envíes. No se cobraron los 502.

### Cambiado
- **Nuevo código `400 enroll_no_response`.** Con algunos RPUs, CFE tarda alrededor de un minuto en responder el alta y regresa el formulario sin agregar el servicio ni dar motivo. Siempre les pasa a los mismos RPU. Antes salía como `502 unavailable` ("intenta de nuevo en unos minutos"), aunque reintentar no servía. La API ahora espera esa respuesta de CFE (la llamada tarda ~1 minuto) y devuelve este código. Verifica RPU, nombre y total contra el recibo vigente; si persiste, escríbenos con el `request_id`. No se cobra.

## 2026-10-25

### Corregido
- **`annual_kwh` ahora cubre 12 meses.** Antes sumaba todo el `historial` (hasta ~2 años) y en tarifas bimestrales dejaba fuera el periodo actual, así que el valor salía casi al doble. Ahora suma los últimos 12 meses contando el periodo del recibo consultado. Las respuestas ya en caché conservan el valor anterior hasta que expiran.

## 2026-10-24

### Cambiado
- **Qué total enviar en `total_a_pagar`.** Sirve el "TOTAL A PAGAR" del recibo actual o del penúltimo. Si ese recibo trae **Adeudo Anterior**, réstalo y no descuentes el Pago Parcial: CFE valida solo lo facturado en el periodo y rechaza el monto impreso con `total_mismatch`. CFE arrastra centavos entre recibos, así que si tu resultado tiene centavos y falla, prueba el entero anterior y el siguiente. Espera 10 minutos antes de reintentar el mismo RPU: CFE rechaza sin mensaje un reintento inmediato.
- **Mensajes de error más útiles.** `400 total_a_pagar_required` ahora explica que CFE retiró la consulta anónima por RPU + nombre, qué total enviar y enlaza a este CHANGELOG ([#6](https://github.com/zomars/cfe-api-docs/issues/6)). `400 total_mismatch` agrega al texto de CFE la indicación sobre recibos con adeudo. Cuando CFE rechaza el enrolamiento sin dar motivo, `400 enroll_rejected` ya no responde un genérico: explica que un reintento del mismo RPU antes de 10 minutos tras un `total_mismatch` provoca ese rechazo. Los `code` no cambian.

### Corregido
- Si el RPU ya estaba registrado en la cuenta de CFE que hace el enrolamiento ("Número de Servicio previamente registrado"), la consulta continúa con ese servicio en lugar de responder `400 enroll_rejected`.

## 2026-10-22

### Cambiado
- **Nuevo código `400 service_cancelled`.** Cuando CFE responde que el servicio está dado de baja ("Su servicio se encuentra dado de baja."), la API devuelve este código en lugar del genérico `enroll_rejected`. Ese RPU ya no tiene contrato vigente. No se cobra.
- **Nuevo código `400 total_format`.** Cuando CFE rechaza el formato de `total_a_pagar` ("El formato de total a pagar es incorrecto"), la API devuelve este código en lugar de `enroll_rejected`. Envía `total_a_pagar` como entero sin decimales, sin `$`, comas ni espacios (p. ej. `"1234"`). No se cobra.

## 2026-10-14

### Cambiado
- **Nuevo código `503 history_unavailable`.** Cuando el RPU queda enrolado pero CFE no muestra su historial de recibos (responde "Por el momento no se encuentra disponible la información solicitada"), la API devuelve este código con `Retry-After: 3600` y el texto de CFE. Antes respondía `404 not_found` con "Periodos disponibles: ninguno", como si el RPU no tuviera recibos. Lo vimos en servicios de Mexicali. No se cobra.

### Corregido
- Una consulta sin `periodo` que no encuentra ningún recibo ya no dice "El periodo None no está disponible".

## 2026-10-12

### Cambiado
- **Nuevo código `400 rpu_not_found`.** Cuando CFE responde que el RPU no existe, la API devuelve este código en lugar del genérico `enroll_rejected`. El mensaje sigue trayendo el texto de CFE.
- **El aviso de CFE "el servicio no se encuentra disponible" al enrolar ahora responde `503 upstream_unavailable` con `Retry-After`**, en lugar de `400 enroll_rejected`. Es un estado temporal del portal, así que conviene reintentar más tarde. Ninguno de los dos casos se cobra.

## 2026-10-11

### Corregido
- **`"provider": "gmx"` y `"auto"` ya no responden `503 upstream_unavailable`.** Esos valores mandaban la consulta a la búsqueda anónima de CFE (GMX), que CFE retiró el 2026-09-12, y su página de aviso se leía como un bloqueo del portal. Ahora el servidor atiende cualquier valor de `provider` con `micfe`, así que puedes omitir el campo. Si la consulta no está en caché, envía `total_a_pagar`; sin él, la respuesta es `400 total_a_pagar_required`. Los `503` de esos días no se cobraron.

## 2026-10-10

### Cambiado
- **Ya no necesitas registrar una cuenta de CFE propia: todas las API keys usan las cuentas del servicio.** Desde el 2026-09-24 CFE pide un código por correo en cada inicio de sesión de Mi Espacio. Con una cuenta propia ese código llega a tu buzón, así que esas consultas fallaban con `502` ([#5](https://github.com/zomars/cfe-api-docs/issues/5)). Ahora `POST /api/v1/cfe-credentials` responde `410 gone`. `GET` y `DELETE` siguen funcionando, y si ya habías registrado una credencial, se conserva pero no se usa. Ninguna key recibe ya `401 cfe_credentials` por no tener una cuenta propia.

### Corregido
- La documentación decía que cada cuenta de CFE sostiene hasta 10 servicios. Ese límite no existe en CFE y nunca afectó tus consultas.

## 2026-10-05

### Retirado
- **`POST /api/v1/solar-diagram` y `POST /api/v1/solar-plano` dejan de existir** y responden `404`. El diagrama unifilar, el plano y la memoria de cálculo se generan ahora en app.solayre.mx. Ninguno de los dos endpoints tenía costo, así que no hay créditos que reembolsar.

## 2026-09-26

### Corregido
- **Las consultas que van al portal de CFE con la cuenta de respaldo vuelven a funcionar.** Desde el 2026-09-24 CFE exige un código de verificación por correo en cada inicio de sesión de Mi Espacio, y las consultas que no estaban en caché respondían `502 provider_error`. La API ahora completa esa verificación sola. No cambia el contrato y los `502` de esos días no se cobraron.

## 2026-09-25

### Nuevo
- **`POST /api/v1/solar-diagram`**: genera el diagrama unifilar (SVG) de un sistema fotovoltaico para el trámite de interconexión ante CFE. Acepta dos formas del cuerpo: plana o por inversor. Lo que falta de los 9 puntos que exige la oficina de CFE se dibuja en gris como "por confirmar", y los headers `X-CFE-Checklist`/`X-CFE-Missing` reportan qué tan completo quedó. Es determinístico y se cachea por hash del payload. Gratis por ahora.
- **`POST /api/v1/solar-plano`**: con el mismo cuerpo más `meta` opcional, devuelve el plano completo en PDF listo para firmar (unifilar, cajetín, croquis de localización, lista de equipo y, solo cuando está completa, la memoria de cálculo, reportada en `X-Memoria`/`X-Memoria-Missing`). `meta` nunca se cachea ni se persiste. Gratis por ahora.
- Los errores de validación de estos dos endpoints responden `422 invalid_request` y el mensaje nombra el campo que falló.

## 2026-09-21

### Corregido
- **`pdf_url` de MiCFE ya no queda sin fulfiller cuando falla la descarga inicial.** La API conserva fuera del URL firmado el contexto autenticado necesario, vincula cada URL a su API key, reintenta el periodo exacto en segundo plano y permite que los polls posteriores al `Retry-After` reactiven el trabajo incluso tras reiniciar el proceso. Si el enrolamiento ya fue rotado, repetir la misma `/consulta` con el `total_a_pagar` vigente lo restablece y fuerza un intento inmediato, sin un segundo cobro. El PDF servido sigue siendo únicamente el CFDI oficial.

## 2026-09-19

### Corregido
- **Los timeouts y otros fallos transitorios del navegador de MiCFE ya no responden `500 internal_error` ni se confunden con credenciales rechazadas.** En `/api/v1/consulta` ahora responden `502 unavailable`; en `POST /api/v1/cfe-credentials`, `502 provider_error`. La consulta no se cobra, la credencial no se guarda y un timeout no abre la pausa automática del portal; reintenta más tarde.

## 2026-09-15

### Corregido
- **Cobro idempotente bajo consultas concurrentes.** Dos consultas simultáneas del mismo `(key, RPU[, periodo])` — por ejemplo un retry del cliente mientras la primera espera el enrollamiento — ya no producen un doble cobro: la segunda espera el resultado de la primera y se sirve de la caché resultante (un solo cargo, un solo evento de Stripe Meter). Además, cada cobro reporta ahora un `identifier` determinístico (hash de key+RPU+periodo) a Stripe, de modo que un reporte accidental duplicado dedupe en Stripe en lugar de facturar dos veces. No cambia el contrato documentado: un mismo `(key, RPU[, periodo])` sigue cobrándose una sola vez.

### Cambios de comportamiento
- **Las API keys nuevas requieren su propia cuenta de CFE (Mi Espacio) desde el inicio.** Las keys creadas a partir del 2026-09-15 no usan la cuenta de respaldo compartida: sin credencial propia registrada, `/consulta` con el proveedor `micfe` responde `401` con código `cfe_credentials` y las instrucciones de registro. Las keys anteriores conservan la cuenta de respaldo durante el periodo de gracia ya anunciado (hasta el 1 de octubre de 2026). Regístrala con `POST /api/v1/cfe-credentials`.
- **`POST /api/v1/cfe-credentials` ahora valida la credencial con un login real contra CFE antes de guardarla.** Login rechazado → `401` `cfe_credentials`; la cuenta exige cambio de contraseña obligatorio → `409` `cfe_password_change_required` (cámbiala en Mi Espacio y registra la nueva); portal de CFE inaccesible para validar → `503` con header `Retry-After`. Una credencial rechazada no se guarda; el `200 {"status": "stored"}` ahora garantiza que la credencial funcionaba al registrarse.

## 2026-09-14

### Corregido
- **`total_a_pagar` ya no es requerido en consultas `micfe` servidas desde caché.** El `400 total_a_pagar_required` ahora solo aplica cuando el recibo (o periodo) pedido no está en caché y hay que ir al portal — que es donde el enrolamiento realmente lo necesita. Un recibo ya cacheado se sirve sin el campo, así que las integraciones anteriores a `micfe` que no lo mandan siguen funcionando sobre RPUs ya consultados.
- **`pdf_url` ahora entrega el PDF oficial con el proveedor `micfe`.** Antes, con `micfe`, `GET pdf_url` respondía `202` indefinidamente (la obtención del PDF apuntaba al portal anterior, ya retirado). Ahora el CFDI oficial (Cadena Original, Folio Fiscal, sello SAT) se obtiene en la misma sesión que el XML, así que `pdf_url` resuelve a `200` con el `application/pdf` oficial sin necesidad de polling. El contrato no cambia (`pdf_url` nunca es `null`; sigue siendo oficial-only).

### Nuevo
- **Periodos anteriores con el proveedor `micfe`.** `"periodo": "YYYY-MM"` ahora funciona también por `micfe`: una vez enrolado el servicio, el portal lista su historial mensual completo (típicamente varios años hacia atrás — mucho más profundo que la ventana de ~4–5 meses del proveedor anterior). Igual que antes: la primera consulta descarga y cachea todos los periodos listados pero cobra solo el pedido; un periodo fuera de la lista regresa `404` con los disponibles, sin cobrar. Requiere `total_a_pagar` (el enrolamiento puede ocurrir en la misma llamada). Se retira el código de error `periodo_not_supported` (ese `400` ya no existe).
- **Campo `code` en todas las respuestas de error.** Cada error incluye ahora un código estable legible por máquinas junto al mensaje: `{"error": "<mensaje en español>", "code": "<snake_case>"}`. El mensaje puede cambiar; el código no — haz branching sobre `code` en lugar de parsear el mensaje. Destacados: los rechazos de enrolamiento `micfe` ahora distinguen `name_mismatch`, `total_mismatch` y `enroll_rejected`; `total_a_pagar_required` señala que faltó ese campo; `invalid_api_key` vs `cfe_credentials` desambiguan los dos casos de `401`. Lista completa por status en [llms.txt](llms.txt). Cambio aditivo: el campo `error` no cambia de forma.

## 2026-09-13

### Nuevo
- **Onboarding de credenciales CFE.** Nuevos endpoints `POST` / `GET` / `DELETE /api/v1/cfe-credentials` (autenticados con tu API key) para registrar tu propia cuenta de CFE (MiEspacio). Al registrarla, `/consulta` usa tu cuenta —donde tus RPU ya están enrolados— en lugar de la cuenta compartida. La contraseña nunca se devuelve en las respuestas.

## 2026-09-12

### Nuevo
- **Proveedor `micfe` (enrolamiento en MiCFE/MiEspacio) — la vía soportada de aquí en adelante.** CFE retiró el portal público anónimo que usaba el proveedor `gmx` (búsqueda por RPU + nombre). El nuevo proveedor `micfe` no hace una búsqueda anónima: **enrola el RPU como un "servicio"** en una cuenta de CFE y luego descarga su recibo. Se activa con `"provider": "micfe"` en el cuerpo o el header `X-CFE-Provider: micfe` en `POST /api/v1/consulta`. El proveedor por defecto sigue siendo `gmx`; `micfe` es opt-in.
- **Nuevo campo `total_a_pagar` en `POST /api/v1/consulta`.** String con el monto actual a pagar del recibo, **sin decimales**. Es **requerido cuando el proveedor efectivo es `micfe`**: CFE lo valida junto con el `rpu` y el `nombre` (que debe coincidir con la **razón social** registrada, más estricta que el nombre impreso). Con el proveedor por defecto no es necesario.

### Cambios de comportamiento
- **El proveedor `micfe` entrega solo el recibo más reciente.** No acepta `"periodo": "YYYY-MM"`; una consulta con `periodo` por `micfe` responde `400`.
- **Semántica de errores del enrolamiento `micfe`:**
  - `400` — falta `total_a_pagar`, o CFE rechaza el enrolamiento porque el `nombre` (razón social) o el `total_a_pagar` no coinciden con su registro (el mensaje trae el texto de CFE).
  - `401` — no hay credenciales de CFE válidas para atender la consulta (falta la credencial o CFE rechazó el login).
  - `409` (nuevo) — la cuenta de CFE requiere un cambio de contraseña obligatorio antes de poder usarse; actualízala en el portal de CFE (MiEspacio) y reintenta.
  - `503` — MiEspacio bloqueó temporalmente el acceso; reintenta tras el `Retry-After` (segundos).

## 2026-09-04

### Cambios de comportamiento
- **`pdf_url` sirve solo el PDF oficial de CFE (CFDI), nunca un facsímil.** Antes, si la generación del PDF oficial fallaba, el servicio servía un render sintético visualmente equivalente. Ahora `pdf_url` entrega **únicamente** el CFDI oficial (con Cadena Original, Folio Fiscal y sello del SAT). Mientras se está generando, un `GET` a `pdf_url` responde **`202`** con header `Retry-After` (segundos) y cuerpo `{"status": "pending"}` — haz polling hasta el `200` con el `application/pdf` oficial. `pdf_url` sigue sin ser nunca `null`.

## 2026-09-02

### Nuevo
- **Portal de facturación self-serve.** Facturas mensuales, recibos de pago y método de pago se administran ahora en el [portal de facturación de Stripe](https://billing.stripe.com/p/login/14AeVfcp14jd3l8fgu8IU00) (login con el correo de registro; Stripe envía un código de acceso). `GET /api/v1/balance` incluye la URL en el nuevo campo `billing_portal` (`null` en keys sin billing metered).

### Cambios de comportamiento
- **Nuevo estado `503` cuando el portal de CFE está fuera de servicio.** Cuando el portal responde con su propio aviso "Por el momento el servicio no se encuentra disponible", la API ahora responde **`503`** con el header `Retry-After` (segundos), en lugar del `404` genérico de antes. El `404` queda reservado para datos que realmente no coinciden (RPU/nombre) o periodos no disponibles: si recibes `503`, tus datos pueden estar bien — solo reintenta más tarde.
- **Pausa automática ante fallos consecutivos del portal.** Tras fallos consecutivos del portal de CFE, la API deja de intentar contra el portal durante una ventana (minutos) y responde `503` de inmediato; `Retry-After` indica cuánto falta. Reintentar antes de esa ventana no acelera nada — el primer intento después de `Retry-After` es el que vuelve a probar el portal.

## 2026-08-28

### Cambios de comportamiento
- **El proveedor `lisa` fue retirado.** GMX (el portal de CFE) es ahora el único proveedor; `provider: "auto"` equivale a `gmx`. Enviar `provider: "lisa"` (en el body o en el header `X-CFE-Provider`) responde `400` con un mensaje explícito de retiro.
- **`nombre` es siempre requerido en `POST /api/v1/consulta`.** Antes, una consulta sin `nombre` se atendía por el proveedor de respaldo (mucho más lento); ahora responde `400` pidiendo el nombre del titular.
- Se retiró el estado **`504`** de la tabla de errores: sólo lo producía el proveedor retirado.
- **La caché ya no sobrevive a la emisión del siguiente recibo.** Antes, un recibo consultado después de su `fecha_corte` se cacheaba 30 días fijos, lo que podía servir un recibo viejo hasta ~3 semanas después de que CFE emitiera el siguiente (notorio en tarifas mensuales como GDMTH). Ahora la expiración se limita a la fecha estimada de emisión del siguiente recibo (fin del siguiente ciclo de facturación + unos días de margen); si el siguiente recibo ya debería existir pero el portal aún no lo publica, la caché expira en 1 día para reintentarlo pronto. El campo `expires_at` de la respuesta refleja este límite.

## 2026-08-20

### Nuevo
- **Consultas de periodos anteriores** con `"periodo": "YYYY-MM"` en `POST /api/v1/consulta`. Devuelve el recibo **completo** de ese mes — en tarifas horarias (GDMTH) incluye su `desglose` de consumo y demanda por periodo horario, el dato que el `historial` del recibo vigente no trae. Cobro: 1 crédito por (api_key, RPU, periodo); repetir un periodo ya consultado es gratis para siempre (los recibos pasados son inmutables). El portal de CFE sólo expone los recibos más recientes (~4–5 meses en tarifas mensuales, ~1–2 años en bimestrales); un periodo fuera de esa ventana regresa `404` con la lista de periodos disponibles, sin cobrar. Requiere `nombre`. La respuesta incluye el campo `periodo` como eco.
- **`pdf_url` ahora sirve el PDF oficial de CFE** (el CFDI real con Cadena Original, Folio Fiscal y sello del SAT) también para recibos obtenidos por el proveedor GMX, no solo LISA. El archivo se procura en segundo plano al momento de la consulta y se sirve en la misma URL; `pdf_url` nunca es `null`.
- **`request_id`** en cada respuesta de `/api/v1/consulta`, devuelto también en el header `X-Request-ID`. Puedes enviar el tuyo (`X-Request-ID`, alfanumérico ≤64 chars) para correlacionar con tus sistemas. Inclúyelo al reportar problemas.
- **`xml_url`** y **`pdf_url`** documentados como campos a nivel raíz de la respuesta (URLs firmadas temporales al CFDI XML y al PDF oficial).

### Cambios de comportamiento
- **Fallo rápido ante RPU/nombre incorrectos.** Antes una consulta con nombre equivocado podía colgarse varios minutos (reintentos internos + proveedor de respaldo). Ahora responde en un solo intento:
  - Nombre vacío o inválido (p. ej. el literal `"null"`, `"undefined"`) → **400** inmediato.
  - RPU y nombre que no coinciden, o recibo no entregado por CFE → **404** rápido, sin colgarse.
- Se agregaron los estados **`404`** y **`504`** a la tabla de errores; el caso "RPU/nombre no coinciden" pasó de `502` a `404`.

## 2026-07-24 → 2026-08-19

### Nuevo
- **Desglose Base / Intermedia / Punta** (consumo y demanda) para tarifas horarias como **GDMTH**, en el objeto `data.desglose` y en cada entrada de `data.historial`. El histórico incluye solo demanda (CFE no desglosa el consumo histórico por periodo). En tarifas no horarias `desglose` es `null`.
- **`tarifa_reg`** — nombre regulado vigente de la tarifa. Los recibos GDMTH traen `tarifa: "HM"` (código legado) y `tarifa_reg: "GDMTH"`.
- **`hilos`** — hilos del servicio cuando CFE los incluye en el recibo (`null` si no).
