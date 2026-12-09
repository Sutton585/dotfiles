alias ..='cd ..'
alias ...='cd ../..'

if command -v bat >/dev/null 2>&1; then
  alias cat='bat'
elif command -v batcat >/dev/null 2>&1; then
  alias cat='batcat'
fi

f(){
  fzf --preview "bat --color=always --style=numbers --line-range=:500 {}"
}

