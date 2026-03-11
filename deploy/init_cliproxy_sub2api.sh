#!/usr/bin/env bash
set -euo pipefail

DEPLOY_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BOOTSTRAP_ENV_FILE="${BOOTSTRAP_ENV_FILE:-$DEPLOY_DIR/.cliproxy-sub2api.env}"
SUB2API_BASE_URL="${SUB2API_BASE_URL:-http://127.0.0.1:8084}"
PUBLIC_API_BASE_URL="${PUBLIC_API_BASE_URL:-$SUB2API_BASE_URL}"
ADMIN_EMAIL="${ADMIN_EMAIL:-admin@sub2api.local}"
ADMIN_PASSWORD="${ADMIN_PASSWORD:-}"
UPSTREAM_BASE_URL="${UPSTREAM_BASE_URL:-https://cliproxyapi-hbg5.onrender.com}"
UPSTREAM_API_KEY="${UPSTREAM_API_KEY:-lyfzsx2005}"
UPSTREAM_ACCOUNT_NAME="${UPSTREAM_ACCOUNT_NAME:-CLIProxyAPI Render OpenAI Upstream}"
APPLY_SITE_BRANDING="${APPLY_SITE_BRANDING:-false}"
SITE_NAME="${SITE_NAME:-CLIProxy Codex Gateway}"
SITE_SUBTITLE="${SITE_SUBTITLE:-购买套餐后生成个人子 API Key，用于 Codex / OpenAI Compatible 客户端}"
PURCHASE_SUBSCRIPTION_ENABLED="${PURCHASE_SUBSCRIPTION_ENABLED:-}"
PURCHASE_SUBSCRIPTION_URL="${PURCHASE_SUBSCRIPTION_URL:-}"
DEMO_USER_EMAIL="${DEMO_USER_EMAIL:-demo@sub2api.local}"
DEMO_USER_PASSWORD="${DEMO_USER_PASSWORD:-Demo123456!}"
DEMO_USER_NAME="${DEMO_USER_NAME:-demo}"
DEMO_KEY_NAME="${DEMO_KEY_NAME:-Demo Codex Key}"
ACCOUNT_CONCURRENCY="${ACCOUNT_CONCURRENCY:-50}"
ACCOUNT_PRIORITY="${ACCOUNT_PRIORITY:-0}"

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "missing required command: $1" >&2
    exit 1
  }
}

require_cmd curl
require_cmd jq

is_truthy() {
  local normalized
  normalized="$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')"
  case "$normalized" in
    1|true|yes|on) return 0 ;;
    *) return 1 ;;
  esac
}

http_request() {
  local method="$1"
  local path="$2"
  local auth_header="${3:-}"
  local body="${4:-}"
  local response_file
  local status
  local curl_args=()
  response_file="$(mktemp)"

  curl_args=(
    -sS
    -o "$response_file"
    -w '%{http_code}'
    -X "$method"
    -H 'Content-Type: application/json'
  )

  if [[ -n "$auth_header" ]]; then
    curl_args+=(-H "$auth_header")
  fi

  if [[ -n "$body" ]]; then
    status="$(
      curl "${curl_args[@]}" \
        --data "$body" \
        "${SUB2API_BASE_URL%/}${path}"
    )"
  else
    status="$(
      curl "${curl_args[@]}" \
        "${SUB2API_BASE_URL%/}${path}"
    )"
  fi

  if [[ "$status" -lt 200 || "$status" -ge 300 ]]; then
    echo "request failed: $method $path ($status)" >&2
    cat "$response_file" >&2
    rm -f "$response_file"
    exit 1
  fi

  cat "$response_file"
  rm -f "$response_file"
}

wait_for_service() {
  local attempts=0
  until curl -fsS "${SUB2API_BASE_URL%/}/health" >/dev/null 2>&1; do
    attempts=$((attempts + 1))
    if [[ "$attempts" -ge 90 ]]; then
      echo "sub2api is not healthy at ${SUB2API_BASE_URL}" >&2
      exit 1
    fi
    sleep 2
  done
}

