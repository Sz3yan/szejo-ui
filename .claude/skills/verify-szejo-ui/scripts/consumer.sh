#!/usr/bin/env bash
set -uo pipefail
sha=$1
repo=$(cd "$2" && pwd)
ref=$3
out=$(mkdir -p "$4" && cd "$4" && pwd)
ui=$(git rev-parse --show-toplevel)
log="$out/consumer.txt"
: > "$log"
fails=0
row() { echo "$1 $2" | tee -a "$log"; [ "$1" = ok ] || fails=$((fails + 1)); }

[[ $sha =~ ^[0-9a-f]{40}$ ]] || { echo "consumer: give szejo-ui's full SHA" >&2; exit 2; }
git -C "$ui" cat-file -e "$sha^{commit}" || { echo "consumer: $sha is not in $ui" >&2; exit 2; }
if [[ $ref =~ ^[0-9a-f]{40}$ ]]; then at=$ref; else git -C "$repo" fetch -q origin "$ref" && at=$(git -C "$repo" rev-parse FETCH_HEAD); fi
wt="$out/consumer"
git -C "$repo" worktree add -q --detach "$wt" "$at" || exit 2
cd "$wt"
echo "consumer: $(basename "$repo") at $at, szejo-ui $sha" | tee -a "$log"

pin=$(node -p "require('./package.json').dependencies['szejo-ui'] ?? ''")
if [ "${pin##*#}" != "$sha" ]; then
  npm pkg set "dependencies.szejo-ui=github:Sz3yan/szejo-ui#$sha"
  GIT_SSH_COMMAND=false npm install --no-audit --no-fund > "$out/consumer-npm-install.txt" 2>&1
  row "$([ $? = 0 ] && echo ok || echo FAIL)" "re-pin szejo-ui from '$pin' (npm install, SSH disabled)"
fi
rm -rf node_modules
GIT_SSH_COMMAND=false npm ci --no-audit --no-fund > "$out/consumer-npm-ci.txt" 2>&1
row "$([ $? = 0 ] && echo ok || echo FAIL)" "npm ci with SSH disabled"
locked=$(node -p "require('./package-lock.json').packages['node_modules/szejo-ui']?.resolved ?? ''")
row "$([ "${locked##*#}" = "$sha" ] && echo ok || echo FAIL)" "lock pins szejo-ui to $sha (npm fetches the tarball over HTTPS; SSH was off)"

n=0; bad=""
while IFS= read -r f; do
  n=$((n + 1))
  git -C "$ui" show "$sha:$f" 2>/dev/null | cmp -s - "node_modules/szejo-ui/$f" || bad="$bad $f"
done < <(cd node_modules/szejo-ui && find . -type f | sed 's|^\./||' | sort)
row "$([ -z "$bad" ] && echo ok || echo FAIL)" "$n installed files equal git show $sha:<file>${bad:+ (differ:$bad)}"

node --input-type=module -e '
  import { existsSync, readFileSync } from "node:fs";
  import { fileURLToPath } from "node:url";
  const { exports } = JSON.parse(readFileSync("node_modules/szejo-ui/package.json", "utf8"));
  let bad = 0;
  for (const key of Object.keys(exports)) {
    const spec = "szejo-ui" + key.slice(1);
    let ok = false, note = "";
    try {
      const file = fileURLToPath(import.meta.resolve(spec));
      ok = existsSync(file);
      note = file.replace(process.cwd() + "/", "");
      if (ok && /\.m?js$/.test(file)) note += " exports " + Object.keys(await import(spec)).join(",");
    } catch (e) { note = e.code ?? e.message; }
    console.log(`${ok ? "ok  " : "FAIL"} resolve ${spec} -> ${note}`);
    if (!ok) bad++;
  }
  process.exit(bad ? 1 : 0);
' | tee -a "$log"
[ "${PIPESTATUS[0]}" = 0 ] || fails=$((fails + 1))

npm run check > "$out/consumer-check.txt" 2>&1
row "$([ $? = 0 ] && echo ok || echo FAIL)" "npm run check"
npm run build > "$out/consumer-build.txt" 2>&1
row "$([ $? = 0 ] && echo ok || echo FAIL)" "npm run build"
echo "consumer: $fails FAIL" | tee -a "$log"
[ "$fails" = 0 ]
