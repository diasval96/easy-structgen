#!/usr/bin/env bash

cmd_init() {
  _check_critical_dir "${1:-}" || return 1
  local target="${1%/}"
  if [ -z "$target" ]; then
    echo "[forge] Error: provide a .txt blueprint or an existing directory."
    return 1
  fi

  # Mode 1: Adopt existing directory
  if [ -d "$target" ]; then
    local abs_dir base_dir proj_name struct_dir txt_out
    abs_dir="$(cd "$target" && pwd)"
    base_dir="$(dirname "$abs_dir")"
    proj_name="$(basename "$abs_dir")"
    struct_dir="$base_dir/.structure_${proj_name}"
    txt_out="$base_dir/${proj_name}.txt"

    if [ -d "$struct_dir" ]; then
      echo "[forge] Session already active for '$proj_name'. Use 'sforge up ${proj_name}.txt' or 'sforge -h'."
      return 1
    fi

    mkdir -p "$struct_dir"
    : > "$txt_out"
    : > "$struct_dir/state.db"

    local dirs=0 files=0
    while IFS= read -r -d '' entry; do
      local rel="${entry#$abs_dir/}"
      if [ -d "$entry" ]; then
        echo "${rel}/" >> "$txt_out"
        echo "ACTIVE|DIR|$rel" >> "$struct_dir/state.db"
        dirs=$((dirs + 1))
      elif [ -f "$entry" ]; then
        echo "$rel" >> "$txt_out"
        echo "ACTIVE|FILE|$rel" >> "$struct_dir/state.db"
        files=$((files + 1))
      fi
    done < <(find "$abs_dir" -mindepth 1 -not -path "*/.structure_*" -not -name "*.easy-structgen.tar.gz" -print0 | LC_ALL=C sort -z)

    cat << META > "$struct_dir/project.meta"
PROJECT_NAME="$proj_name"
PROJECT_DIR="$abs_dir"
BLUEPRINT_FILE="$txt_out"
LAST_DIRS=$dirs
LAST_FILES=$files
META

    echo "[forge] Adopted existing project '$proj_name'! Generated '${proj_name}.txt' and '.structure_${proj_name}/'."
    render_structure "$abs_dir" "all" "" "" "1"
    return 0
  fi

  # Mode 2: Initialize empty workspace from .txt
  if [ -f "$target" ] && [[ "$target" == *.txt ]]; then
    local base_dir filename proj_name proj_dir struct_dir
    base_dir="$(cd "$(dirname "$target")" && pwd)"
    filename="$(basename "$target")"
    proj_name="${filename%.txt}"
    proj_dir="$base_dir/$proj_name"
    struct_dir="$base_dir/.structure_${proj_name}"

    if [ -d "$struct_dir" ]; then
      echo "[forge] Session already initialized for '$proj_name'. Use 'sforge up $filename' to sync or 'sforge -h'."
      return 1
    fi

    mkdir -p "$proj_dir" "$struct_dir"
    : > "$struct_dir/state.db"

    cat << META > "$struct_dir/project.meta"
PROJECT_NAME="$proj_name"
PROJECT_DIR="$proj_dir"
BLUEPRINT_FILE="$base_dir/$filename"
LAST_DIRS=0
LAST_FILES=0
META

    echo "[forge] Session initialized for '$proj_name'. Workspace '${proj_name}/' and '.structure_${proj_name}/' ready. Model in '$filename' and run 'sforge up $filename'."
    return 0
  fi

  echo "[forge] Error: '$target' is neither a valid .txt file nor an existing directory."
  return 1
}

