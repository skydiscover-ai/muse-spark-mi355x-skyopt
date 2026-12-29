#!/usr/bin/env bash
# run_point.sh <run>: rerun one measured point, e.g. run_point.sh v6r3pr79c18m5p128si40iso-7d61ea41.
# Looks the run up in results/points.json, builds its state at the first part it reproduces at with its own serve.json
# (make_state.sh), builds the image (run.sh image), runs the 1-hour InferenceX AgentX point (run.sh point), and scores it
# against B300 (gap_readout.py). Run from the harness directory; needs the 8 GPUs to itself for about 80 minutes.
set -euo pipefail
P=$(cd "$(dirname "$0")/.." && pwd)
run=${1:?usage: run_point.sh <run dir under results/points>}
read -r conc part < <(python3 - "$P/results/points.json" "$run" <<'PY'
import json, re, sys
p = next((x for x in json.load(open(sys.argv[1])) if x['dir'] == sys.argv[2]), None)
if not p: sys.exit(f'unknown run {sys.argv[2]}')
m = re.search(r'(\d+)', p.get('repro') or '')
if not m: sys.exit(f"{sys.argv[2]} has no part to reproduce at ({p.get('repro')})")
print(p['conc'], m.group(1))
PY
)
"$P/repro/make_state.sh" "states/$run" "$part" "$P/results/points/$run/serve.json"
[ ! -e "pushed/$run" ] || { echo "pushed/$run exists: move it aside first (run.sh would reuse its IMAGE)"; exit 4; }
./run.sh image "states/$run" > /dev/null
out=$PWD/pushed/$run
PUSHED=$out ./run.sh point "$conc"
ls "$out"/points/c$conc/musespark_tp8_conc*.json > /dev/null 2>&1 || { echo "FAILED: no result JSON in $out/points/c$conc"; exit 5; }
python3 gap_readout.py "$out"