login_admin() {
  if [[ -z "$ADMIN_PASSWORD" ]]; then
    echo "ADMIN_PASSWORD is required" >&2
    exit 1
  fi

  local login_payload
  login_payload="$(jq -n \
    --arg email "$ADMIN_EMAIL" \
    --arg password "$ADMIN_PASSWORD" \
    '{email: $email, password: $password, turnstile_token: ""}')"

  local response
  response="$(http_request POST "/api/v1/auth/login" "" "$login_payload")"
  ADMIN_TOKEN="$(jq -r '.data.access_token // empty' <<<"$response")"
  if [[ -z "$ADMIN_TOKEN" ]]; then
    echo "failed to obtain admin access token" >&2
    echo "$response" >&2
    exit 1
  fi
}

api_jwt() {
  local method="$1"
  local path="$2"
  local body="${3:-}"
  http_request "$method" "$path" "Authorization: Bearer $ADMIN_TOKEN" "$body"
}

api_user() {
  local token="$1"
  local method="$2"
  local path="$3"
  local body="${4:-}"
  http_request "$method" "$path" "Authorization: Bearer $token" "$body"
}

json_escape() {
  jq -rn --arg value "$1" '$value'
}

ensure_settings() {
  local current settings_payload purchase_enabled home_content client_base site_name site_subtitle purchase_url

  current="$(api_jwt GET "/api/v1/admin/settings")"
  current="$(jq '.data' <<<"$current")"
  client_base="${PUBLIC_API_BASE_URL%/}/v1"
  site_name="$(jq -r '.site_name // ""' <<<"$current")"
  site_subtitle="$(jq -r '.site_subtitle // ""' <<<"$current")"
  home_content="$(jq -r '.home_content // ""' <<<"$current")"
  purchase_enabled="$(jq -r '.purchase_subscription_enabled // false' <<<"$current")"
  purchase_url="$(jq -r '.purchase_subscription_url // ""' <<<"$current")"

  if is_truthy "$APPLY_SITE_BRANDING"; then
    site_name="$SITE_NAME"
    site_subtitle="$SITE_SUBTITLE"
    home_content="$(
      cat <<EOF
欢迎使用 ${SITE_NAME}

1. 套餐开通后，在用户后台新建你自己的子 API Key
2. Codex / OpenAI Compatible 客户端上游地址：
   ${client_base}
3. 认证方式：
   Authorization: Bearer 你的子 API Key
4. 不要使用管理员保存的上游 Key；每位用户都应使用自己的子 Key

已预置套餐：
- 2.9元codex90刀体验天卡：1 天 / 90 USD 额度
- 40元codex90刀月卡：30 天 / 90 USD 额度
- 60元codex135刀月卡：30 天 / 135 USD 额度
- 80元codex200刀月卡：30 天 / 200 USD 额度
- 160元codex300刀月卡：30 天 / 300 USD 额度
EOF
    )"
  fi

  if [[ -n "$PURCHASE_SUBSCRIPTION_ENABLED" ]]; then
    if is_truthy "$PURCHASE_SUBSCRIPTION_ENABLED"; then
      purchase_enabled=true
    else
      purchase_enabled=false
    fi
  fi

  if [[ -n "$PURCHASE_SUBSCRIPTION_URL" ]]; then
    purchase_enabled=true
    purchase_url="$PURCHASE_SUBSCRIPTION_URL"
  fi

  settings_payload="$(
    jq -n \
      --argjson current "$current" \
      --arg site_name "$site_name" \
      --arg site_subtitle "$site_subtitle" \
      --arg api_base_url "$PUBLIC_API_BASE_URL" \
      --arg purchase_url "$purchase_url" \
      --arg home_content "$home_content" \
      --argjson purchase_enabled "$purchase_enabled" \
      '{
        registration_enabled: true,
        email_verify_enabled: $current.email_verify_enabled,
        registration_email_suffix_whitelist: $current.registration_email_suffix_whitelist,
        promo_code_enabled: $current.promo_code_enabled,
        password_reset_enabled: $current.password_reset_enabled,
        invitation_code_enabled: $current.invitation_code_enabled,
        totp_enabled: $current.totp_enabled,
        smtp_host: $current.smtp_host,
        smtp_port: $current.smtp_port,
        smtp_username: $current.smtp_username,
        smtp_password: "",
        smtp_from_email: $current.smtp_from_email,
        smtp_from_name: $current.smtp_from_name,
        smtp_use_tls: $current.smtp_use_tls,
        turnstile_enabled: $current.turnstile_enabled,
        turnstile_site_key: $current.turnstile_site_key,
        turnstile_secret_key: "",
        linuxdo_connect_enabled: $current.linuxdo_connect_enabled,
        linuxdo_connect_client_id: $current.linuxdo_connect_client_id,
        linuxdo_connect_client_secret: "",
        linuxdo_connect_redirect_url: $current.linuxdo_connect_redirect_url,
        site_name: $site_name,
        site_logo: $current.site_logo,
        site_subtitle: $site_subtitle,
        api_base_url: $api_base_url,
        contact_info: $current.contact_info,
        doc_url: $current.doc_url,
        home_content: $home_content,
        hide_ccs_import_button: $current.hide_ccs_import_button,
        purchase_subscription_enabled: $purchase_enabled,
        purchase_subscription_url: $purchase_url,
        sora_client_enabled: $current.sora_client_enabled,
        custom_menu_items: $current.custom_menu_items,
        default_concurrency: $current.default_concurrency,
        default_balance: $current.default_balance,
        default_subscriptions: $current.default_subscriptions,
        enable_model_fallback: $current.enable_model_fallback,
        fallback_model_anthropic: $current.fallback_model_anthropic,
        fallback_model_openai: $current.fallback_model_openai,
        fallback_model_gemini: $current.fallback_model_gemini,
        fallback_model_antigravity: $current.fallback_model_antigravity,
        enable_identity_patch: $current.enable_identity_patch,
        identity_patch_prompt: $current.identity_patch_prompt,
        ops_monitoring_enabled: $current.ops_monitoring_enabled,
        ops_realtime_monitoring_enabled: $current.ops_realtime_monitoring_enabled,
        ops_query_mode_default: $current.ops_query_mode_default,
        ops_metrics_interval_seconds: $current.ops_metrics_interval_seconds,
        min_claude_code_version: $current.min_claude_code_version,
        allow_ungrouped_key_scheduling: $current.allow_ungrouped_key_scheduling
      }'
  )"

  api_jwt PUT "/api/v1/admin/settings" "$settings_payload" >/dev/null
}

