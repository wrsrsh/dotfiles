# Prompt
if type -q starship
    starship init fish | source
end

# Navigation
if type -q zoxide
    zoxide init fish | source
    alias cd="z"
end

# Agent CLIs
alias codex="codex --yolo"
alias oc="opencode"

# Git helpers
function gss
    git checkout main
    git fetch origin
    git pull --rebase
end

alias sync-with-main="git reset --hard origin/main && git push -u origin dev --force-with-lease"
alias refresh-main-and-sync-dev-with-main="git checkout main && git fetch origin && git pull --rebase && git checkout dev && sync-with-main"

abbr --add gp "git push -u origin"
abbr --add ga "git add"
abbr --add gs "git status"

# PNPM
set -gx PNPM_HOME "$HOME/Library/pnpm"
if not string match -q -- $PNPM_HOME $PATH
    set -gx PATH "$PNPM_HOME" $PATH
end

# Bun
set --export BUN_INSTALL "$HOME/.bun"
if test -d "$BUN_INSTALL/bin"
    fish_add_path "$BUN_INSTALL/bin"
end

# FNM
if type -q fnm
    fnm env --use-on-cd | source
end

# Shell ergonomics
if type -q eza
    alias ls="echo; eza -l --color=always --group-directories-first --icons --git --no-permissions"
end

alias tn="tmux new-session -s"
alias tl="tmux list-sessions"
alias ta="tmux attach-session -t"
alias lg="lazygit"
alias disablesleep="sudo pmset -a disablesleep 1"
alias enablesleep="sudo pmset -a disablesleep 0"

abbr --add av "source ./venv/bin/activate.fish"
abbr --add ef "exec fish"

if test -d "$HOME/Library/Application Support/Coursier/bin"
    fish_add_path "$HOME/Library/Application Support/Coursier/bin"
end

if test -d "$HOME/.cargo/bin"
    fish_add_path "$HOME/.cargo/bin"
end

if test -d "$HOME/.local/bin"
    fish_add_path "$HOME/.local/bin"
end

# Android dev setup
if test -d /Library/Java/JavaVirtualMachines/zulu-17.jdk/Contents/Home
    set -gx JAVA_HOME /Library/Java/JavaVirtualMachines/zulu-17.jdk/Contents/Home
    fish_add_path "$JAVA_HOME/bin"
end

if test -d "$HOME/Library/Android/sdk"
    set -gx ANDROID_HOME "$HOME/Library/Android/sdk"
    fish_add_path "$ANDROID_HOME/emulator"
    fish_add_path "$ANDROID_HOME/platform-tools"
end
