# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# WSL: keep Windows dirs out of PATH. system32 alone has ~5000 entries over 9p,
# so every command-hash rebuild (any PATH change, first prompt, any typo) costs
# ~0.5s. Windows exes still run through the fallback below, just without tab
# completion of their names.
_win_path=(${(M)path:#/mnt/*})
path=(${path:#/mnt/*})
command_not_found_handler() {
  local d
  for d in $_win_path; do
    [[ -x "$d/$1" ]] && { "$d/$1" "${@:2}"; return }
  done
  print -u2 "zsh: command not found: $1"
  return 127
}

ZSHRC_DEBUG=0
PROMPT_EOL_MARK=""

debuglog()
{
    if [[ $ZSHRC_DEBUG -eq 1 ]]; then
        echo $1
    fi
}

export ZSH="$HOME/.oh-my-zsh"

debuglog "Setting up ZSH"

#ZSH_THEME="agnoster"
ZSH_THEME="powerlevel10k/powerlevel10k"

zstyle ':omz:update' mode auto      # update automatically without asking

plugins=(git)

HISTSIZE=100000
SAVEHIST=100000

debuglog "autoload zmv"
autoload zmv

debuglog "source omz"
source $ZSH/oh-my-zsh.sh

# zoxide
if type zoxide >/dev/null 2>&1; then
    eval "$(zoxide init zsh)"
fi

# This is Laravel related stuff
alias artisan="php ./artisan"
alias phpunit="./vendor/bin/phpunit"
alias sail="./vendor/bin/sail"

# Tailing structured logs in style: tail -f log | colorlog
alias colorlog="bat -l json --paging=never"

debuglog "jetbrains on WSL2"
if [ -d ~/.local/goland/ ]; then
    alias goland="~/.local/goland/bin/goland"
fi
if [ -d ~/.local/phpstorm/ ]; then
    alias phpstorm="~/.local/phpstorm/bin/phpstorm"
fi

debuglog "alias batcat/cat"
# cat replacement - bat/batcat (https://github.com/sharkdp/bat)
if type batcat >/dev/null 2>&1
then
    debuglog "    appears to have batcat"
    alias bat="batcat -p"
    alias cat="bat"
elif type bat >/dev/null 2>&1
then
    debuglog "    appears to have bat"
    alias bat="bat -p"
    alias cat="bat"
fi

debuglog "ssh-agent"
# ssh-agent stuff
SSH_AUTH_SOCK_DIR="$HOME/.ssh"
SSH_AUTH_SOCK_FILE="$SSH_AUTH_SOCK_DIR/ssh-agent.sock"
if [ -S "$SSH_AUTH_SOCK_FILE" ]; then
    export SSH_AUTH_SOCK="$SSH_AUTH_SOCK_FILE"
    ssh-add -l &>/dev/null
    if [ $? -eq 2 ]; then
        # Existing socket is invalid, remove it and start new agent
        rm -f "$SSH_AUTH_SOCK_FILE"
        eval $(ssh-agent -s -a "$SSH_AUTH_SOCK_FILE") >/dev/null
        ssh-add ~/.ssh/id_rsa &>/dev/null
    fi
else
    eval $(ssh-agent -s -a "$SSH_AUTH_SOCK_FILE") >/dev/null
    ssh-add ~/.ssh/id_rsa &>/dev/null
fi

debuglog "alias exa"
# ls replacement - exa and aliases (https://github.com/ogham/exa)
if command -v exa >/dev/null 2>&1
then
    alias ls='exa -albF --git'
    alias ll='exa -lbF --git'
    alias l='exa -albF --git'
    alias la='exa -a --git'
fi

if type nvim >/dev/null 2>&1; then
    alias vim='nvim'
fi

# Set EDITOR to the first available editor
for _editor in nvim vim vi nano; do
    if command -v "$_editor" >/dev/null 2>&1; then
        export EDITOR="$_editor"
        export VISUAL="$_editor"
        break
    fi
done
unset _editor

debuglog "prompt and path"
# :)
PROMPT="$PROMPT"

PATH="$PATH:$HOME/.cargo/bin/"
PATH="$PATH:$HOME/.local/bin"
PATH="$PATH:$HOME/.config/composer/vendor/bin"
# osx for some reason has other location
PATH="$PATH:$HOME/.composer/vendor/bin"
PATH="$PATH:/usr/local/go/bin:$HOME/go/bin"
PATH="$PATH:$HOME/.yarn/bin:$HOME/.config/yarn/global/node_modules/.bin"
PATH="$PATH:$HOME/.local/goland/bin/:$HOME/.local/phpstorm/bin/"
PATH="$PATH:$HOME/.zig"
export PATH

debuglog "source p10k"
# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

debuglog "wsl2 vpn issue workaround"
# WSL2 and a specific VPN client issue - set MTU on default route interface
if uname -r | grep -i -q 'microsoft'; then
    _default_iface=$(ip -4 route show default 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="dev") {print $(i+1); exit}}')
    if [[ -n "$_default_iface" ]]; then
        sudo ip link set dev "$_default_iface" mtu 1000
    fi
    unset _default_iface
fi

export HOMEBREW_NO_ANALYTICS=1

# fnm
FNM_PATH="/home/laacz/.local/share/fnm"
if [ -d "$FNM_PATH" ]; then
  export PATH="/home/laacz/.local/share/fnm:$PATH"
  eval "`fnm env`"
fi

if [ "$(uname)" = "Darwin" ]; then
    #alias zed="open -a /Applications/Zed.app -n"
    if [ -d "/opt/homebrew/opt/libpq" ]; then
        PATH="$PATH:/opt/homebrew/opt/libpq/bin"
    fi
else
    alias zed="WAYLAND_DISPLAY='' zed --foreground"
fi

# set up fzf shell integration
if type fzf >/dev/null 2>&1
then
    source <(fzf --zsh)
fi

# fd (fdfind on debian/ubuntu): search hidden and ignored files by default.
# fd has no config file, so the defaults live in the alias.
if type fd >/dev/null 2>&1
then
    alias fd='fd --hidden --no-ignore --exclude .git'
elif type fdfind >/dev/null 2>&1
then
    alias fd='fdfind --hidden --no-ignore --exclude .git'
fi

[[ "$TERM_PROGRAM" == "vscode" ]] && . "$(code --locate-shell-integration-path zsh)"

alias lg=lazygit

[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"
# bun completions
[ -s "/home/laacz/.bun/_bun" ] && source "/home/laacz/.bun/_bun"

# fnm
FNM_PATH="/home/laacz/.local/share/fnm"
if [ -d "$FNM_PATH" ]; then
  export PATH="$FNM_PATH:$PATH"
  eval "`fnm env`"
fi

# opencode
export PATH=/home/laacz/.opencode/bin:$PATH

. "$HOME/.local/bin/env"

# fuck this shit
export T3CODE_TELEMETRY_ENABLED=false
