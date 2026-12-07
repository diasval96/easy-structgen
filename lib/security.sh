#!/usr/bin/env bash

_check_critical_dir() {
  local raw="$1"
  [ ! -e "$raw" ] && return 0
  local abs
  abs="$(cd "$raw" 2>/dev/null && pwd)" || return 0
  case "$abs" in
    "/"|"$HOME"|"/root"|"/etc"|"/usr"|"/var"|"/bin"|"/sbin"|"/data"|"/data/data/com.termux"|"/data/data/com.termux/files"|"/data/data/com.termux/files/usr"|"/data/data/com.termux/files/home")
      echo "[forge] Security block: refusing to operate on critical directory '$abs'." >&2
      return 1
      ;;
  esac
  return 0
}

_check_redundant_root() {
  local proj_name="$1"
  local txt_name="$2"
  local parsed="$3"
  local force="${4:-}"

  [ "$force" = "--force" ] && return 0

  if echo "$parsed" | grep -Eq "^(DIR|FILE|COPY|MOVE)\|${proj_name}(/|\|)"; then
    echo "[forge] Security block: redundant root directory '${proj_name}/' inside '${txt_name}' (workspace '${proj_name}/' is already the root). Remove the outer wrapper or pass --force." >&2
    return 1
  fi
  return 0
}
