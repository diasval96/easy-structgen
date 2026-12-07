#!/usr/bin/env bash
set -e

SFORGE="$(cd "$(dirname "$0")/.." && pwd)/bin/sforge"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

echo "[test] 1. Syntax check (bash -n)..."
bash -n "$SFORGE" "$(dirname "$SFORGE")/../lib/"*.sh

echo "[test] 2. init + up + nested blocks + comments..."
touch "$TMP_DIR/demo.txt"
"$SFORGE" init "$TMP_DIR/demo.txt" >/dev/null
cat << 'BP' > "$TMP_DIR/demo.txt"
# Multi-line block comment #
src/ {
  index.js, config.js
  api/ {
    auth.js > inline note
  }
}
Dockerfile
.env
BP
"$SFORGE" up "$TMP_DIR/demo.txt" >/dev/null

echo "[test] 3. Parity check (is)..."
"$SFORGE" "$TMP_DIR/demo" is "$TMP_DIR/demo.txt" >/dev/null

echo "[test] 4. Safe rename (==), delete & undo..."
echo "src/index.js == src/main.js" >> "$TMP_DIR/demo.txt"
sed -i '/Dockerfile/d' "$TMP_DIR/demo.txt"
"$SFORGE" up "$TMP_DIR/demo.txt" >/dev/null
[ -f "$TMP_DIR/demo/src/main.js" ]
[ ! -f "$TMP_DIR/demo/Dockerfile" ]
"$SFORGE" undo "$TMP_DIR/demo" >/dev/null
[ -f "$TMP_DIR/demo/src/index.js" ]
[ -f "$TMP_DIR/demo/Dockerfile" ]

echo "[test] 5. Anti-AI security guards & --dry-run..."
printf "demo/ {\n  hack.js\n}\n" > "$TMP_DIR/demo.txt"
if "$SFORGE" up "$TMP_DIR/demo.txt" >/dev/null 2>&1; then
  echo "FAIL: redundant root should be blocked" && exit 1
fi
echo "../escape.txt" > "$TMP_DIR/demo.txt"
if "$SFORGE" up "$TMP_DIR/demo.txt" >/dev/null 2>&1; then
  echo "FAIL: path traversal should be blocked" && exit 1
fi

echo "[test] ALL TESTS PASSED!"