_resolve_up_meta() {
  local target="${1%/}"
  if [ -z "$target" ]; then
    local cur_dir parent_dir cur_name
    cur_dir="$(pwd)"
    parent_dir="$(dirname "$cur_dir")"
    cur_name="$(basename "$cur_dir")"
    [ -f "$parent_dir/.structure_${cur_name}/project.meta" ] && echo "$parent_dir/.structure_${cur_name}/project.meta" && return 0
    return 1
  fi

  local txt_file="$target"
  [[ "$txt_file" != *.txt ]] && [ -f "${target}.txt" ] && txt_file="${target}.txt"

  if [ -f "$txt_file" ]; then
    local base_dir proj_name
    base_dir="$(cd "$(dirname "$txt_file")" && pwd)"
    proj_name="$(basename "$txt_file" .txt)"
    [ -f "$base_dir/.structure_${proj_name}/project.meta" ] && echo "$base_dir/.structure_${proj_name}/project.meta" && return 0
  fi
  return 1
}

_apply_moves_and_clean_txt() {
  local txt_file="$1"
  local proj_dir="$2"
  local state_file="$3"
  local parsed="$4"
  local moved=1

  while IFS='|' read -r kind old_p new_p; do
    [ "$kind" != "MOVE" ] && continue
    [ -z "$old_p" ] || [ -z "$new_p" ] && continue

    if [ -e "$proj_dir/$old_p" ]; then
      local item_kind="FILE"
      [ -d "$proj_dir/$old_p" ] && item_kind="DIR"

      mkdir -p "$(dirname "$proj_dir/$new_p")"
      mv "$proj_dir/$old_p" "$proj_dir/$new_p"

      sed -i "s#|$old_p\$#|$new_p#g" "$state_file"
      sed -i "s#|$old_p/#|$new_p/#g" "$state_file"
      echo "CUR_MOVED|$item_kind|$old_p|$new_p" >> "$state_file"

      echo "[forge] Renamed: '$old_p' == '$new_p'"
      moved=0
    else
      echo "[forge] Warning: '$old_p' not found to rename."
    fi

    local temp_txt="${txt_file}.tmp"
    : > "$temp_txt"
    local old_base="$(basename "$old_p")"

    while IFS= read -r raw_line || [ -n "$raw_line" ]; do
      local line="${raw_line%$'\r'}"
      local comment=""
      [[ "$line" == *">"* ]] && comment=" >${line#*>}"
      local code="${line%%>*}"

      if [[ "$code" == *"=="* ]]; then
        code="$(echo "$code" | sed -E "s#[^[:space:],{}]*${old_base}[/]?[[:space:]]*==[[:space:]]*([^[:space:],{}]+)#\1#g")"
        echo "${code}${comment}" >> "$temp_txt"
        continue
      fi

      local trimmed="$(clean_str "$code")"
      trimmed="${trimmed%/}"
      if [ "$trimmed" = "$old_p" ] || [ "$trimmed" = "$old_base" ]; then
        continue
      fi

      if [[ "$code" == *","* ]] && [[ "$code" == *"$old_base"* ]]; then
        code="$(echo "$code" | sed -E "s/(^|[[:space:],])${old_base}[/]?[[:space:]]*,/\1/g; s/,[[:space:]]*${old_base}[/]?([[:space:]]*($|\}))/\1/g")"
      fi

      echo "${code}${comment}" >> "$temp_txt"
    done < "$txt_file"

    mv "$temp_txt" "$txt_file"
  done <<< "$parsed"

  return $moved
}