ensure_group() {
  local code="$1"
  local name="$2"
  local description="$3"
  local limit_kind="$4"
  local limit_value="$5"
  local list_resp group_id payload

  list_resp="$(api_jwt GET "/api/v1/admin/groups/all?platform=openai")"
  group_id="$(
    jq -r \
      --arg name "$name" \
      --arg limit_kind "$limit_kind" \
      --argjson limit_value "$limit_value" \
      '
        [
          .data[]
          | select(.subscription_type == "subscription")
          | select(
              (.name == $name)
              or (
                $limit_kind == "daily"
                and .daily_limit_usd == $limit_value
                and .weekly_limit_usd == null
                and .monthly_limit_usd == null
              )
              or (
                $limit_kind == "monthly"
                and .monthly_limit_usd == $limit_value
                and .daily_limit_usd == null
                and .weekly_limit_usd == null
              )
            )
        ]
        | sort_by(.id)
        | .[0].id // empty
      ' <<<"$list_resp"
  )"

  payload="$(
    jq -n \
      --arg name "$name" \
      --arg description "$description" \
      --arg limit_kind "$limit_kind" \
      --argjson limit_value "$limit_value" \
      '{
        name: $name,
        description: $description,
        platform: "openai",
        rate_multiplier: 1,
        is_exclusive: false,
        subscription_type: "subscription",
        daily_limit_usd: (if $limit_kind == "daily" then $limit_value else null end),
        weekly_limit_usd: null,
        monthly_limit_usd: (if $limit_kind == "monthly" then $limit_value else null end),
        allow_messages_dispatch: false
      }'
  )"

  if [[ -z "$group_id" ]]; then
    group_id="$(api_jwt POST "/api/v1/admin/groups" "$payload" | jq -r '.data.id')"
  else
    api_jwt PUT "/api/v1/admin/groups/${group_id}" "$payload" >/dev/null
  fi

  set_group_id "$code" "$group_id"
}

