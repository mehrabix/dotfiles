#!/usr/bin/env zsh
# ~/.zshrc — managed by GNU Stow (.dotfiles/zsh/.zshrc)
# Keep this file minimal. Every line here should do something you actually use.

# ─────────────────────────────────────────────────────────────
# Oh My Zsh
# ─────────────────────────────────────────────────────────────
export ZSH="$HOME/.oh-my-zsh"

# The install is owned by you and only contains harmless repo symlinks,
# so skip the noisy completion security check.
ZSH_DISABLE_COMPFIX="true"

# robbyrussell: the classic Oh My Zsh arrow prompt, matching macOS Terminal
# (➜  dir git:(branch)). Switch back to powerlevel10k/powerlevel10k and
# re-add the ~/.p10k.zsh source line below to restore the old prompt.
ZSH_THEME="robbyrussell"
# git: branch/status in the prompt. z: cd with tab completion.
# history-substring-search: type part of an old command, press Up to find it.
plugins=(git z history-substring-search)

source $ZSH/oh-my-zsh.sh

# ─────────────────────────────────────────────────────────────
# History
# ─────────────────────────────────────────────────────────────
HISTFILE="$HOME/.zsh_history"
HISTSIZE=50000
SAVEHIST=50000
setopt SHARE_HISTORY HIST_IGNORE_ALL_DUPS HIST_IGNORE_SPACE HIST_REDUCE_BLANKS

# ─────────────────────────────────────────────────────────────
# Completion
# ─────────────────────────────────────────────────────────────
# Add zsh-completions to fpath before compinit, then run compinit once.
# -i is required: without it compinit prompts on "insecure directories"
# and blocks the shell.
[[ -r $ZSH/custom/plugins/zsh-completions/zsh-completions.plugin.zsh ]] &&
    source $ZSH/custom/plugins/zsh-completions/zsh-completions.plugin.zsh

