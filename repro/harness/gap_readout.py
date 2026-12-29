"""gap_readout.py <pushed dir> [<pushed dir> ...]: score measured AgentX points against the published B300 frontier
(InferenceX 10-28 republish, piecewise-linear in interactivity) and print tails. Offline; reads the InferenceX result json."""
import glob, json, os, sys

B300 = sorted([(505.1, 4575), (487.8, 3174), (429.2, 7625), (425.5, 9041), (387.6, 10764), (365.0, 13975), (337.8, 17845),
               (305.8, 21667), (242.7, 24192), (202.4, 34248), (190.8, 36661), (134.2, 40857), (93.6, 51418), (85.8, 54601)],
              reverse=True)  # all 14 B300 sglang AgentX points, InferenceX API 2026-10-28 (TP8 c1-c24, TP4 c16-c48)
B300 = [p for p in B300 if p[1] > 0]


def frontier(points):
    pts, best, keep = sorted(points, key=lambda p: (-p[0], -p[1])), -1, []
    for x, y in pts:
        if y > best:
            keep.append((x, y)); best = y
    return keep  # descending intvty, ascending tput


F = frontier(B300)


def bar(i):
    if i >= F[0][0]:
        return F[0][1]
    for (x1, y1), (x2, y2) in zip(F, F[1:]):
        if x2 <= i <= x1:
            return y1 + (y2 - y1) * (i - x1) / (x2 - x1)
    return None  # beyond B300's lowest-intvty point


for d in sys.argv[1:]:
    for f in sorted(glob.glob(os.path.join(d, "points", "c*", "musespark_tp8_conc*.json"))):
        j = json.load(open(f))
        m = j["request_metrics"]
        iv = m["latency"]["intvty"]["p50"]
        tp = m["throughput"]["per_gpu"]["total_tput_tps"]
        ap = os.path.join(os.path.dirname(f), "result", "aiperf_artifacts", "profile_export_aiperf.json")
        a = json.load(open(ap)) if os.path.exists(ap) else {}
        t = a.get("time_to_first_token", {})
        ttft = {k: t[k] / 1000 for k in ("p50", "p99", "max") if k in t}
        n = (a.get("request_count") or {}).get("avg") or j.get("num_requests_total")
        b = bar(iv)
        gap = f"{100 * (tp / b - 1):+.2f}%" if b else "beyond B300 range"
        bs = f"{b:,.0f}" if b else "n/a"
        print(f"{os.path.basename(d)} c{j['conc']}: {tp:,.0f} tok/s/GPU at intvty {iv:.1f} | B300 there {bs} | gap {gap} | "
              f"TTFT p50 {ttft.get('p50', float('nan')):.2f} p99 {ttft.get('p99', float('nan')):.2f} max {ttft.get('max', float('nan')):.2f} s | requests {n}")