ensure_account() {
  local group_ids_json list_resp account_id create_payload update_payload
  group_ids_json="$(all_group_ids_json)"
  list_resp="$(api_jwt GET "/api/v1/admin/accounts?page=1&page_size=200")"
  account_id="$(jq -r --arg name "$UPSTREAM_ACCOUNT_NAME" '.data.items[] | select(.name == $name) | .id' <<<"$list_resp" | head -n1)"

  create_payload="$(
    jq -n \
      --arg name "$UPSTREAM_ACCOUNT_NAME" \
      --arg notes "Bootstrap for CLIProxyAPI upstream ${UPSTREAM_BASE_URL}" \
      --arg base_url "$UPSTREAM_BASE_URL" \
      --arg api_key "$UPSTREAM_API_KEY" \
      --argjson group_ids "$group_ids_json" \
      --argjson concurrency "$ACCOUNT_CONCURRENCY" \
      --argjson priority "$ACCOUNT_PRIORITY" \
      '{
        name: $name,
        notes: $notes,
        platform: "openai",
        type: "apikey",
        credentials: {
          base_url: $base_url,
          api_key: $api_key
        },
        extra: {
          openai_apikey_responses_websockets_v2_enabled: true
        },
        concurrency: $concurrency,
        priority: $priority,
        group_ids: $group_ids
      }'
  )"

  update_payload="$(
    jq -n \
      --arg name "$UPSTREAM_ACCOUNT_NAME" \
      --arg notes "Bootstrap for CLIProxyAPI upstream ${UPSTREAM_BASE_URL}" \
      --arg base_url "$UPSTREAM_BASE_URL" \
      --arg api_key "$UPSTREAM_API_KEY" \
      --argjson group_ids "$group_ids_json" \
      --argjson concurrency "$ACCOUNT_CONCURRENCY" \
      --argjson priority "$ACCOUNT_PRIORITY" \
      '{
        name: $name,
        notes: $notes,
        status: "active",
        credentials: {
          base_url: $base_url,
          api_key: $api_key
        },
        extra: {
          openai_apikey_responses_websockets_v2_enabled: true
        },
        concurrency: $concurrency,
        priority: $priority,
        group_ids: $group_ids
      }'
  )"

  if [[ -z "$account_id" ]]; then
    account_id="$(api_jwt POST "/api/v1/admin/accounts" "$create_payload" | jq -r '.data.id')"
  else
    api_jwt PUT "/api/v1/admin/accounts/${account_id}" "$update_payload" >/dev/null
  fi

  ACCOUNT_ID="$account_id"
}

ensure_admin_api_key() {
  local saved_key=""

  if [[ -f "$BOOTSTRAP_ENV_FILE" ]]; then
    set -a
    source "$BOOTSTRAP_ENV_FILE"
    set +a
    saved_key="${SUB2API_ADMIN_API_KEY:-}"
  fi

  if [[ -n "$saved_key" ]]; then
    ADMIN_API_KEY="$saved_key"
    return
  fi

  ADMIN_API_KEY="$(api_jwt POST "/api/v1/admin/settings/admin-api-key/regenerate" | jq -r '.data.key')"
  if [[ -z "$ADMIN_API_KEY" ]]; then
    echo "failed to generate admin api key" >&2
    exit 1
  fi
}

