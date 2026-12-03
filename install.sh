#!/usr/bin/env bash
set -euo pipefail

APP_NAME="Waris dotfiles"
INSTALL_ROOT="${DOTFILES_INSTALL_ROOT:-$HOME/.local/share/waris-dotfiles}"
DEFAULT_NODE_VERSION="${DOTFILES_NODE_VERSION:-26}"

if [ -t 1 ]; then
  BOLD="$(printf '\033[1m')"
  DIM="$(printf '\033[2m')"
  GREEN="$(printf '\033[32m')"
  YELLOW="$(printf '\033[33m')"
  RED="$(printf '\033[31m')"
  RESET="$(printf '\033[0m')"
else
  BOLD=""
  DIM=""
  GREEN=""
  YELLOW=""
  RED=""
  RESET=""
fi

YES=0
INSTALL_TOOLS=1
INSTALL_DOTFILES=1
SETUP_NODE=1
SET_FISH_LOGIN=0
REFRESH_FISH_PLUGINS=0
BACKUP_EXISTING=1
LINK_MODE="symlink"
REPO_URL="${DOTFILES_REPO_URL:-}"
SELECTED_MODULES=""

usage() {
  cat <<'EOF'
Usage: ./install.sh [options]

Options:
  --yes                 Use recommended defaults.
  --tools-only          Install packages and Node stack only.
  --dotfiles-only       Install dotfiles only.
  --copy                Copy files instead of symlinking.
  --symlink             Symlink files into place. Default.
  --no-backup           Replace existing targets without backup.
  --repo URL            Repository URL for curl-piped installs.
  --help                Show this help.

Curl-piped installs need repo assets. Pass DOTFILES_REPO_URL or --repo:
  DOTFILES_REPO_URL=https://github.com/<you>/dotfiles.git bash -c "$(curl -fsSL https://raw.githubusercontent.com/<you>/dotfiles/main/install.sh)"
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --yes) YES=1 ;;
    --tools-only) INSTALL_TOOLS=1; INSTALL_DOTFILES=0 ;;
    --dotfiles-only) INSTALL_TOOLS=0; INSTALL_DOTFILES=1; SETUP_NODE=0 ;;
    --copy) LINK_MODE="copy" ;;
    --symlink) LINK_MODE="symlink" ;;
    --no-backup) BACKUP_EXISTING=0 ;;
    --repo)
      shift
      REPO_URL="${1:-}"
      ;;
    --help|-h)
      usage
      exit 0
      ;;
    *)
      printf '%sUnknown option:%s %s\n' "$RED" "$RESET" "$1" >&2
      usage >&2
      exit 1
      ;;
  esac
  shift
done

say() {
  printf '%s\n' "$*"
}

step() {
  printf '\n%s%s%s\n' "$BOLD" "$*" "$RESET"
}

warn() {
  printf '%s%s%s\n' "$YELLOW" "$*" "$RESET" >&2
}

die() {
  printf '%s%s%s\n' "$RED" "$*" "$RESET" >&2
  exit 1
}

read_tty() {
  local prompt="$1"
  local answer=""
  if [ -r /dev/tty ]; then
    printf '%s' "$prompt" > /dev/tty
    IFS= read -r answer < /dev/tty || true
  fi
  printf '%s' "$answer"
}

ask_yes_no() {
  local prompt="$1"
  local default="$2"
  local suffix="[y/N]"
  local answer=""

  [ "$default" = "y" ] && suffix="[Y/n]"
  if [ "$YES" -eq 1 ]; then
    [ "$default" = "y" ]
    return $?
  fi

  answer="$(read_tty "$prompt $suffix ")"
  [ -z "$answer" ] && answer="$default"

  case "$answer" in
    y|Y|yes|YES) return 0 ;;
    *) return 1 ;;
  esac
}

choose_one() {
  local prompt="$1"
  local default="$2"
  shift 2

  if [ "$YES" -eq 1 ]; then
    printf '%s' "$default"
    return 0
  fi

  say "$prompt" > /dev/tty
  local index=1
  for option in "$@"; do
    printf '  %s) %s\n' "$index" "$option" > /dev/tty
    index=$((index + 1))
  done

  local answer
  answer="$(read_tty "Choose [$default]: ")"
  [ -z "$answer" ] && answer="$default"
  printf '%s' "$answer"
}

