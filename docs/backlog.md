### TODO
- branching kernal-aware install paths
	- homebrew install support
	- pacman install support
- env variables and config files
	- starship.toml: done in dotfiles.sh
	- fzf: created fzf.sh, didn't set in dotfiles.sh
	- zoxide: creating zoxide.sh, didn't set in dotfiles.sh 
- uvx/npx support
- sanitize_md
- compress_md
- some items not working in arch
- vim settings, neovim? syntax highlighting in markdown files and other file types.
- research other plugins
- plugins.zsh assumes homebrew. no good.
	check to see if we use these yet:
	- `zsh-autosuggestions`: gray ghost text from history, `→` accepts.
	- `zsh-syntax-highlighting`: colors the command red or green as you type.
	- `zsh-completions`: extra completion definitions.
	- `fzf-tab`: turns the Tab menu into an fzf picker.

# Details

## Plugins to research:
- atuin
- autojump
- fasd
- z
- z.lua
- neovim

## Branching installs

instead of binaries in .local or .config or whatever, use native instal methods. That is, "is homebrew exists, use that, if pacman exists, use that, etc. fallback is (current flow) using .local"

### zoxide
homebrew: `brew install zoxide`
pacman:

### fzf
homebrew: `brew install zoxide`
pacman:

###  starship

## 
## 2. zsh strengths worth adding

Need to research each before adding to a file like `src/plugins.zsh` or similar.

**Built-in (just `setopt` lines in `.zshrc`):**
- `setopt AUTO_CD` (type a dir name to cd).
- `EXTENDED_GLOB` (richer wildcards).
- `SHARE_HISTORY` (history is shared live across open terminals).
- `HIST_IGNORE_ALL_DUPS` and `HIST_IGNORE_SPACE`.
- `zstyle ':completion:*' menu select` (arrow-key completion menu).
- Glob qualifiers: `*(.)` files only, `*(/)` dirs only, `*(om[1])` newest file.
- `r old=new` re-runs the last command with a substitution.
- `zmv '(*).jpeg' '$1.jpg'` does batch rename.

**Plugins (each is a git repo you source):**
- `zsh-autosuggestions`: gray ghost text from history, `→` accepts.
- `zsh-syntax-highlighting`: colors the command red or green as you type.
- `zsh-completions`: extra completion definitions.
- `fzf-tab`: turns the Tab menu into an fzf picker.

