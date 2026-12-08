alias ..='cd ..'
alias ...='cd ../..'

_rsync_log() {
  local log="$HOME/.local/state/rsync.log"
  mkdir -p "${log%/*}"
  if [ -f "$log" ] && [ "$(wc -c < "$log")" -gt 5242880 ]; then
    mv -f "$log" "$log.old"
  fi
  printf '%s\n' "$log"
}

.cp() {
  rsync --archive -hh --partial --info=stats1,progress2 --modify-window=1 --log-file="$(_rsync_log)" "$@"
}

.mv() {
  rsync --archive -hh --partial --info=stats1,progress2 --modify-window=1 --log-file="$(_rsync_log)" --remove-source-files "$@"
}

if command -v bat >/dev/null 2>&1; then
  alias cat='bat'
elif command -v batcat >/dev/null 2>&1; then
  alias cat='batcat'
fi

f(){
  fzf --preview "bat --color=always --style=numbers --line-range=:500 {}"
}

# Show top 30 largest items, sorted biggest-first.
# Usage:
#   sizes                  -> subdirectories (depth 1) of current dir
#   sizes *                -> all files AND subdirectories in current dir
#   sizes *.mp4            -> sizes of matching files
#   sizes dir1 dir2        -> compare total size of multiple paths
#   sizes /mnt/aang 2      -> subdirectories up to depth 2 in /mnt/aang
sizes() {
  if [ $# -eq 0 ]; then
    du -h -d 1 . 2>/dev/null | sort -rh | head -30
  elif [[ $# -eq 2 && "$2" =~ ^[0-9]+$ ]]; then
    du -h -d "$2" "$1" 2>/dev/null | sort -rh | head -30
  else
    du -sh "$@" 2>/dev/null | sort -rh | head -30
  fi
}