repo_dir_from_script() {
  local source_path="${BASH_SOURCE[0]:-$0}"
  local dir
  dir="$(cd "$(dirname "$source_path")" 2>/dev/null && pwd -P || pwd -P)"
  if [ -d "$dir/config" ] && [ -d "$dir/home" ]; then
    printf '%s' "$dir"
    return 0
  fi
  return 1
}

bootstrap_repo_if_needed() {
  if REPO_DIR="$(repo_dir_from_script)"; then
    return 0
  fi

  step "$APP_NAME"
  say "This installer was not launched from a checkout, so it needs the repository URL for the dotfile assets."

  if [ -z "$REPO_URL" ]; then
    REPO_URL="$(read_tty "Repository URL: ")"
  fi

  [ -n "$REPO_URL" ] || die "No repository URL supplied."
  command -v git >/dev/null 2>&1 || die "git is required for curl-piped installs."

  mkdir -p "$(dirname "$INSTALL_ROOT")"
  if [ -d "$INSTALL_ROOT/.git" ]; then
    step "Updating $INSTALL_ROOT"
    git -C "$INSTALL_ROOT" pull --ff-only
  else
    step "Cloning $REPO_URL"
    rm -rf "$INSTALL_ROOT"
    git clone --depth 1 "$REPO_URL" "$INSTALL_ROOT"
  fi

  exec bash "$INSTALL_ROOT/install.sh" "$@"
}

backup_root=""
make_backup_root() {
  if [ -z "$backup_root" ]; then
    backup_root="$HOME/.dotfiles-backups/$(date +%Y%m%d-%H%M%S)"
    mkdir -p "$backup_root"
  fi
}

