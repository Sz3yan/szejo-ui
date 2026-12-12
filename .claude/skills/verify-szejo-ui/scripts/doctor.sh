#!/usr/bin/env bash
# Read-only: is this checkout worth verifying? Usage: doctor.sh   (from the szejo-ui root). Exit 1 on a FAIL.
set -uo pipefail
fails=0
row() {
  echo "$1 $2"
  if [ "$1" = FAIL ]; then fails=$((fails + 1)); fi
}
row info "node $(node -v), npm $(npm -v)"
sha=$(git rev-parse HEAD)
row info "HEAD $sha ($(git log -1 --format=%s))"
if [ -z "$(git status --porcelain)" ]; then row ok "clean tree"; else row FAIL "uncommitted changes: a consumer can only install a pushed commit"; fi
code=$(curl -s -o /dev/null -w '%{http_code}' -I "https://codeload.github.com/Sz3yan/szejo-ui/tar.gz/$sha")
if [ "$code" = 200 ]; then row ok "GitHub serves the tarball of HEAD (codeload $code)"; else row FAIL "codeload answered $code for HEAD: push it first"; fi
exit $((fails > 0))
