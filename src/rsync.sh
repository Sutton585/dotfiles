# compare two folders' contents/sizes (rsync dry-run)
.compare() {
  rsync -an -hh --info=stats2 --modify-window=1 "$@"
}

_rsync_log() {
  local log="$HOME/.local/state/rsync.log"
  mkdir -p "${log%/*}"
  if [ -f "$log" ] && [ "$(wc -c < "$log")" -gt 5242880 ]; then
    mv -f "$log" "$log.old"
  fi
  printf '%s\n' "$log"
}

# quickly check recent rsync logs (usage: rsync_log [lines])
rsync_log() {
  tail -n "${1:-20}" "$HOME/.local/state/rsync.log"
}

# copy files with sane defaults and logging
.cp() {
  local log="$(_rsync_log)"
  printf '=== %s [%s] .cp %s ===\n' "$(date '+%F %T')" "$PWD" "$*" >> "$log"
  rsync --archive -hh --partial --info=stats1,progress2 --modify-window=1 \
    --log-file="$log" "$@"
  local rc=$?
  [ $rc -eq 0 ] && echo "[OK] Copy complete" || echo "[ERR $rc] See: tail -n 30 $log" >&2
  return $rc
}

# move files with sane defaults and logging
.mv() {
  local log="$(_rsync_log)"
  printf '=== %s [%s] .mv %s ===\n' "$(date '+%F %T')" "$PWD" "$*" >> "$log"
  rsync --archive -hh --partial --info=stats1,progress2 --modify-window=1 \
    --log-file="$log" --remove-source-files "$@"
  local rc=$?
  [ $rc -eq 0 ] && echo "[OK] Move complete" || echo "[ERR $rc] See: tail -n 30 $log" >&2
  return $rc
}