relative_home_path() {
  case "$1" in
    "$HOME") printf '%s' "home" ;;
    "$HOME"/*) printf '%s' "${1#"$HOME"/}" ;;
    *) printf '%s' "${1#/}" ;;
  esac
}

same_symlink() {
  local src="$1"
  local dest="$2"
  [ -L "$dest" ] || return 1
  [ "$(readlink "$dest")" = "$src" ]
}

prepare_target() {
  local src="$1"
  local dest="$2"

  if same_symlink "$src" "$dest"; then
    return 1
  fi

  if [ -e "$dest" ] || [ -L "$dest" ]; then
    if [ "$BACKUP_EXISTING" -eq 1 ]; then
      make_backup_root
      local rel
      rel="$(relative_home_path "$dest")"
      mkdir -p "$backup_root/$(dirname "$rel")"
      mv "$dest" "$backup_root/$rel"
      say "Backed up $dest"
    else
      rm -rf "$dest"
    fi
  fi

  mkdir -p "$(dirname "$dest")"
  return 0
}

place_path() {
  local src="$1"
  local dest="$2"

  [ -e "$src" ] || die "Missing source: $src"

  if ! prepare_target "$src" "$dest"; then
    say "Already linked $dest"
    return 0
  fi

  if [ "$LINK_MODE" = "symlink" ]; then
    ln -s "$src" "$dest"
  else
    if [ -d "$src" ]; then
      cp -R "$src" "$dest"
    else
      cp "$src" "$dest"
    fi
  fi

  say "Installed $dest"
}

install_aerospace() {
  place_path "$REPO_DIR/config/aerospace" "$HOME/.config/aerospace"
}

install_borders() {
  place_path "$REPO_DIR/config/borders" "$HOME/.config/borders"
  chmod +x "$HOME/.config/borders/bordersrc" 2>/dev/null || true
}

install_tmux() {
  place_path "$REPO_DIR/home/.tmux.conf" "$HOME/.tmux.conf"
}

install_fish() {
  place_path "$REPO_DIR/config/fish" "$HOME/.config/fish"
}

install_starship() {
  place_path "$REPO_DIR/config/starship.toml" "$HOME/.config/starship.toml"
}

install_wezterm() {
  place_path "$REPO_DIR/home/.wezterm.lua" "$HOME/.wezterm.lua"
}

install_nvim() {
  place_path "$REPO_DIR/config/nvim" "$HOME/.config/nvim"
}

install_codex() {
  mkdir -p "$HOME/.codex"
  place_path "$REPO_DIR/home/.codex/config.toml" "$HOME/.codex/config.toml"
  place_path "$REPO_DIR/home/.codex/AGENTS.md" "$HOME/.codex/AGENTS.md"
}

install_pi() {
  mkdir -p "$HOME/.pi/agent"
  place_path "$REPO_DIR/home/.pi/agent/settings.json" "$HOME/.pi/agent/settings.json"
  place_path "$REPO_DIR/home/.pi/agent/models.json" "$HOME/.pi/agent/models.json"
}

install_claude() {
  mkdir -p "$HOME/.claude"
  place_path "$REPO_DIR/home/.claude/settings.json" "$HOME/.claude/settings.json"
  place_path "$REPO_DIR/home/.claude/keybindings.json" "$HOME/.claude/keybindings.json"
}

module_selected() {
  local needle="$1"
  case " $SELECTED_MODULES " in
    *" $needle "*) return 0 ;;
    *) return 1 ;;
  esac
}

install_selected_dotfiles() {
  step "Dotfiles"
  module_selected aerospace && install_aerospace
  module_selected borders && install_borders
  module_selected tmux && install_tmux
  module_selected fish && install_fish
  module_selected starship && install_starship
  module_selected wezterm && install_wezterm
  module_selected nvim && install_nvim
  module_selected codex && install_codex
  module_selected pi && install_pi
  module_selected claude && install_claude
}

ensure_homebrew() {
  if command -v brew >/dev/null 2>&1; then
    return 0
  fi

  [ "$(uname -s)" = "Darwin" ] || die "Homebrew is not installed. Install packages manually on non-macOS systems."
  if ask_yes_no "Homebrew is missing. Install it now?" "y"; then
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  else
    die "Homebrew is required for package installation."
  fi
}

load_brew_path() {
  if command -v brew >/dev/null 2>&1; then
    return 0
  fi
  if [ -x /opt/homebrew/bin/brew ]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
  elif [ -x /usr/local/bin/brew ]; then
    eval "$(/usr/local/bin/brew shellenv)"
  fi
}

install_tools() {
  step "Packages"
  ensure_homebrew
  load_brew_path
  brew bundle --file "$REPO_DIR/Brewfile"
}

setup_node_stack() {
  step "Node stack"
  load_brew_path
  command -v fnm >/dev/null 2>&1 || die "fnm is not installed. Run package installation first."

  local node_choice="$DEFAULT_NODE_VERSION"
  if [ "$YES" -ne 1 ]; then
    node_choice="$(read_tty "Node version for fnm [$DEFAULT_NODE_VERSION, or skip]: ")"
    [ -z "$node_choice" ] && node_choice="$DEFAULT_NODE_VERSION"
  fi

  [ "$node_choice" = "skip" ] && return 0

  # Node 25+ no longer bundles corepack, so only use the copy that ships
  # with the selected Node; otherwise install pnpm with that Node's npm.
  fnm install "$node_choice"
  fnm default "$node_choice"
  eval "$(fnm env --shell bash)"
  fnm use "$node_choice"

  local node_bin
  node_bin="$(dirname "$(command -v node)")"
  if [ -x "$node_bin/corepack" ]; then
    "$node_bin/corepack" enable
    "$node_bin/corepack" prepare pnpm@latest --activate
  else
    "$node_bin/npm" install -g pnpm
  fi

  command -v bun >/dev/null 2>&1 || warn "bun was not found after package installation."
  command -v fzf >/dev/null 2>&1 || warn "fzf was not found after package installation."
  command -v eza >/dev/null 2>&1 || warn "eza was not found after package installation."
  command -v zoxide >/dev/null 2>&1 || warn "zoxide was not found after package installation."
}

install_fish_plugins() {
  module_selected fish || return 0
  [ "$REFRESH_FISH_PLUGINS" -eq 1 ] || return 0
  command -v fish >/dev/null 2>&1 || return 0
  [ -f "$HOME/.config/fish/fish_plugins" ] || return 0

  step "Fish plugins"
  fish -lc 'if not functions -q fisher; curl -fsSL https://raw.githubusercontent.com/jorgebucaran/fisher/main/functions/fisher.fish | source; end; fisher update'
}

set_fish_login_shell() {
  [ "$SET_FISH_LOGIN" -eq 1 ] || return 0
  command -v fish >/dev/null 2>&1 || return 0

  step "Login shell"
  local fish_path
  fish_path="$(command -v fish)"

  if ! grep -qx "$fish_path" /etc/shells; then
    say "Adding $fish_path to /etc/shells"
    printf '%s\n' "$fish_path" | sudo tee -a /etc/shells >/dev/null
  fi

  if [ "${SHELL:-}" != "$fish_path" ]; then
    chsh -s "$fish_path"
  fi
}

prompt_plan() {
  step "$APP_NAME"
  say "${DIM}A compact macOS workstation setup for AeroSpace, Borders, tmux, Fish, Starship, WezTerm, Neovim, Codex, Pi, Claude Code, and the JS toolchain.${RESET}"

  if [ "$YES" -eq 1 ]; then
    SELECTED_MODULES="aerospace borders tmux fish starship wezterm nvim codex pi claude"
    return 0
  fi

  local profile
  profile="$(choose_one "What should this run install?" "1" \
    "Full setup: packages, Node stack, and dotfiles" \
    "Dotfiles only" \
    "Tools only" \
    "Custom")"

  case "$profile" in
    1) INSTALL_TOOLS=1; INSTALL_DOTFILES=1; SETUP_NODE=1 ;;
    2) INSTALL_TOOLS=0; INSTALL_DOTFILES=1; SETUP_NODE=0 ;;
    3) INSTALL_TOOLS=1; INSTALL_DOTFILES=0; SETUP_NODE=1 ;;
    4)
      ask_yes_no "Install Homebrew packages?" "y" && INSTALL_TOOLS=1 || INSTALL_TOOLS=0
      ask_yes_no "Install dotfiles?" "y" && INSTALL_DOTFILES=1 || INSTALL_DOTFILES=0
      ask_yes_no "Install Node via fnm and activate pnpm?" "y" && SETUP_NODE=1 || SETUP_NODE=0
      ;;
    *) die "Invalid choice." ;;
  esac

  if [ "$INSTALL_DOTFILES" -eq 1 ]; then
    say "" > /dev/tty
    say "Select dotfile modules. Press Enter for all, or type numbers separated by spaces." > /dev/tty
    say "  1) aerospace" > /dev/tty
    say "  2) borders" > /dev/tty
    say "  3) tmux" > /dev/tty
    say "  4) fish" > /dev/tty
    say "  5) starship" > /dev/tty
    say "  6) wezterm" > /dev/tty
    say "  7) neovim" > /dev/tty
    say "  8) codex" > /dev/tty
    say "  9) pi" > /dev/tty
    say "  10) claude code" > /dev/tty

    local picks
    picks="$(read_tty "Modules [all]: ")"
    [ -z "$picks" ] && picks="1 2 3 4 5 6 7 8 9 10"

    SELECTED_MODULES=""
    for pick in $picks; do
      case "$pick" in
        1|aerospace) SELECTED_MODULES="$SELECTED_MODULES aerospace" ;;
        2|borders) SELECTED_MODULES="$SELECTED_MODULES borders" ;;
        3|tmux) SELECTED_MODULES="$SELECTED_MODULES tmux" ;;
        4|fish) SELECTED_MODULES="$SELECTED_MODULES fish" ;;
        5|starship) SELECTED_MODULES="$SELECTED_MODULES starship" ;;
        6|wezterm) SELECTED_MODULES="$SELECTED_MODULES wezterm" ;;
        7|nvim|neovim) SELECTED_MODULES="$SELECTED_MODULES nvim" ;;
        8|codex) SELECTED_MODULES="$SELECTED_MODULES codex" ;;
        9|pi) SELECTED_MODULES="$SELECTED_MODULES pi" ;;
        10|claude) SELECTED_MODULES="$SELECTED_MODULES claude" ;;
        *) die "Unknown module: $pick" ;;
      esac
    done

    local link_choice
    link_choice="$(choose_one "How should dotfiles be installed?" "1" \
      "Symlink to this repo" \
      "Copy into place")"
    [ "$link_choice" = "2" ] && LINK_MODE="copy" || LINK_MODE="symlink"

    ask_yes_no "Back up existing targets before replacing them?" "y" && BACKUP_EXISTING=1 || BACKUP_EXISTING=0
    ask_yes_no "Refresh Fish plugins from fish_plugins now?" "n" && REFRESH_FISH_PLUGINS=1 || REFRESH_FISH_PLUGINS=0
    ask_yes_no "Make Fish your login shell?" "n" && SET_FISH_LOGIN=1 || SET_FISH_LOGIN=0
  fi
}

main() {
  bootstrap_repo_if_needed "$@"
  prompt_plan

  [ "$INSTALL_TOOLS" -eq 1 ] && install_tools
  [ "$SETUP_NODE" -eq 1 ] && setup_node_stack
  [ "$INSTALL_DOTFILES" -eq 1 ] && install_selected_dotfiles
  install_fish_plugins
  set_fish_login_shell

  step "Done"
  say "${GREEN}Installed selected modules.${RESET}"
  if [ -n "$backup_root" ]; then
    say "Backups: $backup_root"
  fi
}

main "$@"
