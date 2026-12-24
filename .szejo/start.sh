#!/usr/bin/env bash
set -euo pipefail

for tool in node npm; do
  command -v "$tool" >/dev/null || { echo "start: $tool is missing from PATH" >&2; exit 1; }
done

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
consumer="$root/../szejo"

if [ ! -d "$consumer" ] && [ -d "$root/../portfolio" ]; then
  consumer="$root/../portfolio"
fi

if [ -d "$consumer" ] && [ ! -d "$consumer/node_modules" ] && [ -f "$consumer/scripts/cloud-setup" ]; then
  bash "$consumer/scripts/cloud-setup"
fi
