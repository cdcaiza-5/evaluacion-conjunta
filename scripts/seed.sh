#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

COMPOSE_ENV_FILE="${COMPOSE_ENV_FILE:-.env}"
API_BASE_URL="${API_BASE_URL:-https://localhost:8443}"
CA_CERT="${CA_CERT:-credentials/public/ca.crt}"
ADMIN_USERNAME="${SEED_ADMIN_USERNAME:-jperez}"
: "${SEED_ADMIN_PASSWORD:?Configura SEED_ADMIN_PASSWORD con la contraseña del usuario demo ADMIN}"

for command in docker curl jq; do
  command -v "$command" >/dev/null || { echo "Falta el comando requerido: $command" >&2; exit 1; }
done
[[ -f "$COMPOSE_ENV_FILE" ]] || { echo "No existe $COMPOSE_ENV_FILE; copia .env.example y configura secretos locales" >&2; exit 1; }
[[ -f "$CA_CERT" ]] || { echo "No existe $CA_CERT; ejecuta node scripts/setup-local-tls.mjs" >&2; exit 1; }

compose() { docker compose --env-file "$COMPOSE_ENV_FILE" "$@"; }
request() { curl --fail --silent --show-error --cacert "$CA_CERT" --max-time 20 "$@"; }

echo "[1/4] Bootstrap de rol CLIENTE"
compose exec -T users node dist/database/bootstrap-client-role.js
echo "[2/4] Seed idempotente de usuarios y roles"
compose exec -T users node dist/database/seed.js
echo "[3/4] Verificando que Products Service terminó su seed habilitado por PRODUCT_ENABLE_SEED=true"
compose exec -T products python -c 'from app.db.seed import seed_database; seed_database()'

echo "[4/4] Creando un pedido demo por la API (se omite si ya existe)"
token="$(printf '%s' "$(jq -n --arg identifier "$ADMIN_USERNAME" --arg password "$SEED_ADMIN_PASSWORD" '{identifier:$identifier,password:$password}')" \
  | request -H 'Content-Type: application/json' --data-binary @- "$API_BASE_URL/api/v1/auth/login" | jq -er '.accessToken')"
headers=(-H "Authorization: Bearer $token" -H 'Content-Type: application/json')
users="$(request "${headers[@]}" "$API_BASE_URL/api/v1/users?page=1&limit=100")"
products="$(request "${headers[@]}" "$API_BASE_URL/api/v1/products/?page=1&limit=100")"
user_id="$(jq -er '.data[] | select(.username == "mgomez") | .id' <<<"$users" | head -n 1)"
product_id="$(jq -er '.[] | select(.sku == "PROD-001" and .estado == true) | .id' <<<"$products" | head -n 1)"
[[ -n "$user_id" && -n "$product_id" ]] || { echo "No se encontró el usuario o producto demo" >&2; exit 1; }

orders="$(request "${headers[@]}" "$API_BASE_URL/api/v1/orders?size=100")"
if jq -e --arg user "$user_id" '.content[]? | select(.userId == $user and .observations == "seed:pedido-demo")' <<<"$orders" >/dev/null; then
  echo "El pedido demo ya existe; no se duplicó."
else
  payload="$(jq -n --arg userId "$user_id" --arg productId "$product_id" \
    '{userId:$userId,observations:"seed:pedido-demo",items:[{productId:$productId,quantity:1}]}')"
  request "${headers[@]}" --data-binary "$payload" "$API_BASE_URL/api/v1/orders" >/dev/null
  echo "Pedido demo creado mediante POST /api/v1/orders."
fi

report="$(request "${headers[@]}" "$API_BASE_URL/api/v1/orders/integrity")"
findings="$(jq -er '.findingCount // .findingsCount // 0' <<<"$report")"
[[ "$findings" == 0 ]] || { echo "La verificación de integridad encontró $findings hallazgo(s)" >&2; exit 1; }
echo "Integridad confirmada sin hallazgos."