ensure_demo_user() {
  local users_resp user_id create_payload update_payload

  users_resp="$(api_jwt GET "/api/v1/admin/users?page=1&page_size=200&search=${DEMO_USER_EMAIL}")"
  user_id="$(jq -r --arg email "$DEMO_USER_EMAIL" '.data.items[] | select(.email == $email) | .id' <<<"$users_resp" | head -n1)"

  create_payload="$(
    jq -n \
      --arg email "$DEMO_USER_EMAIL" \
      --arg password "$DEMO_USER_PASSWORD" \
      --arg username "$DEMO_USER_NAME" \
      '{
        email: $email,
        password: $password,
        username: $username,
        notes: "Bootstrap demo user",
        balance: 0,
        concurrency: 5,
        allowed_groups: [],
        sora_storage_quota_bytes: 0
      }'
  )"

  if [[ -z "$user_id" ]]; then
    user_id="$(api_jwt POST "/api/v1/admin/users" "$create_payload" | jq -r '.data.id')"
  else
    update_payload="$(
      jq -n \
        --arg password "$DEMO_USER_PASSWORD" \
        --arg username "$DEMO_USER_NAME" \
        '{password: $password, username: $username, concurrency: 5, status: "active"}'
    )"
    api_jwt PUT "/api/v1/admin/users/${user_id}" "$update_payload" >/dev/null
  fi

  DEMO_USER_ID="$user_id"
}

ensure_demo_subscription() {
  local target_group_id subs_resp sub_id assign_payload
  target_group_id="$(get_group_id "MONTH_90")"
  subs_resp="$(api_jwt GET "/api/v1/admin/users/${DEMO_USER_ID}/subscriptions")"
  sub_id="$(jq -r --argjson group_id "$target_group_id" '.data[] | select(.group_id == $group_id and .status == "active") | .id' <<<"$subs_resp" | head -n1)"

  if [[ -n "$sub_id" ]]; then
    DEMO_SUBSCRIPTION_ID="$sub_id"
    return
  fi

  assign_payload="$(
    jq -n \
      --argjson user_id "$DEMO_USER_ID" \
      --argjson group_id "$target_group_id" \
      '{user_id: $user_id, group_id: $group_id, validity_days: 30, notes: "Bootstrap demo package MONTH_90"}'
  )"

  DEMO_SUBSCRIPTION_ID="$(api_jwt POST "/api/v1/admin/subscriptions/assign" "$assign_payload" | jq -r '.data.id')"
}

login_demo_user() {
  local login_payload response
  login_payload="$(jq -n \
    --arg email "$DEMO_USER_EMAIL" \
    --arg password "$DEMO_USER_PASSWORD" \
    '{email: $email, password: $password, turnstile_token: ""}')"
  response="$(http_request POST "/api/v1/auth/login" "" "$login_payload")"
  DEMO_USER_TOKEN="$(jq -r '.data.access_token // empty' <<<"$response")"
  if [[ -z "$DEMO_USER_TOKEN" ]]; then
    echo "failed to login demo user" >&2
    echo "$response" >&2
    exit 1
  fi
}

