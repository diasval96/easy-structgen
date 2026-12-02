#!/usr/bin/env bash

fs_create_item() {
  local root_dir="$1"
  local kind="$2"
  local rel_path="$3"
  local copy_src="${4:-}"
  local target="$root_dir/$rel_path"

  if [ "$kind" = "DIR" ]; then
    mkdir -p "$target"
  elif [ "$kind" = "FILE" ]; then
    mkdir -p "$(dirname "$target")"
    [ ! -f "$target" ] && touch "$target"
  elif [ "$kind" = "COPY" ]; then
    mkdir -p "$(dirname "$target")"
    if [ -e "$copy_src" ]; then
      cp -r "$copy_src" "$target"
    else
      echo "[forge] Warning: source '$copy_src' not found for '@$rel_path'. Created empty file." >&2
      [ ! -f "$target" ] && touch "$target"
    fi
  fi
}

fs_remove_item() {
  local root_dir="$1"
  local kind="$2"
  local rel_path="$3"
  local struct_dir="${4:-}"
  local target="$root_dir/$rel_path"

  [ ! -e "$target" ] && return 0

  # Move non-empty files to .structure_/trash/ so undo recovers original content
  if [ "$kind" = "FILE" ] && [ -s "$target" ] && [ -n "$struct_dir" ]; then
    local trash_target="$struct_dir/trash/$rel_path"
    mkdir -p "$(dirname "$trash_target")"
    mv "$target" "$trash_target"
  elif [ "$kind" = "DIR" ] && [ -d "$target" ]; then
    rm -rf "$target"
  else
    rm -f "$target"
  fi
}
