#   Usage:
#   .ssh <hostname>             -> attaches/creates tmux session "ssh"
#   .ssh <hostname> testing     -> attaches/creates tmux session "testing"
.ssh() {
  if [[ -z "$1" ]]; then
    echo "Usage: .ssh <host> [session_name]"
    return 1
  fi
  local host="$1"
  local session="${2:-ssh}"
  command ssh -t "$host" "command -v tmux >/dev/null 2>&1 && exec tmux new -A -s '$session' || exec \$SHELL -l"
}
