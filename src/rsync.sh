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

.compare() {
  local grn="" ylw="" rst=""
  if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
    grn=$'\033[32m' ylw=$'\033[33m' rst=$'\033[0m'
  fi

  rsync -an -hh --info=stats2 --modify-window=1 "$@" | awk -v grn="$grn" -v ylw="$ylw" -v rst="$rst" '
    /Number of files:/ {
      if (match($0, /reg: [0-9,]+/)) { reg = substr($0, RSTART+5, RLENGTH-5); sub(/,$/, "", reg); reg_n = reg; gsub(/,/, "", reg_n) }
      if (match($0, /dir: [0-9,]+/)) { dir = substr($0, RSTART+5, RLENGTH-5); sub(/,$/, "", dir) }
    }
    /Number of regular files transferred:/ { xfr = $NF; gsub(/,/, "", xfr) }
    /Total file size:/ { sz = $4 }
    /Total transferred file size:/ { tsz = $5 }
    END {
      if (!sz) exit 1
      pct = (reg_n > 0) ? int(((reg_n - xfr) / reg_n) * 100 + 0.5) : (xfr == 0 ? 100 : 0)
      col = (xfr == 0) ? grn : ylw
      printf "Size: %s\nFiles: %s\nDirectories: %s\n%s%d%% Present%s", sz, (reg ? reg : 0), (dir ? dir : 0), col, pct, rst
      if (xfr > 0) printf " (%s missing/changed, %s to copy)", xfr, tsz
      printf "\n"
    }
  '
}