cmd_up() {
  local force_flag="${2:-}"
  local meta_file
  meta_file="$(_resolve_up_meta "${1:-}")"
  if [ -z "$meta_file" ] || [ ! -f "$meta_file" ]; then
    echo "[forge] No active session found. Run 'sforge init <project.txt>' first."
    return 1
  fi

  source "$meta_file"
  local struct_dir state_file base_dir
  struct_dir="$(dirname "$meta_file")"
  state_file="$struct_dir/state.db"
  base_dir="$(dirname "$BLUEPRINT_FILE")"

  local parsed
  parsed="$(parse_blueprint "$BLUEPRINT_FILE" "$base_dir")" || return 1

  if [ -z "$parsed" ]; then
    echo "[forge] Blueprint '$(basename "$BLUEPRINT_FILE")' has nothing to forge yet."
    return 0
  fi

  _check_redundant_root "$PROJECT_NAME" "$(basename "$BLUEPRINT_FILE")" "$parsed" "$force_flag" || return 1
  if [ "$force_flag" = "--dry-run" ]; then run_dry_preview "$PROJECT_NAME" "$state_file" "$parsed"; return 0; fi
  local changed=0
  if _apply_moves_and_clean_txt "$BLUEPRINT_FILE" "$PROJECT_DIR" "$state_file" "$parsed"; then
    changed=1
    parsed="$(parse_blueprint "$BLUEPRINT_FILE" "$base_dir")" || return 1
  fi

  local temp_state="${state_file}.tmp"
  : > "$temp_state"

  while IFS='|' read -r status kind rel_path extra; do
    [ -z "$rel_path" ] && continue

    if [ "$status" = "MOVED" ]; then
      continue
    elif [ "$status" = "CUR_MOVED" ]; then
      echo "MOVED|$kind|$rel_path|$extra" >> "$temp_state"
      continue
    fi

    [ "$status" = "NEW" ] || [ "$status" = "MODIFIED" ] && status="ACTIVE"

    if [ "$status" = "ACTIVE" ]; then
      if echo "$parsed" | grep -Eq "^(DIR|FILE|COPY)\|$rel_path\|"; then
        echo "ACTIVE|$kind|$rel_path" >> "$temp_state"
      elif [ "$kind" = "DIR" ] && echo "$parsed" | grep -q "|${rel_path}/"; then
        echo "ACTIVE|$kind|$rel_path" >> "$temp_state"
      else
        fs_remove_item "$PROJECT_DIR" "$kind" "$rel_path" "$struct_dir"
        echo "REMOVED|$kind|$rel_path" >> "$temp_state"
        changed=1
      fi
    else
      if ! echo "$parsed" | grep -Eq "^(DIR|FILE|COPY)\|$rel_path\|"; then
        [ "$status" = "REMOVED" ] && status="OLD_REMOVED"
        echo "$status|$kind|$rel_path" >> "$temp_state"
      fi
    fi
  done < "$state_file"

  while IFS='|' read -r kind rel_path copy_src; do
    [ -z "$rel_path" ] && continue
    [ "$kind" = "MOVE" ] && continue

    local parent="$(dirname "$rel_path")"
    while [ "$parent" != "." ] && [ "$parent" != "/" ]; do
      if ! grep -Eq "^(ACTIVE|NEW)\|DIR\|$parent$" "$temp_state"; then
        echo "NEW|DIR|$parent" >> "$temp_state"
        changed=1
      fi
      parent="$(dirname "$parent")"
    done

    local real_kind="$kind"
    [ "$kind" = "COPY" ] && real_kind="FILE"

    if ! grep -Eq "^(ACTIVE|NEW)\|$real_kind\|$rel_path$" "$temp_state"; then
      fs_create_item "$PROJECT_DIR" "$kind" "$rel_path" "$copy_src"
      echo "NEW|$real_kind|$rel_path" >> "$temp_state"
      changed=1
    fi
  done <<< "$parsed"

  mv "$temp_state" "$state_file"

  if [ "$changed" -eq 0 ]; then
    local d_lbl="dirs"; [ "$LAST_DIRS" -eq 1 ] && d_lbl="dir"
    local f_lbl="files"; [ "$LAST_FILES" -eq 1 ] && f_lbl="file"
    echo "[forge] '$PROJECT_NAME' is up to date ($LAST_DIRS $d_lbl, $LAST_FILES $f_lbl)."
    return 0
  fi

  if [ "$LAST_DIRS" -eq 0 ] && [ "$LAST_FILES" -eq 0 ]; then
    render_structure "$PROJECT_DIR" "all" "" "" "1"
  else
    render_structure "$PROJECT_DIR" "all" "$LAST_DIRS" "$LAST_FILES" "1"
  fi

  cat << META > "$meta_file"
PROJECT_NAME="$PROJECT_NAME"
PROJECT_DIR="$PROJECT_DIR"
BLUEPRINT_FILE="$BLUEPRINT_FILE"
LAST_DIRS=$CUR_DIRS
LAST_FILES=$CUR_FILES
META
}

