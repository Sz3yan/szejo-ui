#!/usr/bin/env bash
set -euo pipefail

for tool in node npm; do
  command -v "$tool" >/dev/null || { echo "start: $tool is missing from PATH" >&2; exit 1; }
done

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
portfolio="$root/../portfolio"

if [ -d "$portfolio" ] && [ ! -d "$portfolio/node_modules" ] && [ -f "$portfolio/scripts/cloud-setup" ]; then
  bash "$portfolio/scripts/cloud-setup"
fi
