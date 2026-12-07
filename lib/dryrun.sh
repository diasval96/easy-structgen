#!/usr/bin/env bash

run_dry_preview() {
  local proj_name="$1"
  local state_file="$2"
  local parsed="$3"

  echo "[forge] Dry-run preview for '$proj_name' (no disk changes):"
  local ops=0

  while IFS='|' read -r kind old_p new_p; do
    [ "$kind" = "MOVE" ] && echo "  = $old_p -> $new_p" && ops=$((ops + 1))
  done <<< "$parsed"

  while IFS='|' read -r status kind rel_path extra; do
    [ -z "$rel_path" ] && continue
    if [ "$status" = "ACTIVE" ] || [ "$status" = "NEW" ]; then
      if ! echo "$parsed" | grep -Eq "^(DIR|FILE|COPY)\|$rel_path\|" && ! { [ "$kind" = "DIR" ] && echo "$parsed" | grep -q "|${rel_path}/"; }; then
        echo "  - $rel_path"
        ops=$((ops + 1))
      fi
    fi
  done < "$state_file"

  while IFS='|' read -r kind rel_path copy_src; do
    [ -z "$rel_path" ] || [ "$kind" = "MOVE" ] && continue
    local real_kind="$kind"; [ "$kind" = "COPY" ] && real_kind="FILE"
    if ! grep -Eq "^(ACTIVE|NEW)\|$real_kind\|$rel_path$" "$state_file"; then
      echo "  + $rel_path"
      ops=$((ops + 1))
    fi
  done <<< "$parsed"

  [ "$ops" -eq 0 ] && echo "  (everything already in sync)"
}
