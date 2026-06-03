#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
BIN_DIR="$ROOT_DIR/.tools/bin"
RUNTIME_DIR="$ROOT_DIR/.runtime"
LOG_DIR="$RUNTIME_DIR/logs"
MIHOMO_HOME="$RUNTIME_DIR/mihomo"
ENV_FILE="$ROOT_DIR/.proxy.env"

mkdir -p "$LOG_DIR" "$MIHOMO_HOME"

require_binary() {
  local path=$1
  if [[ ! -x "$path" ]]; then
    echo "Missing binary: $path" >&2
    echo "Run scripts/install_proxy.sh first." >&2
    exit 1
  fi
}

random_token() {
  hexdump -vn 12 -e '/1 "%02x"' /dev/urandom
}

write_default_env() {
  cat > "$ENV_FILE" <<EOF
CHISEL_PORT=8080
LOCAL_FORWARD_PORT=1080
MIHOMO_PORT=7890
CHISEL_AUTH=proxy:$(random_token)
MIHOMO_API_SECRET=$(random_token)
EOF
  chmod 0600 "$ENV_FILE"
}

stop_if_running() {
  local name=$1
  local pid_file="$RUNTIME_DIR/${name}.pid"

  if [[ -f "$pid_file" ]]; then
    local pid
    pid=$(cat "$pid_file")
    if kill -0 "$pid" 2>/dev/null; then
      kill "$pid"
    fi
    rm -f "$pid_file"
  fi
}

ensure_public_port() {
  local port=$1
  local attempt

  if [[ -z "${CODESPACE_NAME:-}" ]]; then
    return
  fi

  for attempt in 1 2 3 4 5 6 7 8 9 10; do
    if gh codespace ports visibility "${port}:public" -c "$CODESPACE_NAME" >/dev/null 2>&1; then
      return
    fi
  done
}

write_mihomo_config() {
  cat > "$MIHOMO_HOME/config.yaml" <<EOF
mixed-port: ${MIHOMO_PORT}
allow-lan: false
bind-address: 127.0.0.1
mode: rule
log-level: info
ipv6: false
external-controller: 127.0.0.1:9090
secret: ${MIHOMO_API_SECRET}
rules:
  - MATCH,DIRECT
EOF
}

require_binary "$BIN_DIR/mihomo"
require_binary "$BIN_DIR/chisel"

if [[ ! -f "$ENV_FILE" ]]; then
  write_default_env
fi

set -a
source "$ENV_FILE"
set +a

write_mihomo_config

stop_if_running "mihomo"
stop_if_running "chisel"

nohup "$BIN_DIR/mihomo" -d "$MIHOMO_HOME" -f "$MIHOMO_HOME/config.yaml" > "$LOG_DIR/mihomo.log" 2>&1 &
echo $! > "$RUNTIME_DIR/mihomo.pid"

nohup "$BIN_DIR/chisel" server --socks5 --port "$CHISEL_PORT" --auth "$CHISEL_AUTH" > "$LOG_DIR/chisel.log" 2>&1 &
echo $! > "$RUNTIME_DIR/chisel.pid"

if [[ -n "${CODESPACE_NAME:-}" ]]; then
  ensure_public_port "$CHISEL_PORT"
  PUBLIC_URL="https://${CODESPACE_NAME}-${CHISEL_PORT}.${GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN:-app.github.dev}"
else
  PUBLIC_URL="http://127.0.0.1:${CHISEL_PORT}"
fi

cat <<EOF
Proxy processes started.

Public chisel URL:
  ${PUBLIC_URL}

Local client command:
  chisel client --auth '${CHISEL_AUTH}' ${PUBLIC_URL} ${LOCAL_FORWARD_PORT}:127.0.0.1:${MIHOMO_PORT}

Then set your local app or system proxy to:
  http://127.0.0.1:${LOCAL_FORWARD_PORT}
  socks5://127.0.0.1:${LOCAL_FORWARD_PORT}

Logs:
  $LOG_DIR/mihomo.log
  $LOG_DIR/chisel.log
EOF
