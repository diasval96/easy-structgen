#!/usr/bin/env bash

clean_str() {
  local l="$1"
  l="${l%$'\r'}"
  l="$(echo "$l" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
  l="$(echo "$l" | sed -e 's/[[:space:]]*\/[[:space:]]*/\//g')"
  echo "$l"
}

_expand_blueprint() {
  local file="$1"
  local in_hash=0
  local hash_open_line=0
  local brace_depth=0
  local brace_lines=()
  local prefix_stack=("")
  local line_num=0

  while IFS= read -r raw_line || [ -n "$raw_line" ]; do
    line_num=$((line_num + 1))
    local line="${raw_line%$'\r'}"

    # Strip # ... # block comments
    local clean=""
    local i=0
    local len=${#line}
    while [ "$i" -lt "$len" ]; do
      local ch="${line:$i:1}"
      if [ "$ch" = "#" ]; then
        if [ "$in_hash" -eq 0 ]; then
          in_hash=1
          hash_open_line=$line_num
        else
          in_hash=0
        fi
      elif [ "$in_hash" -eq 0 ]; then
        clean+="$ch"
      fi
      i=$((i + 1))
    done

    # Strip > inline comments
    clean="${clean%%>*}"
    clean="$(clean_str "$clean")"
    [ -z "$clean" ] && continue

    # Handle closing } at end of line
    local close_after=0
    if [[ "$clean" == *"}" ]]; then
      if [ "$brace_depth" -le 0 ]; then
        echo "[forge] Syntax error on line $line_num: unexpected '}' without matching '{'." >&2
        return 1
      fi
      close_after=1
      clean="$(clean_str "${clean%\}}")"
    fi

    local cur_prefix="${prefix_stack[$brace_depth]}"

    # Handle opening { block
    if [[ "$clean" =~ ^([^{}]+)[[:space:]]*\{$ ]]; then
      local dir_part
      dir_part="$(clean_str "${BASH_REMATCH[1]}")"
      [[ "$dir_part" != */ ]] && dir_part="${dir_part}/"

      if [ "$close_after" -eq 1 ]; then
        echo "${line_num}|${cur_prefix}${dir_part}"
      else
        brace_depth=$((brace_depth + 1))
        brace_lines[$brace_depth]=$line_num
        prefix_stack[$brace_depth]="${cur_prefix}${dir_part}"
      fi
      continue
    fi

    # Expand comma-separated inline lists
    if [ -n "$clean" ]; then
      if [[ "$clean" == *","* ]]; then
        local base_dir=""
        local rest="$clean"
        if [[ "$clean" == *"/"* ]] && [[ "${clean%%,*}" != *"=="* ]]; then
          base_dir="${clean%/*}/"
          rest="${clean##*/}"
        fi

        IFS=',' read -ra parts <<< "$rest"
        local active_rename_dir=""
        for p in "${parts[@]}"; do
          p="$(clean_str "$p")"
          [ -z "$p" ] && continue

          if [[ "$p" == *"=="* ]] && [[ "${p#*==}" == */ ]]; then
            active_rename_dir="$(clean_str "${p#*==}")"
            echo "${line_num}|${cur_prefix}${base_dir}${p}"
          else
            echo "${line_num}|${cur_prefix}${base_dir}${active_rename_dir}${p}"
          fi
        done
      else
        echo "${line_num}|${cur_prefix}${clean}"
      fi
    fi

    if [ "$close_after" -eq 1 ]; then
      unset "prefix_stack[$brace_depth]"
      unset "brace_lines[$brace_depth]"
      brace_depth=$((brace_depth - 1))
    fi
  done < "$file"

  if [ "$in_hash" -eq 1 ]; then
    echo "[forge] Syntax error on line $hash_open_line: unclosed '#' comment block." >&2
    return 1
  fi

  if [ "$brace_depth" -gt 0 ]; then
    echo "[forge] Syntax error on line ${brace_lines[$brace_depth]}: unclosed '{' block." >&2
    return 1
  fi
}

parse_blueprint() {
  local file="$1"
  local base_dir="$2"
  local expanded
  expanded="$(_expand_blueprint "$file")" || return 1

  local output=()

  while IFS='|' read -r line_num line; do
    [ -z "$line" ] && continue

    # Inline rename operator (==)
    if [[ "$line" == *"=="* ]]; then
      local left="${line%%==*}"
      local right="${line#*==}"
      local prefix=""
      if [[ "$left" == *"/"* ]] && [[ "$right" != *"/"* ]]; then
        prefix="${left%/*}/"
      fi
      local old_p="$(clean_str "$left")"; old_p="${old_p%/}"
      local new_p="${prefix}$(clean_str "$right")"; new_p="${new_p%/}"
      output+=("MOVE|$old_p|$new_p")
      continue
    fi

    # Real file injection (@)
    local copy_src=""
    local target_path="$line"

    if [[ "$line" == *"@/"* ]]; then
      local dest_dir="${line%%@/*}"
      local full_src="/${line#*@/}"
      local fname="$(basename "$full_src")"
      copy_src="$full_src"
      target_path="${dest_dir}${fname}"
    elif [[ "$line" == *"@"* ]]; then
      local dest_dir="${line%%@*}"
      local fname="${line#*@}"
      fname="${fname%/}"
      copy_src="${base_dir%/}/$fname"
      target_path="${dest_dir}${fname}"
    fi

    if [[ "$target_path" =~ [[:space:]] ]]; then
    if [[ "$target_path" == ".." ]] || [[ "$target_path" == ../* ]] || [[ "$target_path" == */.. ]] || [[ "$target_path" == */../* ]]; then
      return 1
    fi

    if [[ "$target_path" =~ (^|/)..(/|$) ]]; then
      echo "[forge] Security block: path traversal (..) detected in '$target_path'." >&2
      return 1
    fi
      echo "[forge] Syntax error on line $line_num: invalid space inside '$target_path'." >&2
      return 1
    fi

    local kind="DIR"
    local last_name="${target_path##*/}"

    if [ -n "$copy_src" ]; then
      kind="COPY"
    elif [[ "$target_path" == */ ]]; then
      kind="DIR"
      target_path="${target_path%/}"
    elif [[ "$last_name" == .* ]] || [[ "$last_name" == *.* ]] || [[ "$target_path" == bin/* ]] || [[ "$last_name" =~ ^(Makefile|Dockerfile|LICENSE|Procfile|Vagrantfile|Jenkinsfile)$ ]]; then
      kind="FILE"
    fi

    output+=("$kind|$target_path|$copy_src")
  done <<< "$expanded"

  printf "%s\n" "${output[@]}" | awk '!seen[$0]++'
}