_resolve_struct_meta() {
  local target="${1%/}"
  target="${target%.txt}"

  if [ -z "$target" ]; then
    local cur_dir parent_dir cur_name
    cur_dir="$(pwd)"
    parent_dir="$(dirname "$cur_dir")"
    cur_name="$(basename "$cur_dir")"
    [ -f "$parent_dir/.structure_${cur_name}/project.meta" ] && echo "$parent_dir/.structure_${cur_name}/project.meta" && return 0
    return 1
  fi

  local base_dir proj_name
  base_dir="$(cd "$(dirname "$target")" 2>/dev/null && pwd)" || return 1
  proj_name="$(basename "$target")"
  [ -f "$base_dir/.structure_${proj_name}/project.meta" ] && echo "$base_dir/.structure_${proj_name}/project.meta" && return 0
  return 1
}

cmd_show() {
  local meta_file
  meta_file="$(_resolve_struct_meta "${1:-}")"
  [ -z "$meta_file" ] || [ ! -f "$meta_file" ] && echo "[forge] Structure not found." && return 1
  source "$meta_file"
  render_structure "$PROJECT_DIR" "show" "" "" "0"
}

cmd_all() {
  local meta_file
  meta_file="$(_resolve_struct_meta "${1:-}")"
  [ -z "$meta_file" ] || [ ! -f "$meta_file" ] && echo "[forge] Structure not found." && return 1
  source "$meta_file"
  render_structure "$PROJECT_DIR" "all" "" "" "0"
}

cmd_new() {
  local meta_file
  meta_file="$(_resolve_struct_meta "${1:-}")"
  [ -z "$meta_file" ] || [ ! -f "$meta_file" ] && echo "[forge] Structure not found." && return 1
  source "$meta_file"
  render_new_audit "$PROJECT_DIR" "$(dirname "$meta_file")/state.db"
}

