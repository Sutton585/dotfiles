# ---- rsync wrappers: .cp .mv .compare, with compacted logging (bash + zsh, Linux + macOS) ----
_rs_dir="$HOME/.local/state/rsync"
_rs_master="$HOME/.local/state/rsync-archive.log"

_rs_now()    { date +%Y-%m-%dT%H:%M:%S%z; }
_rs_raws()   { find "$_rs_dir" -maxdepth 1 -name 'run.*.log' 2>/dev/null | sort; }
_rs_unlock() { rmdir "$_rs_master.lk" 2>/dev/null; }
_rs_lock() {   # mkdir is atomic; locks older than 1 min are stale
  until mkdir "$_rs_master.lk" 2>/dev/null; do
    [ -n "$(find "$_rs_master.lk" -maxdepth 0 -mmin +1 2>/dev/null)" ] && rmdir "$_rs_master.lk" 2>/dev/null
    sleep 0.1
  done
}

# raw log -> compacted into master, raw deleted.
# Only rsync itemized file lines are collapsed (first + last kept per run);
# every other line (START/END, errors, stats, deletions) is kept as-is.
_rs_compact() {
  local f="$1" m="$_rs_master"
  _rs_lock
  if [ -f "$m" ] && [ "$(wc -c < "$m")" -gt 5242880 ]; then
    mv -f "$m" "$m.$(date +%Y%m%dT%H%M%S)"
  fi
  awk '
    function flush() {
      if (n>2) { print first; printf "## ... %d files omitted\n", n-2; print last }
      else if (n==2) { print first; print last }
      else if (n==1) print first
      n=0 }
    /^[0-9]+\/[0-9]+\/[0-9]+ [0-9:]+ \[[0-9]+\] [<>ch.][fdLDS][^ ]+ / {
      n++; if (n==1) first=$0; last=$0; next }
    { flush(); print }
    END { flush() }' "$f" >> "$m" && rm -f "$f"
  _rs_unlock
}

_rs_sweep() {   # compact raw logs whose shell died (power loss, tmux gone)
  local f b pid
  for f in $(_rs_raws); do
    b=${f%.log}; pid=${b##*.}
    kill -0 "$pid" 2>/dev/null && continue
    printf '## INTERRUPTED (no END) %s\n' "$(_rs_now)" >> "$f"
    _rs_compact "$f"
  done
}

# usage: _rs_run <label> [extra rsync args...] <src>... <dest>
_rs_run() {
  local label="$1" raw rc
  shift
  mkdir -p "$_rs_dir"; touch "$_rs_master"
  _rs_sweep
  raw="$_rs_dir/run.$(date +%Y%m%dT%H%M%S).$$.log"
  printf '## START %s [%s] %s %s\n' "$(_rs_now)" "$PWD" "$label" "$*" > "$raw"

  trap ':' INT   # Ctrl-C stops rsync but lets this function finish logging
  command rsync --archive -hh --partial --info=stats1,progress2 --modify-window=1 \
    --log-file="$raw" --log-file-format='%i %n%L' "$@"
  rc=$?
  trap - INT

  printf '## END %s | exit=%s\n' "$(_rs_now)" "$rc" >> "$raw"
  _rs_compact "$raw"
  [ $rc -eq 0 ] && echo "[OK] $label complete" || echo "[ERR $rc] See: rsync_log" >&2
  return $rc
}

.cp() { _rs_run .cp "$@"; }
.mv() { _rs_run .mv --remove-source-files "$@"; }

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

# rsync_log            dashboard: running ops, last 3 START lines, last 24 master lines
# rsync_log -n 50      same, 50 master lines
# rsync_log -f [N]     follow running op N (default 1), else follow master
# rsync_log -a         full master in pager
rsync_log() {
  local n=24 follow=0 full=0 sel="" f b pid i=0 target="" tpid="" live
  live=()
  mkdir -p "$_rs_dir"; touch "$_rs_master"
  _rs_sweep
  while [ $# -gt 0 ]; do
    case $1 in
      -f|--follow) follow=1 ;;
      -n|--lines)  n=$2; shift ;;
      -a|--all)    full=1 ;;
      [0-9]*)      sel=$1 ;;
    esac
    shift
  done

  for f in $(_rs_raws); do
    b=${f%.log}; pid=${b##*.}
    kill -0 "$pid" 2>/dev/null && live+=("$f")
  done

  if [ "$full" = 1 ]; then ${PAGER:-less} "$_rs_master"; return; fi

  if [ "$follow" = 1 ]; then
    for f in "${live[@]}"; do
      i=$((i+1))
      if [ "$i" = "${sel:-1}" ]; then target=$f; b=${f%.log}; tpid=${b##*.}; fi
    done
    if [ -z "$target" ]; then target=$_rs_master; tpid=""; fi
    if [ -n "$tpid" ] && tail --help 2>&1 | grep -q -- --pid; then
      tail -n "$n" -f --pid="$tpid" "$target"
    else
      tail -n "$n" -f "$target"
    fi
    return
  fi

  if [ "${#live[@]}" -gt 0 ]; then
    echo "== RUNNING (rsync_log -f N to follow) =="
    for f in "${live[@]}"; do
      i=$((i+1))
      printf '[%d] %s\n' "$i" "$(head -1 "$f" | cut -c4-)"
      tail -n 3 "$f" | sed 's/^/    /'
    done
  fi
  echo "== RECENT OPS (rsync_log -a for full record) =="
  grep '^## START' "$_rs_master" | tail -n 3
  echo "== LAST $n LINES =="
  tail -n "$n" "$_rs_master"
}