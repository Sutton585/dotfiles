alias ..='cd ..'
alias ...='cd ../..'
.cp() {
  rsync --archive -hh --partial --info=stats1,progress2 --modify-window=1 "$@"
} 
.mv() {
  rsync --archive -hh --partial --info=stats1,progress2 --modify-window=1 --remove-source-files "$@"
}

if command -v bat >/dev/null 2>&1; then
  alias cat='bat'
elif command -v batcat >/dev/null 2>&1; then
  alias cat='batcat'
fi

f(){
  fzf --preview "bat --color=always --style=numbers --line-range=:500 {}"
}

# Usage: sizes [path] [depth]
# Examples: sizes john   |   sizes /mnt/aang 2
sizes() {
  local target="${1:-.}"
  local depth="${2:-1}"
  sudo du -h -d "$depth" "$target" | sort -rh | head -30
}

