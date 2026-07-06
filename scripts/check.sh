#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

bash -n install.sh

if command -v fish >/dev/null 2>&1; then
  fish -n config/fish/config.fish
fi

if command -v jq >/dev/null 2>&1; then
  find home config -name '*.json' -print0 | xargs -0 -n1 jq empty
elif command -v ruby >/dev/null 2>&1; then
  find home config -name '*.json' -print0 | xargs -0 -n1 ruby -rjson -e 'JSON.parse(File.read(ARGV.fetch(0)))'
elif command -v plutil >/dev/null 2>&1; then
  find home config -name '*.json' -print -exec plutil -lint {} \;
fi

if command -v stylua >/dev/null 2>&1; then
  stylua --check config/nvim
fi

private_pattern='satur''day|azur[e]|api[_-]?key\s*[:=]|secret\s*[:=]|password\s*[:=]|bearer [A-Za-z0-9._-]+|BEGIN [A-Z ]*PRIVATE KEY|sk-[A-Za-z0-9]{20,}|ghp_[A-Za-z0-9_]{20,}|github_pat_[A-Za-z0-9_]{20,}|AKIA[0-9A-Z]{16}'

if rg --hidden --glob '!.git/**' -n -i "$private_pattern" .; then
  printf 'Potential secret or private endpoint found.\n' >&2
  exit 1
fi
