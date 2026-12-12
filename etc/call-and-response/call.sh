#!/usr/bin/env bash
# === CONFIG ===

TARGET_HOST="192.168.0.200"
TARGET_USER="sutton585"

BASE_DIR="$HOME/.dotfiles/etc/call-and-response"
REMOTE_SCRIPT="~/.dotfiles/etc/call-and-response/response.sh"

LOG_DIR="$HOME/logs"   # or "$BASE_DIR" (with .gitignore)
RECENT_LOG="$LOG_DIR/recent.log"
INCIDENT_DIR="$LOG_DIR/incidents"
STATE_FILE="$LOG_DIR/.active-incident"
LAST_REASON_FILE="$LOG_DIR/.last-reason"

MAX_RECENT_LINES=1500   # ~6-7 hours rolling healthy log
GENESIS_LINES=200       # ~1 hour copied into top of new incident log
REQUIRED_MOUNTS=("/mnt/aang" "/mnt/toph")
REQUIRED_CONTAINERS=("traefik")

# =========================================

mkdir -p "$BASE_DIR" "$INCIDENT_DIR"
TS="$(date -Is)"
REASONS=()
OUTPUT=""

if ! ping -c1 -W2 "$TARGET_HOST" >/dev/null 2>&1; then
  REASONS+=("DOWN:ping_failed")
else
  if ! OUTPUT=$(ssh -o BatchMode=yes -o ConnectTimeout=5 "${TARGET_USER}@${TARGET_HOST}" "$REMOTE_SCRIPT" 2>&1); then
    REASONS+=("SSH_FAIL")
  else
    for m in "${REQUIRED_MOUNTS[@]}"; do
      grep -qE -- "->${m}( |$)" <<< "$OUTPUT" || REASONS+=("MISSING_MOUNT:$m")
    done
    for c in "${REQUIRED_CONTAINERS[@]}"; do
      grep -qE "^containers=([^,]+,)*${c}(,|$)" <<< "$OUTPUT" || REASONS+=("CONTAINER_DOWN:$c")
    done
    UP_SECS=$(awk -F'[=s ]' '/^up=/{print $2; exit}' <<< "$OUTPUT")
    if [[ -n "$UP_SECS" && "$UP_SECS" -lt 180 && ! -f "$STATE_FILE" ]]; then
      REASONS+=("REBOOTED:up=${UP_SECS}s")
    fi
  fi
fi

if (( ${#REASONS[@]} > 0 )); then
  REASON_STR=$(IFS=,; echo "${REASONS[*]}")
  if [[ ! -f "$STATE_FILE" ]]; then
    INC_FILE="$INCIDENT_DIR/incident-$(date '+%Y-%m-%d_%H%M%S').log"
    echo "$INC_FILE" > "$STATE_FILE"
    {
      echo "================ INCIDENT STARTED: $TS | $REASON_STR ================"
      echo "--- GENESIS (last $GENESIS_LINES lines of $RECENT_LOG) ---"
      tail -n "$GENESIS_LINES" "$RECENT_LOG" 2>/dev/null
      echo "--- INCIDENT TIMELINE ---"
    } > "$INC_FILE"
  else
    INC_FILE=$(cat "$STATE_FILE")
  fi

  PREV_REASON=$(cat "$LAST_REASON_FILE" 2>/dev/null || echo "")
  # Avoid repeating identical DOWN lines every 2 min; log whenever reason changes or Bully is reachable
  if [[ "$REASON_STR" != "$PREV_REASON" || "$REASON_STR" != "DOWN:ping_failed" ]]; then
    {
      echo "=== $TS | UNHEALTHY ($REASON_STR) ==="
      [[ -n "$OUTPUT" ]] && echo "$OUTPUT"
    } >> "$INC_FILE"
    echo "$REASON_STR" > "$LAST_REASON_FILE"
  fi
else
  if [[ -f "$STATE_FILE" ]]; then
    INC_FILE=$(cat "$STATE_FILE")
    {
      echo "=== $TS | RECOVERED ==="
      echo "$OUTPUT"
      echo "================ INCIDENT CLOSED: $TS ================"
    } >> "$INC_FILE"
    rm -f "$STATE_FILE" "$LAST_REASON_FILE"
  fi
  {
    echo "=== $TS | OK ==="
    echo "$OUTPUT"
  } >> "$RECENT_LOG"
  tail -n "$MAX_RECENT_LINES" "$RECENT_LOG" > "${RECENT_LOG}.tmp" && mv "${RECENT_LOG}.tmp" "$RECENT_LOG"
fi
