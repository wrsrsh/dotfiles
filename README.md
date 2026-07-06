# Dotfiles

Personal macOS workstation config for:

- AeroSpace and Borders
- tmux, Fish, Starship, WezTerm, and Neovim
- Codex, Pi, and Claude Code user config
- Node via `fnm`, plus `pnpm`, `bun`, `fzf`, `eza`, and `zoxide`

Provider endpoints, keys, histories, caches, local databases, telemetry, and session state are intentionally not committed.

## Install

From a local checkout:

```sh
./install.sh
```

Recommended unattended local install:

```sh
./install.sh --yes
```

Curl-piped install after this repo is hosted:

```sh
DOTFILES_REPO_URL=https://github.com/<you>/dotfiles.git bash -c "$(curl -fsSL https://raw.githubusercontent.com/<you>/dotfiles/main/install.sh)"
```

The installer asks whether to install packages, which modules to place, whether to symlink or copy, whether to back up existing files, whether to refresh Fish plugins, and whether Fish should become the login shell.

## Layout

- `config/`: XDG config directories and files installed under `~/.config`
- `home/`: dotfiles installed directly under `~`
- `Brewfile`: Homebrew package set
- `install.sh`: unified interactive installer
- `scripts/check.sh`: syntax and secret-pattern checks

## Checks

```sh
./scripts/check.sh
```
