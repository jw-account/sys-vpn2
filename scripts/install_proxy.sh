#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
BIN_DIR="$ROOT_DIR/.tools/bin"
TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

mkdir -p "$BIN_DIR"

arch=$(uname -m)
case "$arch" in
  x86_64|amd64)
    mihomo_arch="amd64"
    chisel_arch="amd64"
    ;;
  aarch64|arm64)
    mihomo_arch="arm64"
    chisel_arch="arm64"
    ;;
  *)
    echo "Unsupported architecture: $arch" >&2
    exit 1
    ;;
esac

download_gz_binary() {
  local url=$1
  local output=$2
  local archive="$TMP_DIR/$(basename "$url")"

  echo "Downloading $(basename "$output")"
  curl -fsSL "$url" -o "$archive"
  gzip -dc "$archive" > "$output"
  chmod 0755 "$output"
}

download_gz_binary \
  "https://github.com/MetaCubeX/mihomo/releases/download/v1.19.0/mihomo-linux-${mihomo_arch}-v1.19.0.gz" \
  "$BIN_DIR/mihomo"

download_gz_binary \
  "https://github.com/jpillora/chisel/releases/download/v1.10.0/chisel_1.10.0_linux_${chisel_arch}.gz" \
  "$BIN_DIR/chisel"

echo
echo "Installed binaries:"
echo "  $BIN_DIR/mihomo"
echo "  $BIN_DIR/chisel"