ensure_demo_key() {
  local list_resp key_id create_payload
  list_resp="$(api_user "$DEMO_USER_TOKEN" GET "/api/v1/keys?page=1&page_size=100")"
  key_id="$(jq -r --arg name "$DEMO_KEY_NAME" '.data.items[] | select(.name == $name) | .id' <<<"$list_resp" | head -n1)"

  if [[ -n "$key_id" ]]; then
    DEMO_KEY_ID="$key_id"
    DEMO_KEY_VALUE="$(jq -r --argjson id "$key_id" '.data.items[] | select(.id == $id) | .key' <<<"$list_resp" | head -n1)"
    return
  fi

  create_payload="$(
    jq -n \
      --arg name "$DEMO_KEY_NAME" \
      --argjson group_id "$(get_group_id "MONTH_90")" \
      '{name: $name, group_id: $group_id}'
  )"

  list_resp="$(api_user "$DEMO_USER_TOKEN" POST "/api/v1/keys" "$create_payload")"
  DEMO_KEY_ID="$(jq -r '.data.id' <<<"$list_resp")"
  DEMO_KEY_VALUE="$(jq -r '.data.key' <<<"$list_resp")"
}

verify_gateway() {
  local models_resp model_count
  models_resp="$(
    curl -sS \
      -H "Authorization: Bearer ${DEMO_KEY_VALUE}" \
      "${SUB2API_BASE_URL%/}/v1/models"
  )"
  model_count="$(jq -r '.data | length' <<<"$models_resp" 2>/dev/null || true)"
  if [[ -z "$model_count" || "$model_count" == "null" || "$model_count" == "0" ]]; then
    echo "gateway verification failed" >&2
    echo "$models_resp" >&2
    exit 1
  fi
  VERIFIED_MODEL_COUNT="$model_count"
}

write_bootstrap_env() {
  {
    printf 'SUB2API_BASE_URL=%q\n' "$SUB2API_BASE_URL"
    printf 'PUBLIC_API_BASE_URL=%q\n' "$PUBLIC_API_BASE_URL"
    printf 'SUB2API_CLIENT_BASE_URL=%q\n' "${PUBLIC_API_BASE_URL%/}/v1"
    printf 'SUB2API_ADMIN_EMAIL=%q\n' "$ADMIN_EMAIL"
    printf 'SUB2API_ADMIN_PASSWORD=%q\n' "$ADMIN_PASSWORD"
    printf 'SUB2API_ADMIN_API_KEY=%q\n' "$ADMIN_API_KEY"
    printf 'UPSTREAM_BASE_URL=%q\n' "$UPSTREAM_BASE_URL"
    printf 'UPSTREAM_API_KEY=%q\n' "$UPSTREAM_API_KEY"
    printf 'UPSTREAM_ACCOUNT_NAME=%q\n' "$UPSTREAM_ACCOUNT_NAME"
    printf 'UPSTREAM_ACCOUNT_ID=%q\n' "$ACCOUNT_ID"
    printf 'GROUP_DAY_90_ID=%q\n' "$GROUP_DAY_90_ID"
    printf 'GROUP_MONTH_90_ID=%q\n' "$GROUP_MONTH_90_ID"
    printf 'GROUP_MONTH_135_ID=%q\n' "$GROUP_MONTH_135_ID"
    printf 'GROUP_MONTH_200_ID=%q\n' "$GROUP_MONTH_200_ID"
    printf 'GROUP_MONTH_300_ID=%q\n' "$GROUP_MONTH_300_ID"
    printf 'DEMO_USER_ID=%q\n' "$DEMO_USER_ID"
    printf 'DEMO_USER_EMAIL=%q\n' "$DEMO_USER_EMAIL"
    printf 'DEMO_USER_PASSWORD=%q\n' "$DEMO_USER_PASSWORD"
    printf 'DEMO_KEY_ID=%q\n' "$DEMO_KEY_ID"
    printf 'DEMO_KEY_VALUE=%q\n' "$DEMO_KEY_VALUE"
    printf 'VERIFIED_MODEL_COUNT=%q\n' "$VERIFIED_MODEL_COUNT"
  } >"$BOOTSTRAP_ENV_FILE"
}

