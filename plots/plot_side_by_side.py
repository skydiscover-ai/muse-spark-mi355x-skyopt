"""Two InferenceX views side by side: throughput per GPU vs median interactivity, and total tokens per $1 TCO vs P90
interactivity, for the record points against every hardware's InferenceX-published Muse Spark AgentX frontier.

Usage: plot_side_by_side.py <api snapshot .json> <out.png> <label> [--all-frameworks] <point json> [...] [--s40 <point json> ...]
                             [--extra <point json> ...]
Counted points are filled stars; the line joins those on their own Pareto frontier in each panel. Points after --extra
are measured but not counted: drawn as hollow markers. Points after --s40 are counted points that use stream-interval 40
(the setting of B300's published c4-c16 recipe): labelled with a dagger and explained in a footnote, because the setting
moves time from per-token latency into TTFT in the client's metrics rather than speeding up decode. Each concurrency is
labelled once, at its best point.

TCO view: tokens per $1 = throughput per GPU x 3600 / (cost per GPU-hour). The cost per GPU-hour is the "costh" value of
each hardware in the InferenceX site configuration (inferencex.semianalysis.com, read 2026-11-01): the number its
"Total Tokens per $1 TCO" chart uses. Our points use the MI355X value.
"""

import json
import sys
from collections import defaultdict

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib import patheffects
from matplotlib.transforms import Bbox

COST_PER_GPU_HOUR = {"B200": 1.73, "B300": 2.26, "GB200": 1.86, "GB300": 2.31, "H200": 1.22, "MI355X": 1.50,
                     "TPUV7": 1.21, "VR200": 3.61}
FRAMEWORK_LABEL = {"sglang": "", "dynamo-sglang": " (Dynamo SGLang)", "trt": " (TRT-LLM)", "dynamo-trt": " (Dynamo TRT-LLM)"}

snapshot, out, label_ours, files = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4:]
extra_files = files[files.index("--extra") + 1:] if "--extra" in files else []
files = files[:files.index("--extra")] if "--extra" in files else files
all_frameworks = "--all-frameworks" in files
files = [f for f in files if f != "--all-frameworks"]
s40_files = files[files.index("--s40") + 1:] if "--s40" in files else []
files = files[:files.index("--s40")] + s40_files if "--s40" in files else files
rows = json.load(open(snapshot))


def frontier(points):
    """Pareto frontier (higher x and higher y are both better), sorted by x."""
    best, keep = -1.0, []
    for x, y, c in sorted(points, key=lambda p: (-p[0], -p[1])):
        if y > best:
            keep.append((x, y, c))
            best = y
    return sorted(keep)


def at(fr, x):
    for (x0, y0, _), (x1, y1, _) in zip(fr, fr[1:]):
        if x0 <= x <= x1:
            return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
    return None


tput_series, tco_series, ttft_p95 = defaultdict(list), defaultdict(list), {}
for r in rows:
    if r["benchmark_type"] != "agentic_traces" or r["precision"] != "fp4" or not r.get("metrics"):
        continue
    if r["framework"] != "sglang" and not all_frameworks:
        continue
    m, hw = r["metrics"], r["hardware"].upper()
    name = hw + FRAMEWORK_LABEL.get(r["framework"], f" ({r['framework']})")
    key = (r["conc"], r["decode_tp"])   # B300 publishes two c16 points (TP4 and TP8): key by both
    tput_series[name].append((m["median_intvty"], m["tput_per_gpu"], key))
    tco_series[name].append((m["p90_intvty"], m["tput_per_gpu"] * 3600 / COST_PER_GPU_HOUR[hw], key))
    ttft_p95[name, key] = m["p95_ttft"]


def load(fs):
    tput, tco = [], []
    for f in fs:
        d = json.load(open(f))
        lat, t = d["request_metrics"]["latency"]["intvty"], d["request_metrics"]["throughput"]["per_gpu"]["total_tput_tps"]
        c = f"{int(d['conc'])}†" if f in s40_files else int(d["conc"])
        tput.append((lat["p50"], t, c))
        tco.append((lat["p90"], t * 3600 / COST_PER_GPU_HOUR["MI355X"], c))
    return sorted(tput), sorted(tco)


