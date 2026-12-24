#!/usr/bin/env bash
set -euo pipefail

for tool in node npm git; do
  command -v "$tool" >/dev/null || { echo "install: $tool is missing from PATH" >&2; exit 1; }
done

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
portfolio="$root/../portfolio"

if [ ! -e "$portfolio" ]; then
  if command -v gh >/dev/null && gh auth status >/dev/null 2>&1; then
    gh repo clone Sz3yan/portfolio "$portfolio"
  else
    GIT_TERMINAL_PROMPT=0 git clone https://github.com/Sz3yan/portfolio.git "$portfolio"
  fi
fi

if [ -f "$portfolio/scripts/cloud-setup" ]; then
  bash "$portfolio/scripts/cloud-setup"
fi
