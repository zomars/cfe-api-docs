#!/bin/sh
# CFE API - cURL example

API_KEY="cfe_xxxxxxxx"
RPU="123456789012"
NOMBRE="JUAN PEREZ"
TOTAL_A_PAGAR="1234"

# Consulta. Desde el 2026-10-11 toda consulta va por el proveedor MiCFE: enrola
# el RPU como servicio en una cuenta de CFE y descarga su recibo. Requiere
# total_a_pagar (monto actual a pagar del recibo, sin decimales) cuando el recibo
# no está en caché; CFE valida rpu + nombre (razón social) + total_a_pagar. El
# nombre debe ser la razón social. "provider" es opcional y se puede omitir.
curl -X POST https://cfe-api.fly.dev/api/v1/consulta \
  -H "X-API-Key: $API_KEY" \
  -H "Content-Type: application/json" \
  -d "{\"rpu\":\"$RPU\",\"nombre\":\"$NOMBRE\",\"total_a_pagar\":\"$TOTAL_A_PAGAR\"}"
# La respuesta incluye data.hilos cuando CFE lo publica; si no, data.hilos es null.

# Consulta de un periodo anterior (recibo completo de ese mes, incl. desglose
# horario en tarifas como GDMTH). 1 crédito por periodo; repetirlo es gratis.
# Con micfe incluye total_a_pagar (el enrolamiento puede ocurrir en la llamada).
curl -X POST https://cfe-api.fly.dev/api/v1/consulta \
  -H "X-API-Key: $API_KEY" \
  -H "Content-Type: application/json" \
  -d "{\"rpu\":\"$RPU\",\"nombre\":\"$NOMBRE\",\"provider\":\"micfe\",\"total_a_pagar\":\"$TOTAL_A_PAGAR\",\"periodo\":\"2026-06\"}"
# El portal lista el historial mensual completo del servicio enrolado
# (típicamente varios años); un periodo fuera regresa 404 con los disponibles.

# Saldo
curl https://cfe-api.fly.dev/api/v1/balance \
  -H "X-API-Key: $API_KEY"