(ours_tput, ours_tco), (extra_tput, extra_tco) = load(files), load(extra_files)

style = {
    "MI355X": dict(color="red", marker="o", lw=2.2, label="MI355X, InferenceX published"),
    "B200": dict(color="tab:green", marker="^", lw=1.8, label="B200, InferenceX published"),
    "B300": dict(color="tab:olive", marker="v", lw=1.6, label="B300, InferenceX published"),
    "GB200": dict(color="tab:gray", marker="s", lw=1.2, ls="--", label="GB200 NVL72, InferenceX published"),
    "GB300": dict(color="tab:purple", marker="D", lw=1.2, ls="--", label="GB300 NVL72, InferenceX published"),
    "GB300 (Dynamo SGLang)": dict(color="tab:pink", marker="d", lw=1.0, ls=":",
                                  label="GB300 NVL72 (Dynamo SGLang), InferenceX published"),
    "GB300 (TRT-LLM)": dict(color="tab:brown", marker="P", lw=1.2, ls="-.", label="GB300 NVL72 (TRT-LLM), InferenceX published"),
    "TPUV7": dict(color="tab:cyan", marker="X", lw=1.4, label="TPU7x (Ironwood), InferenceX published"),
    "VR200 (Dynamo TRT-LLM)": dict(color="black", marker=".", lw=1.0, ls=":",
                                   label="Vera Rubin NVL72 (Dynamo TRT-LLM), InferenceX published"),
}
ORDER = ["VR200 (Dynamo TRT-LLM)", "GB200", "GB300", "GB300 (Dynamo SGLang)", "GB300 (TRT-LLM)", "TPUV7", "B200", "B300",
         "MI355X"]
fig, axes = plt.subplots(1, 2, figsize=(18, 6.6))
panels = [
    (axes[0], tput_series, ours_tput, extra_tput, 1, "Median interactivity (tokens/s per user)",
     "Throughput per GPU (tokens/s)", "Throughput per GPU"),
    (axes[1], tco_series, ours_tco, extra_tco, 1e6, "P90 interactivity (tokens/s per user)",
     "Total tokens per $1 TCO (millions)", "Total tokens per $1 TCO"),
]
for ax, series, ours, extra, scale, xl, yl, title in panels:
    for name in ORDER:
        if name in series:
            fr = frontier(series[name])
            ax.plot([p[0] for p in fr], [p[1] / scale for p in fr], ms=5, **style[name])
    fr = frontier(ours)
    ax.plot([p[0] for p in fr], [p[1] / scale for p in fr], "-", color="tab:blue", lw=3, zorder=5)
    ax.plot([p[0] for p in ours], [p[1] / scale for p in ours], "*", color="tab:blue", ms=15, ls="none", zorder=5,
            label=label_ours)
    if extra:
        ax.plot([p[0] for p in extra], [p[1] / scale for p in extra], "*", ms=12, mfc="none", mec="tab:blue", mew=1.4,
                ls="none", zorder=5, label="MI355X + SkyOpt, measured: not counted, or dominated by a counted point")
    ax.set_xlabel(xl)
    ax.set_ylabel(yl)
    ax.set_title(f"Muse Spark Open FP4, AgentX: {title}")
    ax.grid(alpha=0.3)
    ax.legend(fontsize=8, loc="upper right", framealpha=0.95)
if s40_files:
    fig.text(0.01, 0.005, "† stream-interval 40 (+ incremental streaming output where set), the setting of B300's "
             "published c4-c16 recipe. Not a decode speedup: InferenceX's client counts the tokens before the first "
             "streamed chunk as waiting time (TTFT) instead of per-token time, which raises median interactivity about "
             "8.6%.", fontsize=8, ha="left", va="bottom")
fig.tight_layout(rect=(0, 0.03 if s40_files else 0, 1, 1))


