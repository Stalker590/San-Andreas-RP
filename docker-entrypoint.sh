#!/usr/bin/env bash
# =============================================================================
#  SAN ANDREAS RP — Docker Entrypoint (open.mp Thin Game Server Node)
#  1. Injects OMP_* environment variables & sarp_bridge plugin into config.json.
#  2. Generates scriptfiles/sarp_bridge.ini for the sarpEngine HTTP bridge.
#  3. Launches ./omp-server as PID 1 via exec.
# =============================================================================
set -euo pipefail

APP_DIR="${SARP_APP_DIR:-/opt/omp-server}"
cd "${APP_DIR}"

: "${SARP_ENGINE_URL:=http://sarp-nginx:80/api/v1}"
: "${SARP_REALM_ID:=sa_main}"
: "${SARP_BRIDGE_SECRET:=sarp_bridge_shared_hmac_secret_2026}"
: "${SARP_BRIDGE_WORKERS:=8}"
: "${SARP_BRIDGE_TIMEOUT_MS:=5000}"

: "${OMP_SERVER_NAME:=SAN ANDREAS RP | English Roleplay}"
: "${OMP_LANGUAGE:=English}"
: "${OMP_MAX_PLAYERS:=500}"
: "${OMP_PORT:=7777}"
: "${OMP_BIND_ADDRESS:=0.0.0.0}"
: "${OMP_RCON_ENABLE:=false}"
: "${OMP_RCON_PASSWORD:=change_rcon_secret_in_production}"
: "${OMP_ANNOUNCE:=false}"
: "${OMP_ENABLE_QUERY:=true}"
: "${OMP_SERVER_PASSWORD:=}"
: "${OMP_WEBSITE:=}"
: "${OMP_DISCORD_INVITE:=}"

mkdir -p "${APP_DIR}/scriptfiles" "${APP_DIR}/logs" "${APP_DIR}/scriptfiles/backups"

CONFIG_FILE="${APP_DIR}/config.json"
CONFIG_TEMPLATE="${APP_DIR}/config.template.json"

if [[ -f "${CONFIG_TEMPLATE}" && ! -f "${CONFIG_FILE}" ]]; then
    cp "${CONFIG_TEMPLATE}" "${CONFIG_FILE}"
fi

if [[ -f "${CONFIG_FILE}" ]] && command -v jq >/dev/null 2>&1; then
    TEMP_JSON="$(mktemp "${APP_DIR}/config.json.XXXXXX")"
    jq \
        --arg name "${OMP_SERVER_NAME}" \
        --arg lang "${OMP_LANGUAGE}" \
        --arg bind "${OMP_BIND_ADDRESS}" \
        --arg rcon_pass "${OMP_RCON_PASSWORD}" \
        --arg srv_pass "${OMP_SERVER_PASSWORD}" \
        --arg website "${OMP_WEBSITE}" \
        --arg discord "${OMP_DISCORD_INVITE}" \
        --argjson max_players "${OMP_MAX_PLAYERS}" \
        --argjson port "${OMP_PORT}" \
        --argjson rcon_enable "${OMP_RCON_ENABLE}" \
        --argjson announce "${OMP_ANNOUNCE}" \
        --argjson enable_query "${OMP_ENABLE_QUERY}" \
        '.name = $name
         | .language = $lang
         | .max_players = $max_players
         | .network.port = $port
         | .network.bind = $bind
         | .artwork.port = $port
         | .rcon.enable = $rcon_enable
         | .rcon.password = $rcon_pass
         | .announce = $announce
         | .enable_query = $enable_query
         | .password = $srv_pass
         | .website = $website
         | .discord.invite = $discord
         | .pawn.legacy_plugins = ["sarp_bridge", "streamer", "pawnregex", "bcrypt"]' \
        "${CONFIG_FILE}" > "${TEMP_JSON}"
    mv "${TEMP_JSON}" "${CONFIG_FILE}"
    chmod 0640 "${CONFIG_FILE}"
    echo "[entrypoint] config.json updated (name='${OMP_SERVER_NAME}', port=${OMP_PORT}, max_players=${OMP_MAX_PLAYERS})."
fi

write_bridge_ini() {
    local target_path="$1"
    cat > "${target_path}" <<EOF
engine_url = ${SARP_ENGINE_URL}
realm_id = ${SARP_REALM_ID}
bridge_secret = ${SARP_BRIDGE_SECRET}
worker_threads = ${SARP_BRIDGE_WORKERS}
timeout_ms = ${SARP_BRIDGE_TIMEOUT_MS}
mapping_file = scriptfiles/sa_mapping.json
EOF
    chmod 0600 "${target_path}"
}

write_bridge_ini "${APP_DIR}/scriptfiles/sarp_bridge.ini"
write_bridge_ini "${APP_DIR}/sarp_bridge.ini"
echo "[entrypoint] Generated sarp_bridge.ini (url=${SARP_ENGINE_URL}, realm=${SARP_REALM_ID}, workers=${SARP_BRIDGE_WORKERS})."

rm -f "${APP_DIR}/mysql.ini" "${APP_DIR}/scriptfiles/mysql.ini"

if [[ $# -gt 0 ]]; then
    exec "$@"
else
    echo "[entrypoint] Starting open.mp server node (./omp-server, realm=${SARP_REALM_ID})..."
    exec ./omp-server
fi
