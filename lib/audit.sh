#!/usr/bin/env bash

_fmt_count() {
  local d="$1"
  local f="$2"
  local d_label="dirs"
  local f_label="files"
  [ "$d" -eq 1 ] && d_label="dir"
  [ "$f" -eq 1 ] && f_label="file"
  echo "$d $d_label / $f $f_label"
}

_extract_structure_list() {
  local target="${1%/}"
  target="${target#--}"

  if [ -d "$target" ]; then
    local abs_dir
    abs_dir="$(cd "$target" && pwd)"
    while IFS= read -r -d '' entry; do
      local rel="${entry#$abs_dir/}"
      if [ -d "$entry" ]; then
        echo "DIR|$rel"
      elif [ -f "$entry" ]; then
        echo "FILE|$rel"
      fi
    done < <(find "$abs_dir" -mindepth 1 -not -path "*/.structure_*" -not -name "*.easy-structgen.tar.gz" -print0) | LC_ALL=C sort -u

  elif [ -f "$target" ]; then
    local base_dir
    base_dir="$(cd "$(dirname "$target")" && pwd)"
    while IFS='|' read -r kind item extra; do
      [ -z "$item" ] && continue
      [ "$kind" = "MOVE" ] && continue
      [ "$kind" = "COPY" ] && kind="FILE"

      local parent="$(dirname "$item")"
      while [ "$parent" != "." ] && [ "$parent" != "/" ]; do
        echo "DIR|$parent"
        parent="$(dirname "$parent")"
      done

      echo "$kind|$item"
    done < <(parse_blueprint "$target" "$base_dir") | LC_ALL=C sort -u
  else
    return 1
  fi
}

cmd_is() {
  local left="$1"
  local right="$2"

  if [ -z "$left" ] || [ -z "$right" ]; then
    echo "[forge] Usage: sforge <target1> is <target2>"
    return 1
  fi

  local list1 list2
  list1="$(_extract_structure_list "$left")" || { echo "[forge] Target not found: '$left'"; return 1; }
  list2="$(_extract_structure_list "$right")" || { echo "[forge] Target not found: '$right'"; return 1; }

  local d1 f1 d2 f2
  d1=$(echo "$list1" | grep -c "^DIR|" || true)
  f1=$(echo "$list1" | grep -c "^FILE|" || true)
  d2=$(echo "$list2" | grep -c "^DIR|" || true)
  f2=$(echo "$list2" | grep -c "^FILE|" || true)

  local name1 name2 summary1 summary2
  name1="$(basename "${left#--}")"
  name2="$(basename "${right#--}")"
  summary1="$(_fmt_count "$d1" "$f1")"
  summary2="$(_fmt_count "$d2" "$f2")"

  if [ "$list1" = "$list2" ]; then
    echo "True: $name1 ($summary1) matches $name2 ($summary2)"
    return 0
  else
    echo "False: $name1 ($summary1) vs $name2 ($summary2)"
    local only_left only_right
    only_left=$(comm -23 <(echo "$list1") <(echo "$list2"))
    only_right=$(comm -13 <(echo "$list1") <(echo "$list2"))

    if [ -n "$only_left" ]; then
      echo "  [Only in $name1]:"
      echo "$only_left" | sed 's/^/    - /'
    fi
    if [ -n "$only_right" ]; then
      echo "  [Only in $name2]:"
      echo "$only_right" | sed 's/^/    + /'
    fi
    return 1
  fi
}
