# Show largest items, sorted biggest-first.
# Usage:
#   sizes                     -> top 25 subdirs (depth 1) in current dir
#   sizes *                   -> top 25 files AND subdirs in current dir
#   sizes dir1 dir2           -> compare total size of multiple paths
#   sizes -d 2 /mnt/aang      -> subdirs up to depth 2
#   sizes -n 50 /mnt/aang     -> show top 50 results
#   sizes -a *                -> show ALL results (no limit)
#   sizes -b dir1 dir2        -> exact apparent bytes (NTFS vs ext4 safe!)
sizes() {
  local depth="" limit=25 exact=0 opt OPTIND=1
  while getopts "d:n:ab" opt; do
    case "$opt" in
      d) depth="$OPTARG" ;;
      n) limit="$OPTARG" ;;
      a) limit=0 ;;
      b) exact=1 ;;
      *) echo "Usage: sizes [-d depth] [-n count | -a] [-b] [path...]" >&2; return 1 ;;
    esac
  done
  shift $((OPTIND - 1))

  local du_flags=() sort_flag="-rh"
  if [ "$exact" -eq 1 ]; then
    if du --apparent-size -d 0 . >/dev/null 2>&1; then
      du_flags=(-b)          # GNU du (Linux / Homebrew coreutils): exact apparant bytes
    else
      du_flags=(-A -k)       # BSD du (macOS): apparent size in KiB (BSD du has no -b)
    fi
    sort_flag="-rn"
  else
    du_flags=(-h)
  fi

  local out
  if [ $# -eq 0 ]; then
    out=$(du "${du_flags[@]}" -d "${depth:-1}" . 2>/dev/null)
  elif [ -n "$depth" ]; then
    out=$(du "${du_flags[@]}" -d "$depth" "$@" 2>/dev/null)
  else
    out=$(du -s "${du_flags[@]}" "$@" 2>/dev/null)
  fi

  if [ "$limit" -gt 0 ]; then
    printf '%s\n' "$out" | sort "$sort_flag" | head -n "$limit"
  else
    printf '%s\n' "$out" | sort "$sort_flag"
  fi
}
