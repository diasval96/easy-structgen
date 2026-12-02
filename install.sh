#!/usr/bin/env bash
set -e

if [ -n "${PREFIX:-}" ] && [ -d "$PREFIX/bin" ]; then
  BIN_DIR="$PREFIX/bin"
  LIB_DIR="$PREFIX/lib/sforge"
elif [ "$(id -u)" -eq 0 ]; then
  BIN_DIR="/usr/local/bin"
  LIB_DIR="/usr/local/lib/sforge"
else
  BIN_DIR="$HOME/.local/bin"
  LIB_DIR="$HOME/.local/lib/sforge"
fi

mkdir -p "$BIN_DIR" "$LIB_DIR"
cp bin/sforge "$BIN_DIR/sforge"
chmod +x "$BIN_DIR/sforge"
ln -sf "$BIN_DIR/sforge" "$BIN_DIR/git-sforge"
cp lib/*.sh "$LIB_DIR/"

echo "[forge] Installed 'sforge' (and 'git sforge') into $BIN_DIR"