# Rebuild the dump automatically if it is missing or older than 24 hours.
# -i is required: without it compinit stops on "insecure directories" and blocks.
autoload -Uz compinit
if [[ -n ${ZDOTDIR:-$HOME}/.zcompdump(#qN.mh+24) ]]; then
    compinit -i -d "$HOME/.zcompdump"
else
    rm -f "$HOME/.zcompdump"
    compinit -i -d "$HOME/.zcompdump"
fi

# Menu selection + case-insensitive completion.
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
setopt AUTO_MENU COMPLETE_IN_WORD ALWAYS_TO_END
unsetopt MENU_COMPLETE NO_ALWAYS_LAST_PROMPT

# ─────────────────────────────────────────────────────────────
# Plugins
# ─────────────────────────────────────────────────────────────
# fzf-tab: nicer completion picker. Needs compinit to have run.
if (($+commands[fzf])); then
    [[ -r $ZSH/custom/plugins/fzf-tab/fzf-tab.plugin.zsh ]] &&
        source $ZSH/custom/plugins/fzf-tab/fzf-tab.plugin.zsh
    zstyle ':fzf-tab:*' switch-group 'ctrl-k' 'ctrl-j'
    zstyle ':fzf-tab:*' fzf-command fzf
else
    # Without fzf, loading fzf-tab makes Tab appear to do nothing.
    disable -r fzf-tab 2>/dev/null
fi

# zsh-autosuggestions: inline grey ghost text from history.
[[ -r $ZSH/custom/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh ]] &&
    source $ZSH/custom/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=8'

# zsh-syntax-highlighting MUST be the last plugin sourced: it hooks into the
# ZLE widgets defined by everything above, and does nothing useful if those
# widgets do not exist yet.
(($+functions[zle - line - pre - redraw])) || {
    [[ -r $ZSH/custom/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] &&
        source $ZSH/custom/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
}
# 'histnumbers' is intentionally left out: zsh-syntax-highlighting 0.8.0
# disables it and prints "warning: disabling the 'histnumbers' highlight"
# on every shell start.
ZSH_HIGHLIGHT_HIGHLIGHTERS=(main brackets pattern)

# ─────────────────────────────────────────────────────────────
# Aliases
# ─────────────────────────────────────────────────────────────
alias ls='ls --color=auto'
alias ll='ls -lah'
alias la='ls -A'
alias ldot='ls -ld .*'
alias rm='rm -i'
alias cp='cp -i'
alias mv='mv -i'
alias ..='cd ..'
alias ...='cd ../..'
alias -- -='cd -'
alias du='du -h'
alias df='df -h'
alias free='free -h'
alias mkdir='mkdir -pv'
alias grep='grep --color=auto'
alias diff='diff --color=auto'
alias ping='ping -c 5'
# Debian/Ubuntu ship fd as `fdfind`; Arch (and Fedora) ship plain `fd`.
(($+commands[fdfind])) && alias fd='fdfind'

# Primeagen-flavoured shortcuts.
alias vim='nvim'
alias v='nvim'
alias gs='git status'
alias gd='git diff'
alias gl='git log --oneline --graph --decorate --all'
alias gp='git push'
alias gco='git checkout'
(($+commands[lazygit])) && alias lg='lazygit'

# ─────────────────────────────────────────────────────────────
# Colors (macOS terminal palette)
# ─────────────────────────────────────────────────────────────
# GNU ls colors, using the same palette as the terminal/prompt.
export LS_COLORS='di=01;34:ln=01;36:mh=00:pi=40;33:so=01;35:do=01;35:bd=40;33;01:cd=40;33;01:or=40;31;01:mi=00:su=37;41:sg=30;43:ca=00:tw=30;42:ow=34;42:st=37;44:ex=01;32:*.tar=01;31:*.tgz=01;31:*.zip=01;31:*.gz=01;31:*.bz2=01;31:*.xz=01;31:*.zst=01;31:*.7z=01;31:*.rar=01;31:*.deb=01;31:*.rpm=01;31:*.png=01;35:*.jpg=01;35:*.jpeg=01;35:*.gif=01;35:*.svg=01;35:*.pdf=01;35:*.mp3=01;35:*.mp4=01;35:*.mkv=01;35:*.yaml=00;33:*.yml=00;33:*.json=00;33:*.toml=00;33:*.tf=00;33:*.tfvars=00;33:*.lua=00;33:*.sh=01;32:*.zsh=01;32'

# grep: match in bold red, filename magenta, line number green, separator cyan.
export GREP_COLORS='ms=01;31:mc=01;31:sl=:cx=:fn=01;35:ln=01;32:bn=01;32:se=01;36'

# fzf (used directly and by fzf-tab).
export FZF_DEFAULT_OPTS="--layout=reverse --border=rounded --info=inline \
--color=fg:#E5E5E5,bg:#222425,hl:#00D900,fg+:#E5E5E5,bg+:#303233,hl+:#00D900,info:#C5C7C9,prompt:#00E5E5,pointer:#E500E5,marker:#E5E500,spinner:#00E5E5,header:#859EB3"

# ─────────────────────────────────────────────────────────────
# Options
# ─────────────────────────────────────────────────────────────
setopt AUTO_CD INTERACTIVE_COMMENTS NO_CASE_GLOB EXTENDED_GLOB
setopt NO_FLOW_CONTROL # so Ctrl+S / Ctrl+Q work in a terminal
setopt NO_BEEP         # no terminal bell
unsetopt BEEP          # same, for zsh's own bell

# ─────────────────────────────────────────────────────────────
# Key bindings
# ─────────────────────────────────────────────────────────────
# emacs-style keys, which is what the history-substring-search plugin and
# fzf-tab expect. Ctrl+Left/Right move by word, Ctrl+Up/Down scroll history.
bindkey -e
bindkey '^[[1;5C' forward-word
bindkey '^[[1;5D' backward-word
bindkey '^[[1;5A' history-substring-search-up
bindkey '^[[1;5B' history-substring-search-down
bindkey '^H' backward-kill-word   # Ctrl+Backspace deletes a word
bindkey '^[[H' backward-kill-word # same, for terminals that send this

# Primeagen's signature: Ctrl+F opens the fuzzy project switcher.
bindkey -s '^f' 'tmux-sessionizer\n'

# ─────────────────────────────────────────────────────────────
# Bracketed paste
# ─────────────────────────────────────────────────────────────
# Ubuntu's zsh build (5.9-8ubuntu3) is compiled WITHOUT ZLE bracketed-paste
# support, so terminals that send \e[200~ / \e[201~ get those markers inserted
# as literal text, which produced errors like:
#   zsh: bad pattern: ^[[200~sudo
# Binding the markers to a no-op widget makes ZLE swallow them. Arch's zsh does
# support bracketed paste natively, so only install the workaround when the
# widget is missing — otherwise it would break real bracketed paste (pasted
# newlines would stop being handled safely).
if ((! $+widgets[bracketed - paste])); then
    _zsh_bp_noop() { :; }
    zle -N _zsh_bp_noop 2>/dev/null
    bindkey $'\e\[200~' _zsh_bp_noop 2>/dev/null
    bindkey $'\e\[201~' _zsh_bp_noop 2>/dev/null
    bindkey $'\e\[?2004h' _zsh_bp_noop 2>/dev/null
    bindkey $'\e\[?2004l' _zsh_bp_noop 2>/dev/null
fi

# ─────────────────────────────────────────────────────────────
# Editor (ThePrimeagen uses nvim for everything)
# ─────────────────────────────────────────────────────────────
export EDITOR=nvim
export VISUAL=nvim
export GIT_EDITOR=nvim

# Do NOT export VIM=nvim. Neovim 0.12 treats an exported $VIM as its runtime
# root and dies with "module 'vim.uri' not found". ThePrimeagen sets it as a
# shell-local variable only. Clearing it also fixes panes started before this
# line existed.
unset VIM

# ─────────────────────────────────────────────────────────────
# Tooling (nvm, PATH)
# ─────────────────────────────────────────────────────────────
export PATH="$HOME/.local/bin:$PATH"

# opencode's installer drops its binary here on Linux.
[[ -d "$HOME/.opencode/bin" ]] && export PATH="$HOME/.opencode/bin:$PATH"

export NVM_DIR="$HOME/.nvm"

# Put the default node toolchain on PATH immediately. This is just one PATH
# entry, so it costs nothing, but it makes node, npm, npx AND global npm
# binaries such as cmdc work in every shell — no lazy aliases to get stuck.
if [[ -d "$NVM_DIR/versions/node" ]]; then
    _node_bin="$NVM_DIR/versions/node/$(command ls -1 "$NVM_DIR/versions/node" | sort -V | tail -n1)/bin"
    [[ -d "$_node_bin" ]] && export PATH="$_node_bin:$PATH"
    unset _node_bin
fi

# nvm itself (sourcing nvm.sh costs ~180ms) is loaded only when you ask for it.
nvm() {
    unfunction nvm
    [[ -s "$NVM_DIR/nvm.sh" ]] && . "$NVM_DIR/nvm.sh"
    [[ -s "$NVM_DIR/bash_completion" ]] && . "$NVM_DIR/bash_completion"
    nvm "$@"
}

# ─────────────────────────────────────────────────────────────
# tmux
# ─────────────────────────────────────────────────────────────
# tmux is started automatically for every interactive shell (see the end of
# this file), so this is only needed if you opted out with NO_TMUX=1.
t() {
    if [[ -z "$TMUX" ]]; then
        tmux attach-session -t main 2>/dev/null || tmux new-session -s main
    else
        echo "Already inside tmux."
    fi
}
# API tokens and other machine-local secrets live outside the repo. Create the
# file with mode 600; it is sourced only if present.
#   ~/.zshrc.local:
#     export LOCALSTACK_AUTH_TOKEN=...
#     export KAVANA_API_KEY=...
[[ -f "$HOME/.zshrc.local" ]] && source "$HOME/.zshrc.local"

export AWS_ACCESS_KEY_ID=test
export AWS_SECRET_ACCESS_KEY=test
export AWS_DEFAULT_REGION=us-east-1
export AWS_ENDPOINT_URL=http://localhost:4566

# ─────────────────────────────────────────────────────────────
# Auto-start tmux (every interactive shell lands inside tmux)
# ─────────────────────────────────────────────────────────────
# `new-session -A -s main` attaches to the "main" session if it exists and
# creates it otherwise, so every terminal shares one session.
#
# Escape hatches:
#   NO_TMUX=1 zsh        start a plain shell (also useful inside nvim :terminal)
#   TMUX_AUTO_START=0    same, without touching other shells
if [[ -o interactive ]] &&
    [[ -z "$TMUX" ]] &&
    [[ -z "$NVIM" ]] &&
    [[ -z "$NO_TMUX" ]] &&
    [[ "$TMUX_AUTO_START" != "0" ]] &&
    [[ "$TERM" != "dumb" ]] &&
    [[ -t 0 && -t 1 ]] &&
    (($+commands[tmux])); then
    exec tmux new-session -A -s main -c "$PWD"
fi

