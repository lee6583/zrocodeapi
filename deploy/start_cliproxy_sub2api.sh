#!/usr/bin/env bash
set -euo pipefail

DEPLOY_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="${ENV_FILE:-$DEPLOY_DIR/.env}"
BIND_HOST="${BIND_HOST:-127.0.0.1}"
SERVER_PORT="${SERVER_PORT:-8084}"
ADMIN_EMAIL="${ADMIN_EMAIL:-admin@sub2api.local}"
ADMIN_PASSWORD="${ADMIN_PASSWORD:-}"
POSTGRES_PASSWORD="${POSTGRES_PASSWORD:-}"
JWT_SECRET="${JWT_SECRET:-}"
TOTP_ENCRYPTION_KEY="${TOTP_ENCRYPTION_KEY:-}"
RUN_MODE="${RUN_MODE:-standard}"
SERVER_MODE="${SERVER_MODE:-release}"
PUBLIC_API_BASE_URL="${PUBLIC_API_BASE_URL:-}"
APPLY_SITE_BRANDING="${APPLY_SITE_BRANDING:-false}"
PURCHASE_SUBSCRIPTION_ENABLED="${PURCHASE_SUBSCRIPTION_ENABLED:-}"

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "missing required command: $1" >&2
    exit 1
  }
}

generate_secret() {
  openssl rand -hex "$1"
}

require_cmd docker
require_cmd openssl

if [[ ! -f "$ENV_FILE" ]]; then
  if [[ -z "$ADMIN_PASSWORD" ]]; then
    ADMIN_PASSWORD="admin-$(generate_secret 8)"
  fi
  if [[ -z "$POSTGRES_PASSWORD" ]]; then
    POSTGRES_PASSWORD="$(generate_secret 16)"
  fi
  if [[ -z "$JWT_SECRET" ]]; then
    JWT_SECRET="$(generate_secret 32)"
  fi
  if [[ -z "$TOTP_ENCRYPTION_KEY" ]]; then
    TOTP_ENCRYPTION_KEY="$(generate_secret 32)"
  fi

  {
    printf 'BIND_HOST=%s\n' "$BIND_HOST"
    printf 'SERVER_PORT=%s\n' "$SERVER_PORT"
    printf 'RUN_MODE=%s\n' "$RUN_MODE"
    printf 'SERVER_MODE=%s\n' "$SERVER_MODE"
    printf 'APPLY_SITE_BRANDING=%s\n' "$APPLY_SITE_BRANDING"
    if [[ -n "$PURCHASE_SUBSCRIPTION_ENABLED" ]]; then
      printf 'PURCHASE_SUBSCRIPTION_ENABLED=%s\n' "$PURCHASE_SUBSCRIPTION_ENABLED"
    fi
    printf 'POSTGRES_PASSWORD=%s\n' "$POSTGRES_PASSWORD"
    printf 'JWT_SECRET=%s\n' "$JWT_SECRET"
    printf 'TOTP_ENCRYPTION_KEY=%s\n' "$TOTP_ENCRYPTION_KEY"
    printf 'ADMIN_EMAIL=%s\n' "$ADMIN_EMAIL"
    printf 'ADMIN_PASSWORD=%s\n' "$ADMIN_PASSWORD"
  } >"$ENV_FILE"
fi

set -a
source "$ENV_FILE"
set +a

if [[ -z "${PUBLIC_API_BASE_URL}" ]]; then
  PUBLIC_API_BASE_URL="http://${BIND_HOST}:${SERVER_PORT}"
fi

mkdir -p "$DEPLOY_DIR/data" "$DEPLOY_DIR/postgres_data" "$DEPLOY_DIR/redis_data"

docker compose \
  --env-file "$ENV_FILE" \
  -f "$DEPLOY_DIR/docker-compose.local.yml" \
  up -d

SUB2API_BASE_URL="${SUB2API_BASE_URL:-http://${BIND_HOST}:${SERVER_PORT}}"

ADMIN_EMAIL="$ADMIN_EMAIL" \
ADMIN_PASSWORD="$ADMIN_PASSWORD" \
SUB2API_BASE_URL="$SUB2API_BASE_URL" \
PUBLIC_API_BASE_URL="$PUBLIC_API_BASE_URL" \
APPLY_SITE_BRANDING="$APPLY_SITE_BRANDING" \
PURCHASE_SUBSCRIPTION_ENABLED="$PURCHASE_SUBSCRIPTION_ENABLED" \
"$DEPLOY_DIR/init_cliproxy_sub2api.sh"

cat <<EOF
Stack started.
Sub2API: ${SUB2API_BASE_URL}
Env File: ${ENV_FILE}
Bootstrap Output: ${DEPLOY_DIR}/.cliproxy-sub2api.env
EOF