def label_once(ax, pts, others, scale):
    """Label each concurrency once, at its highest frontier point (else its highest point); skip a label that would
    overlap another label, one of our markers or the legend."""
    on_fr = {(x, y) for x, y, _ in frontier(pts)}
    best = {}
    for x, y, c in pts:
        rank = ((x, y) in on_fr, y)
        if c not in best or rank > best[c][0]:
            best[c] = (rank, x, y)
    renderer = fig.canvas.get_renderer()
    taken = [ax.get_legend().get_window_extent(renderer)]
    for x, y, _ in pts + others:
        px, py = ax.transData.transform((x, y / scale))
        taken.append(Bbox.from_extents(px - 9, py - 9, px + 9, py + 9))
    for c, (_, x, y) in sorted(best.items(), key=lambda kv: kv[1][0], reverse=True):
        for dx, dy, ha in ((8, 5, "left"), (8, -13, "left"), (-8, 5, "right"), (-8, -13, "right"), (0, 12, "center"),
                           (0, -20, "center")):
            t = ax.annotate(f"c{c}", (x, y / scale), textcoords="offset points", xytext=(dx, dy), ha=ha, fontsize=9,
                            color="tab:blue", fontweight="bold", zorder=7,
                            path_effects=[patheffects.withStroke(linewidth=3, foreground="white")])
            box = t.get_window_extent(renderer)
            if not any(box.overlaps(b) for b in taken):
                taken.append(box)
                break
            t.remove()


for ax, _, ours, extra, scale, *_ in panels:
    label_once(ax, ours, extra, scale)
fig.savefig(out, dpi=150)

def ttft_bound(x):
    """1.5x B300's published TTFT p95, interpolated at interactivity x along B300's throughput frontier."""
    fr = frontier(tput_series["B300"])
    for (x0, _, c0), (x1, _, c1) in zip(fr, fr[1:]):
        if x0 <= x <= x1:
            t0, t1 = ttft_p95["B300", c0], ttft_p95["B300", c1]
            return 1.5 * (t0 + (t1 - t0) * (x - x0) / (x1 - x0))
    return None


def point_info(fs):
    info = {}
    for f in fs:
        d = json.load(open(f))
        a = d.get("request_accounting", {})
        info[f] = (int(d["conc"]), d["request_metrics"]["latency"]["intvty"]["p50"], d["request_metrics"]["latency"]["ttft"]["p95"],
                   a.get("records_profiled", d.get("num_requests_successful")), a.get("error_categories") or {})
    return info


for title, series, ours, unit in [("Throughput per GPU vs median interactivity", tput_series, ours_tput, "tok/s/GPU"),
                                  ("Tokens per $1 TCO vs P90 interactivity", tco_series, ours_tco, "tok/$")]:
    names = [n for n in ["B300", "B200", "GB200", "GB300", "GB300 (Dynamo SGLang)", "GB300 (TRT-LLM)", "TPUV7",
                         "VR200 (Dynamo TRT-LLM)", "MI355X"] if n in series]
    print(f"\n{title}\n| Point | Series | SkyOpt {unit} at intvty | " + " | ".join(names) + " |")
    print("|---" * (len(names) + 3) + "|")
    for x, y, c in sorted(ours, reverse=True):
        cells = []
        for n in names:
            v = at(frontier(series[n]), x)
            cells.append(f"{y / v - 1:+.1%}" if v else "out of range")
        print(f"| c{c} | {label_ours} | {y:,.0f} at {x:.1f} | " + " | ".join(cells) + " |")

print("\nWaiting-time rule (TTFT p95 within 1.5x B300's published p95 at the same median interactivity)")
print("| Point | Series | TTFT p95 (s) | Bound (s) | Passes | Requests | Dropped by the benchmark |")
print("|---|---|---|---|---|---|---|")
for f, (c, x, t, n, errs) in sorted(point_info(files).items(), key=lambda kv: kv[1][0]):
    b = ttft_bound(x)
    ok = "yes" if b and t <= b else ("no" if b else "out of range")
    dropped = ", ".join(f"{k} {v}" for k, v in errs.items()) or "none"
    print(f"| c{c} | {label_ours} | {t:.1f} | {b:.1f} | {ok} | {n:,} | {dropped} |" if b else
          f"| c{c} | {label_ours} | {t:.1f} | - | {ok} | {n:,} | {dropped} |")
