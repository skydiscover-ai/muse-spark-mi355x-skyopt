#!/usr/bin/env bash
# make_state.sh <out dir> [part] [serve.json]: build the state that run.sh image turns into a serving image.
#   1. copy python/sglang out of the published image (harness/ci_env.sh IMAGE, digest-pinned): the seed
#   2. apply final/parts/*.patch in order through <part> (default: the last part, 104), sglang/ hunks only
#   3. check the rebuilt sglang/ git tree against final/parts/SGLANG_TREES.tsv for that part; abort on mismatch
#   4. copy <serve.json> (default: final/serve.json; to rerun a point, pass results/points/<run>/serve.json) and point its
#      "sglang/..." paths at the image's installed package
# Run from the harness directory (where run.sh and ci_env.sh live).
set -euo pipefail
H=$(pwd); P=$(cd "$(dirname "$0")/.." && pwd)
out=${1:?usage: make_state.sh <out dir> [part] [serve.json]}
part=${2:-104}; serve=${3:-$P/final/serve.json}
. "$H/ci_env.sh"
want=$(awk -F'\t' -v p="$part" '$1 == p {print $2}' "$P/final/parts/SGLANG_TREES.tsv")
[ -n "$want" ] || { echo "unknown part $part (see final/parts/SGLANG_TREES.tsv)"; exit 2; }
site=$(docker run --rm --workdir /tmp --entrypoint python3 "$IMAGE" -c 'import os, sglang; print(os.path.dirname(os.path.dirname(sglang.__file__)))')
rm -rf "${out:?}" && mkdir -p "$out"
docker run --rm --entrypoint tar "$IMAGE" -C "$site" -cf - sglang | tar -C "$out" -xf -
find "$out/sglang" -name __pycache__ -type d -prune -exec rm -rf {} +
cd "$out"
git init -q . && git add -A sglang
for p in "$P"/final/parts/0*.patch; do
  n=$(sed -n 's/^Subject: .*part \([0-9]*\):.*/\1/p' "$p" | head -1)
  [ "$n" -le "$part" ] || break
  git apply --include='sglang/*' --whitespace=nowarn "$p"
done
git add -A sglang
got=$(git rev-parse "$(git write-tree):sglang")
rm -rf .git
[ "$got" = "$want" ] || { echo "MISMATCH: rebuilt sglang/ tree $got != part $part's $want"; exit 3; }
cp "$serve" serve.json
python3 - serve.json "$site" <<'PY'
import json, sys
path, site = sys.argv[1:]
spec = json.load(open(path))
fix = lambda v: f"{site}/{v}" if isinstance(v, str) and v.startswith("sglang/") else v
for part in spec.values():
    for key in ("args", "env"):
        part[key] = {k: fix(v) for k, v in (part.get(key) or {}).items()}
json.dump(spec, open(path, "w"), indent=1)
PY
echo "OK: $out = part $part (sglang/ tree $got) + $(basename "$(dirname "$serve")")/$(basename "$serve")"