cmd_status() {
  local meta_file
  meta_file="$(_resolve_struct_meta "${1:-}")"
  [ -z "$meta_file" ] || [ ! -f "$meta_file" ] && echo "[forge] Structure not found." && return 1

  source "$meta_file"
  local struct_dir state_file
  struct_dir="$(dirname "$meta_file")"
  state_file="$struct_dir/state.db"
  local manual_items=()

  while IFS='|' read -r status kind rel_path extra; do
    [ -z "$rel_path" ] && continue
    if [ "$status" = "ACTIVE" ] || [ "$status" = "NEW" ]; then
      [ ! -e "$PROJECT_DIR/$rel_path" ] && manual_items+=("MANUAL|$kind|$rel_path (deleted)")
    fi
  done < "$state_file"

  while IFS= read -r -d '' entry; do
    local rel="${entry#$PROJECT_DIR/}"
    if ! grep -Eq "^(ACTIVE|NEW)\|(DIR|FILE)\|$rel$" "$state_file"; then
      manual_items+=("MANUAL|DISK|$rel (untracked)")
    fi
  done < <(find "$PROJECT_DIR" -mindepth 1 -not -path "*/.structure_*" -not -name "*.easy-structgen.tar.gz" -print0 | LC_ALL=C sort -z)

  if [ ${#manual_items[@]} -eq 0 ]; then
    local d_lbl="dirs"; [ "$LAST_DIRS" -eq 1 ] && d_lbl="dir"
    local f_lbl="files"; [ "$LAST_FILES" -eq 1 ] && f_lbl="file"
    echo "[forge] '$PROJECT_NAME' is healthy and in sync ($LAST_DIRS $d_lbl, $LAST_FILES $f_lbl)."
    return 0
  fi

  local tmp_audit="$struct_dir/manual.tmp"
  printf "%s\n" "${manual_items[@]}" > "$tmp_audit"
  render_new_audit "$PROJECT_DIR" "$tmp_audit"
  rm -f "$tmp_audit"
  echo "[forge] Manual changes detected! Update '$(basename "$BLUEPRINT_FILE")' or run 'sforge up' to sync."
  return 1
}

cmd_undo() {
  local meta_file
  meta_file="$(_resolve_struct_meta "${1:-}")"
  [ -z "$meta_file" ] || [ ! -f "$meta_file" ] && echo "[forge] Structure not found." && return 1

  source "$meta_file"
  local struct_dir state_file undone=0
  struct_dir="$(dirname "$meta_file")"
  state_file="$struct_dir/state.db"

  local temp_state="${state_file}.tmp"
  : > "$temp_state"

  while IFS='|' read -r status kind p1 p2; do
    [ -z "$p1" ] && continue

    if [ "$status" = "REMOVED" ] || [ "$status" = "OLD_REMOVED" ]; then
      if [ -e "$struct_dir/trash/$p1" ]; then
        mkdir -p "$(dirname "$PROJECT_DIR/$p1")"
        mv "$struct_dir/trash/$p1" "$PROJECT_DIR/$p1"
      else
        fs_create_item "$PROJECT_DIR" "$kind" "$p1"
      fi
      local suffix=""; [ "$kind" = "DIR" ] && suffix="/"
      grep -qxF "${p1}${suffix}" "$BLUEPRINT_FILE" || echo "${p1}${suffix}" >> "$BLUEPRINT_FILE"
      echo "ACTIVE|$kind|$p1" >> "$temp_state"
      echo "[forge] Restored: '$p1'"
      undone=1
    elif [ "$status" = "MOVED" ]; then
      if [ -e "$PROJECT_DIR/$p2" ]; then
        mkdir -p "$(dirname "$PROJECT_DIR/$p1")"
        mv "$PROJECT_DIR/$p2" "$PROJECT_DIR/$p1"
        sed -i "s|$p2|$p1|g" "$BLUEPRINT_FILE"
        sed -i "s#|$p2\$#|$p1#g" "$temp_state"
        echo "[forge] Reverted rename: '$p2' -> '$p1'"
        undone=1
      fi
    else
      echo "$status|$kind|$p1${p2:+|$p2}" >> "$temp_state"
    fi
  done < "$state_file"

  mv "$temp_state" "$state_file"

  if [ "$undone" -eq 0 ]; then
    echo "[forge] Nothing to undo for '$PROJECT_NAME'."
    return 0
  fi

  render_structure "$PROJECT_DIR" "all" "" "" "1"
  cat << META > "$meta_file"
PROJECT_NAME="$PROJECT_NAME"
PROJECT_DIR="$PROJECT_DIR"
BLUEPRINT_FILE="$BLUEPRINT_FILE"
LAST_DIRS=$CUR_DIRS
LAST_FILES=$CUR_FILES
META
}

cmd_mv() {
  local src="${1%/}"
  local dst="${2%/}"
  [ -z "$src" ] || [ -z "$dst" ] && echo "[forge] Usage: sforge mv <current_project> <new_name>" && return 1

  local meta_file
  meta_file="$(_resolve_struct_meta "$src")"
  [ -z "$meta_file" ] || [ ! -f "$meta_file" ] && echo "[forge] Project '$src' not found." && return 1

  source "$meta_file"
  local parent_dir new_name new_dir new_struct new_txt
  parent_dir="$(dirname "$PROJECT_DIR")"
  new_name="$(basename "${dst%.txt}")"
  new_dir="$parent_dir/$new_name"
  new_struct="$parent_dir/.structure_${new_name}"
  new_txt="$parent_dir/${new_name}.txt"

  if [ -e "$new_dir" ] || [ -e "$new_struct" ]; then
    echo "[forge] Target '$new_name' already exists."
    return 1
  fi

  [ -d "$PROJECT_DIR" ] && mv "$PROJECT_DIR" "$new_dir"
  [ -f "$BLUEPRINT_FILE" ] && mv "$BLUEPRINT_FILE" "$new_txt"
  mv "$(dirname "$meta_file")" "$new_struct"

  cat << META > "$new_struct/project.meta"
PROJECT_NAME="$new_name"
PROJECT_DIR="$new_dir"
BLUEPRINT_FILE="$new_txt"
LAST_DIRS=$LAST_DIRS
LAST_FILES=$LAST_FILES
META

  echo "[forge] Project renamed: '$PROJECT_NAME' -> '$new_name'"
}

cmd_done() {
  local meta_file
  meta_file="$(_resolve_struct_meta "${1:-}")"
  [ -z "$meta_file" ] || [ ! -f "$meta_file" ] && echo "[forge] Structure not found." && return 1

  source "$meta_file"
  local struct_dir base_dir pkg_out
  struct_dir="$(dirname "$meta_file")"
  base_dir="$(dirname "$struct_dir")"
  pkg_out="$PROJECT_DIR/${PROJECT_NAME}.easy-structgen.tar.gz"

  rm -f "$PROJECT_DIR"/*.easy-structgen.tar.gz
  tar -czf "$pkg_out" -C "$base_dir" "$(basename "$BLUEPRINT_FILE")" "$(basename "$struct_dir")" || return 1
  rm -rf "$struct_dir" "$BLUEPRINT_FILE"

  echo "[forge] Workspace sealed into '$pkg_out' and local session closed. Ready to commit or share!"
}

cmd_open() {
  local target="${1%/}"
  [ -z "$target" ] && echo "[forge] Usage: sforge open <project.easy-structgen.tar.gz | cloned_dir>" && return 1

  local pkg_file="" dest_base=""
  if [ -f "$target" ] && [[ "$target" == *.easy-structgen.tar.gz ]]; then
    pkg_file="$(cd "$(dirname "$target")" && pwd)/$(basename "$target")"
    dest_base="$(dirname "$(dirname "$pkg_file")")"
  elif [ -d "$target" ]; then
    local abs_dir
    abs_dir="$(cd "$target" && pwd)"
    pkg_file="$(find "$abs_dir" -maxdepth 1 -name "*.easy-structgen.tar.gz" | head -n 1)"
    dest_base="$(dirname "$abs_dir")"
  fi

  if [ -z "$pkg_file" ] || [ ! -f "$pkg_file" ]; then
    echo "[forge] No '.easy-structgen.tar.gz' package found in '$target'."
    return 1
  fi

  local proj_name
  proj_name="$(basename "$pkg_file" .easy-structgen.tar.gz)"
  if [ -d "$dest_base/.structure_${proj_name}" ]; then
    echo "[forge] Session '.structure_${proj_name}/' is already active."
    return 1
  fi

  tar -xzf "$pkg_file" -C "$dest_base" && rm -f "$pkg_file" || return 1
  local new_meta="$dest_base/.structure_${proj_name}/project.meta"
  if [ -f "$new_meta" ]; then
    source "$new_meta"
    cat << META > "$new_meta"
PROJECT_NAME="$proj_name"
PROJECT_DIR="$dest_base/$proj_name"
BLUEPRINT_FILE="$dest_base/${proj_name}.txt"
LAST_DIRS=$LAST_DIRS
LAST_FILES=$LAST_FILES
META
  fi

  echo "[forge] Workspace '$proj_name' restored! Blueprint '${proj_name}.txt' and '.structure_${proj_name}/' active."
}

cmd_destroy() {
  local meta_file
  meta_file="$(_resolve_struct_meta "${1:-}")"
  [ -z "$meta_file" ] || [ ! -f "$meta_file" ] && echo "[forge] Structure not found." && return 1

  source "$meta_file"
  rm -rf "$(dirname "$meta_file")"
  echo "[forge] Control structure '.structure_${PROJECT_NAME}/' destroyed. Project files and blueprint kept."
}

cmd_dead() {
  _check_critical_dir "${1:-}" || return 1
  local meta_file
  meta_file="$(_resolve_struct_meta "${1:-}")"
  [ -z "$meta_file" ] || [ ! -f "$meta_file" ] && echo "[forge] Structure not found." && return 1

  source "$meta_file"
  printf "[forge] Delete workspace '%s/' and '.structure_%s/' permanently? [y/N]: " "$PROJECT_NAME" "$PROJECT_NAME"
  read -r ans
  if [[ "$ans" =~ ^[Yy]$ ]]; then
    rm -rf "$PROJECT_DIR" "$(dirname "$meta_file")"
    echo "[forge] Workspace '$PROJECT_NAME' removed. Blueprint '$(basename "$BLUEPRINT_FILE")' preserved."
  else
    echo "[forge] Aborted."
  fi
}

cmd_watch() {
  local meta_file
  meta_file="$(_resolve_up_meta "${1:-}")"
  if [ -z "$meta_file" ] || [ ! -f "$meta_file" ]; then
    echo "[forge] No active session found. Run 'sforge init <project.txt>' first."
    return 1
  fi

  source "$meta_file"
  local struct_dir state_file base_dir
  struct_dir="$(dirname "$meta_file")"
  state_file="$struct_dir/state.db"
  base_dir="$(dirname "$BLUEPRINT_FILE")"
  mkdir -p "$struct_dir/autosave"

  echo "[watch] Watching '$(basename "$BLUEPRINT_FILE")' (auto-save safe mode). Press Ctrl+C to stop."
  local last_sum
  last_sum="$(cksum "$BLUEPRINT_FILE" 2>/dev/null | awk '{print $1":"$2}')"
  local last_msg=""

  while true; do
    sleep 1
    [ ! -f "$BLUEPRINT_FILE" ] && continue

    local cur_sum
    cur_sum="$(cksum "$BLUEPRINT_FILE" 2>/dev/null | awk '{print $1":"$2}')"
    [ "$cur_sum" = "$last_sum" ] && continue

    # Debounce: wait 2s to ensure editor finished writing
    sleep 2
    local stable_sum
    stable_sum="$(cksum "$BLUEPRINT_FILE" 2>/dev/null | awk '{print $1":"$2}')"
    [ "$stable_sum" != "$cur_sum" ] && continue

    # 1. Silent syntax check (blocks half-typed { or # during auto-save)
    local parsed
    if ! parsed="$(parse_blueprint "$BLUEPRINT_FILE" "$base_dir" 2>/dev/null)"; then
      if [ "$last_msg" != "syntax" ]; then
        echo "[watch] Draft in progress (waiting for valid syntax)..."
        last_msg="syntax"
      fi
      last_sum="$stable_sum"
      continue
    fi

    [ -z "$parsed" ] && last_sum="$stable_sum" && continue

    # 2. Security check (redundant root / path traversal)
    if ! _check_redundant_root "$PROJECT_NAME" "$(basename "$BLUEPRINT_FILE")" "$parsed" "" 2>/dev/null; then
      if [ "$last_msg" != "security" ]; then
        echo "[watch] Paused: security rule triggered (redundant root or invalid path)."
        last_msg="security"
      fi
      last_sum="$stable_sum"
      continue
    fi

    # 3. Anti-accident guard: pause if >1 active items would be deleted at once
    local del_count=0
    while IFS='|' read -r status kind rel_path extra; do
      [ -z "$rel_path" ] && continue
      if [ "$status" = "ACTIVE" ] || [ "$status" = "NEW" ]; then
        if ! echo "$parsed" | grep -Eq "^(DIR|FILE|COPY)\|$rel_path\|" && ! { [ "$kind" = "DIR" ] && echo "$parsed" | grep -q "|${rel_path}/"; }; then
          del_count=$((del_count + 1))
        fi
      fi
    done < "$state_file"

    if [ "$del_count" -gt 1 ]; then
      echo "[watch] Safety pause: $del_count items removed at once. Run 'sforge up' manually to confirm."
      last_sum="$stable_sum"
      last_msg="del"
      continue
    fi

    # 4. Save timestamped blueprint snapshot (keep last 10) & sync
    cp "$BLUEPRINT_FILE" "$struct_dir/autosave/$(date +%Y%m%d_%H%M%S)_$(basename "$BLUEPRINT_FILE")"
    ls -1t "$struct_dir/autosave/" 2>/dev/null | tail -n +11 | xargs -r -I{} rm -f "$struct_dir/autosave/{}"

    last_sum="$stable_sum"
    last_msg=""
    cmd_up "$BLUEPRINT_FILE"
  done
}
