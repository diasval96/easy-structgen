#!/usr/bin/env bash

_setup_tree_style() {
  if [[ "${LANG:-}${LC_ALL:-}" == *UTF-8* ]] || [[ "${LANG:-}${LC_ALL:-}" == *utf8* ]]; then
    T_MID="├─"
    T_END="╰─"
    T_VERT="│  "
  else
    T_MID="|-"
    T_END="\`-"
    T_VERT="|  "
  fi

  LS_DIR_COLOR=""
  LS_EXEC_COLOR=""
  LS_RESET=""

  if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
    LS_DIR_COLOR="\033[1;34m"
    LS_EXEC_COLOR="\033[1;32m"
    LS_RESET="\033[0m"

    if [ -n "${LS_COLORS:-}" ]; then
      local di ex
      di="$(echo "$LS_COLORS" | tr ':' '\n' | grep '^di=' | cut -d= -f2)"
      ex="$(echo "$LS_COLORS" | tr ':' '\n' | grep '^ex=' | cut -d= -f2)"
      [ -n "$di" ] && LS_DIR_COLOR="\033[${di}m"
      [ -n "$ex" ] && LS_EXEC_COLOR="\033[${ex}m"
    fi
  fi
}

_fmt_tree_footer() {
  local d_str="$1"
  local f_str="$2"
  local d_cur="$3"
  local f_cur="$4"

  local d_label="dirs"
  local f_label="files"
  [ "$d_cur" -eq 1 ] && [ "$d_str" = "1" ] && d_label="dir"
  [ "$f_cur" -eq 1 ] && [ "$f_str" = "1" ] && f_label="file"

  echo "$d_str $d_label, $f_str $f_label"
}

_draw_branch() {
  local dir="$1"
  local prefix="$2"
  local mode="$3"
  local show_slash="$4"

  local items=()
  while IFS= read -r -d '' entry; do
    local base="$(basename "$entry")"
    [[ "$base" == .structure_* ]] && continue
    [[ "$base" == *.easy-structgen.tar.gz ]] && continue
    if [ "$mode" = "show" ] && [[ "$base" == .* ]]; then
      continue
    fi
    items+=("$base")
  done < <(find "$dir" -mindepth 1 -maxdepth 1 -print0 | LC_ALL=C sort -z)

  local total=${#items[@]}
  local count=0

  for item in "${items[@]}"; do
    count=$((count + 1))
    local full_path="$dir/$item"
    local connector="$T_MID"
    local next_prefix="${prefix}${T_VERT}"

    if [ "$count" -eq "$total" ]; then
      connector="$T_END"
      next_prefix="${prefix}   "
    fi

    if [ -d "$full_path" ]; then
      local slash=""
      [ "$show_slash" = "1" ] && slash="/"
      printf "%s%s %b%s%b%s\n" "$prefix" "$connector" "$LS_DIR_COLOR" "$item" "$LS_RESET" "$slash"
      CUR_DIRS=$((CUR_DIRS + 1))
      _draw_branch "$full_path" "$next_prefix" "$mode" "$show_slash"
    elif [ -x "$full_path" ]; then
      printf "%s%s %b%s%b\n" "$prefix" "$connector" "$LS_EXEC_COLOR" "$item" "$LS_RESET"
      CUR_FILES=$((CUR_FILES + 1))
    else
      printf "%s%s %s\n" "$prefix" "$connector" "$item"
      CUR_FILES=$((CUR_FILES + 1))
    fi
  done
}

# show_slash: 1 = trailing '/' (init/up), 0 = clean tree (show/all)
render_structure() {
  local project_dir="$1"
  local mode="${2:-all}"
  local prev_dirs="${3:-}"
  local prev_files="${4:-}"
  local show_slash="${5:-1}"
  local project_name
  project_name="$(basename "$project_dir" | tr '[:lower:]' '[:upper:]')"

  _setup_tree_style
  CUR_DIRS=0
  CUR_FILES=0

  echo ""
  printf "%b%s%b\n" "$LS_DIR_COLOR" "$project_name" "$LS_RESET"
  _draw_branch "$project_dir" "" "$mode" "$show_slash"
  echo ""

  if [ -n "$prev_dirs" ] && [ -n "$prev_files" ]; then
    local diff_d=$((CUR_DIRS - prev_dirs))
    local diff_f=$((CUR_FILES - prev_files))
    local str_d="$prev_dirs"
    local str_f="$prev_files"

    [ "$diff_d" -gt 0 ] && str_d="${prev_dirs}+${diff_d}"
    [ "$diff_d" -lt 0 ] && str_d="${prev_dirs}${diff_d}"
    [ "$diff_f" -gt 0 ] && str_f="${prev_files}+${diff_f}"
    [ "$diff_f" -lt 0 ] && str_f="${prev_files}${diff_f}"

    _fmt_tree_footer "$str_d" "$str_f" "$CUR_DIRS" "$CUR_FILES"
  else
    _fmt_tree_footer "$CUR_DIRS" "$CUR_FILES" "$CUR_DIRS" "$CUR_FILES"
  fi
}

render_new_audit() {
  local project_dir="$1"
  local state_file="$2"
  local project_name
  project_name="$(basename "$project_dir" | tr '[:lower:]' '[:upper:]')"

  local entries=()
  while IFS= read -r line; do
    [ -n "$line" ] && entries+=("$line")
  done < <(grep -E '^(NEW|MOVED|REMOVED|MANUAL)\|' "$state_file")

  if [ ${#entries[@]} -eq 0 ]; then
    echo "[forge] No recent changes for '$(basename "$project_dir")'."
    return 0
  fi

  _setup_tree_style
  local C_GREEN="\033[1;32m"
  local C_YELLOW="\033[1;33m"
  local C_RED="\033[1;31m"
  local C_RESET="\033[0m"
  if [ ! -t 1 ] || [ -n "${NO_COLOR:-}" ]; then
    C_GREEN=""; C_YELLOW=""; C_RED=""; C_RESET=""
  fi

  echo ""
  printf "%b%s%b\n" "$LS_DIR_COLOR" "$project_name" "$LS_RESET"

  local total=${#entries[@]}
  local idx=0
  for entry in "${entries[@]}"; do
    idx=$((idx + 1))
    local conn="$T_MID"
    [ "$idx" -eq "$total" ] && conn="$T_END"

    IFS='|' read -r status kind p1 p2 <<< "$entry"
    case "$status" in
      NEW)     printf "%s %b+ %s%b\n" "$conn" "$C_GREEN" "$p1" "$C_RESET" ;;
      MOVED)   printf "%s %b= %s -> %s%b\n" "$conn" "$C_YELLOW" "$p1" "$p2" "$C_RESET" ;;
      REMOVED) printf "%s %b- %s%b\n" "$conn" "$C_RED" "$p1" "$C_RESET" ;;
      MANUAL)  printf "%s %bx %s%b\n" "$conn" "$C_RED" "$p1" "$C_RESET" ;;
    esac
  done
  echo ""
}
