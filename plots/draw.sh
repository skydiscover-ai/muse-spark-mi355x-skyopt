#!/usr/bin/env bash
# Redraw both plots and plots/tables.txt from results/points.json. Needs Python 3 with matplotlib.
set -euo pipefail
cd "$(dirname "$0")/.."
mapfile -t args < <(python3 - <<'PY'
import json
p = json.load(open("results/points.json"))
pick = lambda keep: [x["json_rel"] for x in p if keep(x)]
main = lambda x: x["status"] == "counted, on the frontier"
other = ("counted, dominated by another counted point", "measured, not counted")
print("\n".join(pick(lambda x: main(x) and not x["s40"]) + ["--s40"] + pick(lambda x: main(x) and x["s40"])
                + ["--extra"] + pick(lambda x: x["status"] in other)))
PY
)
snap=plots/inferencex_musespark_api_20261106T0436Z.json
label="MI355X + SkyOpt (counted)"
python3 plots/plot_side_by_side.py "$snap" plots/throughput_and_tco.png "$label" "${args[@]}" > /dev/null
python3 plots/plot_side_by_side.py "$snap" plots/all_systems_throughput_and_tco.png "$label" --all-frameworks "${args[@]}" \
  > plots/tables.txt
