#!/usr/bin/env bash
set -euo pipefail

DEPLOY_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BOOTSTRAP_ENV_FILE="${BOOTSTRAP_ENV_FILE:-$DEPLOY_DIR/.cliproxy-sub2api.env}"

if [[ ! -f "$BOOTSTRAP_ENV_FILE" ]]; then
  echo "bootstrap env not found: $BOOTSTRAP_ENV_FILE" >&2
  exit 1
fi

set -a
source "$BOOTSTRAP_ENV_FILE"
set +a

USER_ID="${1:-}"
PACKAGE_CODE="${2:-}"
NOTES="${3:-manual package grant}"

if [[ -z "$USER_ID" || -z "$PACKAGE_CODE" ]]; then
  echo "usage: $0 <user_id> <DAY_90|MONTH_90|MONTH_135|MONTH_200|MONTH_300> [notes]" >&2
  exit 1
fi

case "$PACKAGE_CODE" in
  DAY_90)
    GROUP_ID="$GROUP_DAY_90_ID"
    VALIDITY_DAYS=1
    ;;
  MONTH_90)
    GROUP_ID="$GROUP_MONTH_90_ID"
    VALIDITY_DAYS=30
    ;;
  MONTH_135)
    GROUP_ID="$GROUP_MONTH_135_ID"
    VALIDITY_DAYS=30
    ;;
  MONTH_200)
    GROUP_ID="$GROUP_MONTH_200_ID"
    VALIDITY_DAYS=30
    ;;
  MONTH_300)
    GROUP_ID="$GROUP_MONTH_300_ID"
    VALIDITY_DAYS=30
    ;;
  *)
    echo "unknown package code: $PACKAGE_CODE" >&2
    exit 1
    ;;
esac

PAYLOAD="$(
  jq -n \
    --argjson user_id "$USER_ID" \
    --argjson group_id "$GROUP_ID" \
    --argjson validity_days "$VALIDITY_DAYS" \
    --arg notes "$NOTES" \
    '{
      user_id: $user_id,
      group_id: $group_id,
      validity_days: $validity_days,
      notes: $notes
    }'
)"

curl -sS \
  -X POST \
  -H "x-api-key: ${SUB2API_ADMIN_API_KEY}" \
  -H "Content-Type: application/json" \
  --data "$PAYLOAD" \
  "${SUB2API_BASE_URL%/}/api/v1/admin/subscriptions/assign" | jq