print_summary() {
  cat <<EOF
Sub2API bootstrap completed.
Base URL: ${SUB2API_BASE_URL}
Client Base URL: ${PUBLIC_API_BASE_URL%/}/v1
Upstream Account ID: ${ACCOUNT_ID}
Group IDs:
  DAY_90=${GROUP_DAY_90_ID}
  MONTH_90=${GROUP_MONTH_90_ID}
  MONTH_135=${GROUP_MONTH_135_ID}
  MONTH_200=${GROUP_MONTH_200_ID}
  MONTH_300=${GROUP_MONTH_300_ID}
Demo User: ${DEMO_USER_EMAIL}
Demo Key: ${DEMO_KEY_VALUE}
Verified Models: ${VERIFIED_MODEL_COUNT}
Saved: ${BOOTSTRAP_ENV_FILE}
EOF
}

set_group_id() {
  local code="$1"
  local value="$2"
  case "$code" in
    DAY_90) GROUP_DAY_90_ID="$value" ;;
    MONTH_90) GROUP_MONTH_90_ID="$value" ;;
    MONTH_135) GROUP_MONTH_135_ID="$value" ;;
    MONTH_200) GROUP_MONTH_200_ID="$value" ;;
    MONTH_300) GROUP_MONTH_300_ID="$value" ;;
    *)
      echo "unknown group code: $code" >&2
      exit 1
      ;;
  esac
}

get_group_id() {
  local code="$1"
  case "$code" in
    DAY_90) printf '%s' "$GROUP_DAY_90_ID" ;;
    MONTH_90) printf '%s' "$GROUP_MONTH_90_ID" ;;
    MONTH_135) printf '%s' "$GROUP_MONTH_135_ID" ;;
    MONTH_200) printf '%s' "$GROUP_MONTH_200_ID" ;;
    MONTH_300) printf '%s' "$GROUP_MONTH_300_ID" ;;
    *)
      echo "unknown group code: $code" >&2
      exit 1
      ;;
  esac
}

all_group_ids_json() {
  jq -n \
    --argjson day_90 "$GROUP_DAY_90_ID" \
    --argjson month_90 "$GROUP_MONTH_90_ID" \
    --argjson month_135 "$GROUP_MONTH_135_ID" \
    --argjson month_200 "$GROUP_MONTH_200_ID" \
    --argjson month_300 "$GROUP_MONTH_300_ID" \
    '[$day_90, $month_90, $month_135, $month_200, $month_300]'
}

ADMIN_TOKEN=""
ADMIN_API_KEY=""
ACCOUNT_ID=""
GROUP_DAY_90_ID=""
GROUP_MONTH_90_ID=""
GROUP_MONTH_135_ID=""
GROUP_MONTH_200_ID=""
GROUP_MONTH_300_ID=""
DEMO_USER_ID=""
DEMO_USER_TOKEN=""
DEMO_SUBSCRIPTION_ID=""
DEMO_KEY_ID=""
DEMO_KEY_VALUE=""
VERIFIED_MODEL_COUNT=""

wait_for_service
login_admin
ensure_settings
ensure_group "DAY_90" "2.9元codex90刀体验天卡" "1 天有效，90 USD 日额度，对应 DAY_90 套餐" "daily" "90"
ensure_group "MONTH_90" "40元codex90刀月卡" "30 天有效，90 USD 月额度，对应 MONTH_90 套餐" "monthly" "90"
ensure_group "MONTH_135" "60元codex135刀月卡" "30 天有效，135 USD 月额度，对应 MONTH_135 套餐" "monthly" "135"
ensure_group "MONTH_200" "80元codex200刀月卡" "30 天有效，200 USD 月额度，对应 MONTH_200 套餐" "monthly" "200"
ensure_group "MONTH_300" "160元codex300刀月卡" "30 天有效，300 USD 月额度，对应 MONTH_300 套餐" "monthly" "300"
ensure_account
ensure_admin_api_key
ensure_demo_user
ensure_demo_subscription
login_demo_user
ensure_demo_key
verify_gateway
write_bootstrap_env
print_summary
