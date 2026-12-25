#!/usr/bin/env bash
set -euo pipefail

for tool in node npm git make python3; do
  command -v "$tool" >/dev/null || { echo "install: $tool is missing from PATH" >&2; exit 1; }
done

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
consumer="$root/../szejo"

if [ ! -e "$consumer" ] && [ -e "$root/../portfolio" ]; then
  consumer="$root/../portfolio"
fi

if [ ! -e "$consumer" ]; then
  if command -v gh >/dev/null && gh auth status >/dev/null 2>&1; then
    gh repo clone Sz3yan/szejo "$consumer"
  else
    GIT_TERMINAL_PROMPT=0 git clone https://github.com/Sz3yan/szejo.git "$consumer"
  fi
fi

if [ -f "$consumer/scripts/cloud-setup" ]; then
  bash "$consumer/scripts/cloud-setup"
fi
