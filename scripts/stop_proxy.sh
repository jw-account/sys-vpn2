#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
RUNTIME_DIR="$ROOT_DIR/.runtime"

stop_one() {
  local name=$1
  local pid_file="$RUNTIME_DIR/${name}.pid"

  if [[ ! -f "$pid_file" ]]; then
    return
  fi

  local pid
  pid=$(cat "$pid_file")
  if kill -0 "$pid" 2>/dev/null; then
    kill "$pid"
  fi
  rm -f "$pid_file"
}

stop_one "chisel"
stop_one "mihomo"

echo "Proxy processes stopped."
