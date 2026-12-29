# Results: every measured point

One row per measured run. Every run used InferenceX's own AgentX harness (commit `a87a377ee`), client and recipe, for one 60-minute measured window in a fresh container on 8x MI355X. The source of each row is its result JSON under [`results/points/`](results/points/), indexed in [`results/points.json`](results/points.json).

- **Gap:** throughput per GPU divided by B300's published frontier at the same median interactivity (linear between its points), minus 1. The headline uses InferenceX's data of 2026-11-04 (B300 re-published with a new image, [`plots/inferencex_musespark_api_20261105T2025Z.json`](plots/inferencex_musespark_api_20261105T2025Z.json)). The data of 2026-10-28 is kept for comparison ([`plots/inferencex_musespark_api_20261101T1942Z.json`](plots/inferencex_musespark_api_20261101T1942Z.json)). Bold rows beat B300 by more than +4.15%.
- **TTFT p95 (limit):** the waiting-time rule, at most 1.5x B300's p95 interpolated along the same frontier.
- **Status:**
  - *on the frontier* = counted and not dominated by another counted point;
  - *dominated* = counted but superseded;
  - *measured, not counted* = failed a rule, with the reason in its build text.
- **Reproduces at:** the parts ([`final/parts/PARTS.md`](final/parts/PARTS.md)) whose `sglang/` tree equals the tree the point ran and whose `serve.json` cells equal its own. A range marked *with the new switches off* goes on through parts that only add code behind a switch that is off by default (96-98 and 101; byte-identical behavior when off). *Tree of parts ... with the run's own serve.json* means the code is a part's but the cell is not. `repro/run_point.sh <run>` rebuilds and reruns it.
- **†:** stream-interval 40 (+ incremental streaming output, "ISO", where noted), the setting of B300's published c4-c16 recipe. Not a decode speedup; see [`DISCLOSURES.md`](DISCLOSURES.md#streaming-setting). For c18 and c17 there is no setting-20 twin. The estimated gaps without the setting (throughput +0.5%, speed per user / 1.086, measured on c20) are about -1.8% (c18), -7.3% (c17 at 5 slots) and -5.7% (c17 at 4 slots). The same estimate gives +1.3% for c20 at 6 slots, matching its measured setting-20 twin (+1.3%). For the c20 rows marked †, the headline is the setting-20 point (+1.3% at 360.5), because B300 uses stream-interval 20 at c20.
- **Builds:**
  - "head code" is the tree of parts 73-95; parts 96-104 add only default-off code and cells;
  - "the exact stack" is the default-off low-concurrency code (parts 96-98 and 101), switched on by the point's cell: twin a16w16 tiles and replicated embedding, and at c4 also the drained-wait skip;
  - COMB4-R, COMB6 and COMB7 are earlier kernel bundles (parts 25-35, 52-64, 66-68);
  - FIXA is the HiCache eviction-entry fix (part 73; see [`DISCLOSURES.md`](DISCLOSURES.md#hicache-eviction-stall-known-issue-fix-in-part-73));
  - "parts 01-24 tree" is the first tree, before the kernel bundles;
  - "node 2" runs used the second, identical node.

| Point | Build | tok/s/GPU at median interactivity | vs B300 (2026-11-04) | vs B300 (2026-10-28) | TTFT p95 (limit) | Requests (dropped) | Status | Reproduces at (part) |
|---|---|---|---|---|---|---|---|---|
| c4† | c4 cell (2 slots, prefill every 128, stream-interval 40 + ISO) + the exact low-concurrency stack switched on (a16w16 twin, replicated embedding, drained-stream wait skip; bit-exact gate passed) (run 1 of 2; mean of the two runs -22.3%) | 4,744 at 520.5 | -22.2% | out of range | 1.9 s (5.0) | 708 (0) | counted, on the frontier | 102-104 |
| c4† | c4 cell + the exact stack (run 2 of 2, same tree and cell; mean of the two runs -22.3%) | 4,580 at 524.3 | -22.3% | out of range | 2.1 s (6.1) | 691 (0) | counted, on the frontier | 102-104 |
| c4† | head code + c4 cell: 2 slots, prefill every 128, stream-interval 40 + ISO (same cell as the 75-88 c4 point with only the streaming setting changed) | 4,604 at 523.2 | -22.6% | out of range | 1.9 s (5.8) | 699 (0) | counted, on the frontier | 89-94 |
| c5† | c5 cell (2 slots, prefill every 128, stream-interval 40 + ISO) + the exact stack (twin, replicated embedding) (run 1 of 2; mean of the two runs -31.8%) | 5,100 at 511.1 | -28.3% | out of range | 3.0 s (5.5) | 980 (0) | counted, on the frontier | 100 (+101-104 with the new switches off) |
| c6† | c6 cell (2 slots, stream-interval 40 + ISO) + the exact stack (twin, replicated embedding) (run 1 of 2; mean of the two runs -30.9%) | 5,784 at 498.5 | -33.7% | +19.6% | 3.8 s (7.6) | 1,044 (0) | counted, on the frontier | 103-104 |
| c6† | c6 cell + the exact stack (run 2 of 2, same tree and cell; mean of the two runs -30.9%) | 5,714 at 504.6 | -28.1% | +24.4% | 3.9 s (6.6) | 1,035 (0) | counted, on the frontier | 103-104 |
| c7† | c7 cell (B300's c7 settings: 2 slots, prefill every 64, stream-interval 40) + the exact stack (twin, replicated embedding) (run 1 of 2; mean of the two runs -33.1%) | 6,372 at 491.5 | -33.8% | +24.4% | 3.2 s (8.8) | 1,113 (0) | counted, on the frontier | 99-100 (+101-104 with the new switches off) |
| c7† | c7 cell + the exact stack (run 2 of 2, same tree and cell; mean of the two runs -33.1%) | 6,358 at 493.1 | -32.5% | +25.7% | 3.0 s (8.5) | 1,112 (0) | counted, on the frontier | 99-100 (+101-104 with the new switches off) |
| c7† | head code + c7 cell: 2 slots, prefill every 64, stream-interval 40 (B300's c7 settings) | 6,388 at 489.8 | -35.1% | +23.1% | 3.3 s (9.0) | 1,112 (0) | counted, on the frontier | 83-95 (+96-98 with the new switches off) |
| c10† | c10 cell = B200's published c10 settings (3 slots, prefill every 128, cache share 0.4, stream-interval 40) + collective swap + the exact stack; like-for-like with B200's c10 (8,822 at 442.5) and GB300-dynamo's c10 (9,024 at 436.7) (run 1 of 2; mean of the two runs -32.9%) | 9,159 at 460.6 | -32.4% | +44.0% | 3.0 s (13.9) | 1,590 (0) | counted, on the frontier | 104 |
| c16† | head code + c16 cell: 3 slots, prefill every 128, stream-interval 40 + ISO (B300's c16 settings) | 13,198 at 453.8 | -5.5% | +98.9% | 12.5 s (13.8) | 2,484 (0) | counted, on the frontier | 82-95 (+96-104 with the new switches off) |
| c16† | head code + c16 cell: 4 slots, prefill every 128, stream-interval 40 + ISO | 13,772 at 441.0 | -4.6% | +92.6% | 7.2 s (12.9) | 2,570 (0) | counted, on the frontier | 81 |
| c17† | head code + c17 cell: 4 slots, prefill every 128, stream-interval 40 + ISO | 14,973 at 432.6 | +1.6% | +99.9% | 8.9 s (12.3) | 2,753 (0) | counted, on the frontier | 88-95 (+96-104 with the new switches off) |
| c17† | head code + c17 cell: 5 slots, prefill every 128, stream-interval 40 + ISO | 15,291 at 413.9 | -0.7% | +59.8% | 5.7 s (10.9) | 2,832 (0) | counted, on the frontier | 87 |
| **c18†** | head code + c18 cell: 5 slots, prefill every 128, stream-interval 40 + ISO (run 1 of 2; mean of the two runs +4.74%) | **16,415 at 406.9** | **+4.9%** | +66.0% | 6.5 s (10.4) | 2,987 (0) | counted, on the frontier | 86-95 (+96-104 with the new switches off) |
| **c18†** | head code + c18 cell: 5 slots, prefill every 128, stream-interval 40 + ISO (run 2 of 2, same tree and cell; mean of the two runs +4.74%) | **16,353 at 407.2** | **+4.6%** | +65.6% | 6.3 s (10.4) | 2,991 (0) | counted, on the frontier | 86-95 (+96-104 with the new switches off) |
| c20 | COMB4-R + prefill every 48 + cache share 0.4 | 18,137 at 339.8 | +0.5% | +3.2% | 3.3 s (5.5) | 3,151 (0) | counted, on the frontier | 42-51 |
| c20 | COMB7 + exact all-reduce + prefill every 128 + cache share 0.4 | 17,533 at 360.5 | +1.3% | +20.0% | 5.5 s (7.0) | 3,091 (0) | counted, on the frontier | 71 |
| c20 | COMB7 + exact all-reduce + prefill every 64 + cache share 0.4 | 18,092 at 348.2 | +2.0% | +10.6% | 3.7 s (6.1) | 3,138 (0) | counted, on the frontier | 72 |
| c20 | head code (part 73: COMB7 + exact all-reduce + FIXA) + 8 slots, prefill every 128, cache share 0.4 | 17,843 at 357.0 | +2.4% | +18.1% | 3.9 s (6.7) | 3,112 (0) | counted, on the frontier | 78-79 |
| **c20†** | head code + c20 cell: 5 slots, prefill every 128, cache share 0.4, stream-interval 40 + ISO | **17,180 at 396.9** | **+7.3%** | +66.1% | 8.0 s (9.7) | 3,052 (0) | counted, on the frontier | 85-95 (+96-104 with the new switches off) |
| **c20†** | head code + c20 cell: 6 slots, prefill every 128, cache share 0.4, stream-interval 40 + ISO | **17,439 at 391.4** | **+7.6%** | +64.6% | 5.9 s (9.3) | 3,079 (0) | counted, on the frontier | 80-84 |
| **c28** | COMB4-R + prefill every 32 + cache share 0.4 (run 1 of 2; mean of the two runs +6.6%) | **24,773 at 277.9** | **+6.4%** | +8.7% | 2.7 s (12.3) | 4,300 (0) | counted, on the frontier | 39-45 |
| **c28** | COMB4-R + prefill every 32 + cache share 0.4 (run 2 of 2, same tree and cell; mean of the two runs +6.6%) | **24,765 at 280.0** | **+6.8%** | +9.1% | 2.5 s (12.0) | 4,296 (0) | counted, on the frontier | 39-45 |
| **c28†** | head code + c28 cell (prefill every 128, cache share 0.4) with stream-interval 40 + ISO (beyond B300's c28 setting, so the c28 headline stays the setting-20 point) | **23,036 at 339.2** | **+27.5%** | +30.5% | 4.5 s (5.4) | 4,150 (0) | counted, on the frontier | 90-95 (+96-104 with the new switches off) |
| **c40** | head code (part 73: COMB7 + exact all-reduce + FIXA) + prefill every 64 (run 1 of 2; mean of the two runs +13.4%) | **32,185 at 240.3** | **+14.4%** | +29.8% | 8.7 s (14.0) | 5,501 (1) | counted, on the frontier | 73-95 (+96-104 with the new switches off) |
| **c48** | COMB4-R + prefill every 64 | **36,106 at 212.2** | **+8.8%** | +13.5% | 14.5 s (13.8, over) | 6,704 (1) | counted, on the frontier | 36-47 |
| **c48** | head code (part 73: COMB7 + exact all-reduce + FIXA) + prefill every 48 + cache share 0.3 (run 2 of 2 on node 1, a cross-node repeat of the node-2 run; mean of the two runs +11.1%) | **38,379 at 205.6** | **+11.6%** | +14.7% | 8.7 s (13.7) | 7,109 (1) | counted, on the frontier | 73-95 (+96-104 with the new switches off) |
| **c56** | head code (part 73: COMB7 + exact all-reduce + FIXA) + original c56 cell (prefill delayer, prefill every step) (node 2) | **43,703 at 151.5** | **+7.2%** | +10.4% | 2.1 s (13.9) | 8,733 (1) | counted, on the frontier | 73, 77-95 (+96-104 with the new switches off) |
| **c56** | head code (part 73: COMB7 + exact all-reduce + FIXA) + c56 cell (prefill delayer) + prefill every 32 (run 2 of 2, same tree and cell; mean of the two runs +6.5%; an earlier attempt produced no data, disk full, disclosed) | **42,085 at 168.6** | **+6.9%** | +9.8% | 12.5 s (13.7) | 8,413 (1) | counted, on the frontier | 74-76 |
| **c64** | head code (part 73: COMB7 + exact all-reduce + FIXA) + prefill every step (node 2) | **48,329 at 134.7** | **+11.8%** | +18.4% | 8.4 s (14.9) | 10,167 (1) | counted, on the frontier | 76-95 (+96-104 with the new switches off) |
| **c64** | head code (part 73: COMB7 + exact all-reduce + FIXA) + prefill every 24 (run 1 of 2; mean of the two runs +14.0%) | **47,400 at 142.0** | **+14.1%** | +17.7% | 13.4 s (14.0) | 9,919 (1) | counted, on the frontier | 73-75 |
| **c64** | head code (part 73: COMB7 + exact all-reduce + FIXA) + prefill every 24 (run 2 of 2, same tree and cell; mean of the two runs +14.0%) | **47,430 at 140.9** | **+13.9%** | +17.5% | 13.3 s (14.0) | 9,894 (1) | counted, on the frontier | 73-75 |
| c72 | head code (part 73: COMB7 + exact all-reduce + FIXA) + original c72 cell, prefill every step (node 2) (run 1 of 2; mean of the two runs +0.9%) | 48,606 at 116.9 | +1.5% | +7.1% | 12.6 s (17.0) | 10,642 (1) | counted, on the frontier | 79-91 |
| c72† | head code + c72 cell (prefill every step) with stream-interval 40 + ISO (beyond B300's c72 setting, so the c72 headline stays the setting-20 point) | 48,553 at 121.6 | +3.9% | +10.0% | 12.6 s (16.8) | 10,636 (1) | counted, on the frontier | 92-95 (+96-104 with the new switches off) |
| c80† | head code + c80 cell (48 slots, prefill every step) with stream-interval 40 + ISO (beyond B300's setting, so the c80 headline stays the setting-20 point) | 51,095 at 101.6 | -0.4% | +3.6% | 8.6 s (15.9) | 11,531 (1) | counted, on the frontier | 93-95 (+96-104 with the new switches off) |
| c88† | head code + c88 cell (48 slots, prefill every step) with stream-interval 40 + ISO (beyond B300's setting, so the c88 headline stays the setting-20 point) | 52,240 at 99.7 | +1.0% | +4.8% | 12.8 s (15.8) | 11,969 (1) | counted, on the frontier | 94-95 (+96-104 with the new switches off) |
| c1 | c1 cell = B300's c1 settings verbatim (1 slot, no stream-interval setting) + the exact stack (twin, replicated embedding, drained-wait skip); like-for-like with B300's c1 (3,217 at 502.5) | 3,303 at 476.7 | -71.3% | -42.2% | 1.0 s (11.2) | 307 (0) | counted, dominated by another counted point | tree of parts 101-104 with the run's own serve.json |
| c4 | head code (part 73: COMB7 + exact all-reduce + FIXA) + 2-slot c4 cell, prefill every 128 | 4,510 at 500.9 | -46.5% | -4.9% | 1.5 s (7.2) | 688 (0) | counted, dominated by another counted point | 75-88 |
| c4† | c4 cell (2 slots, prefill every 128, stream-interval 40 + ISO) + env HSA_ALLOCATE_QUEUE_DEV_MEM=1 (a lever measured null; env only, bit-exact; AMD disables this queue mode by default in containers because of a crash; none seen here) | 4,577 at 523.5 | -22.9% | out of range | 2.1 s (5.9) | 693 (0) | counted, dominated by another counted point | 95 (+96-101 with the new switches off) |
| c5† | c5 cell + the exact stack (run 2 of 2, same tree and cell; mean of the two runs -31.8%) | 5,040 at 505.9 | -35.3% | out of range | 3.9 s (6.4) | 957 (0) | counted, dominated by another counted point | 100 (+101-104 with the new switches off) |
| c5† | head code + c5 cell: 2 slots, prefill every 128, stream-interval 40 + ISO | 4,802 at 501.4 | -42.5% | +1.7% | 3.1 s (7.1) | 868 (0) | counted, dominated by another counted point | 84-95 (+96-99 with the new switches off) |
| c6 | COMB6 + 2-slot c6 cell, prefill every 128 | 5,827 at 471.8 | -52.0% | -1.5% | 5.4 s (12.0) | 1,048 (0) | counted, dominated by another counted point | 65 |
| c8 | COMB4-R + prefill every 128 + collective swap | 7,470 at 451.1 | -46.9% | +10.8% | 6.7 s (13.6) | 1,374 (0) | counted, dominated by another counted point | 49-51 |
| c8 | COMB4-R + prefill every 64 | 7,621 at 445.3 | -46.6% | +9.2% | 5.3 s (13.2) | 1,386 (0) | counted, dominated by another counted point | 41-48 |
| c8 | COMB7 + exact all-reduce + prefill every 64 + collective swap | 7,698 at 450.5 | -45.4% | +13.8% | 4.6 s (13.6) | 1,393 (0) | counted, dominated by another counted point | 70-72 |
| c10† | c10 cell + collective swap + the exact stack (run 2 of 2, same tree and cell; mean of the two runs -32.9%) | 9,150 at 459.1 | -33.5% | +42.4% | 3.0 s (14.1) | 1,590 (0) | counted, dominated by another counted point | 104 |
| c10 | COMB4-R + prefill every 32 | 8,952 at 430.9 | -39.5% | +18.5% | 7.5 s (12.2) | 1,580 (0) | counted, dominated by another counted point | 44-51 |
| c10 | COMB6 + prefill every 32 | 9,048 at 434.2 | -38.3% | +21.9% | 7.3 s (12.4) | 1,578 (0) | counted, dominated by another counted point | 64-65 |
| c12 | COMB4-R + prefill every 128 | 8,221 at 433.4 | -44.1% | +10.3% | 4.3 s (12.4) | 1,615 (0) | counted, dominated by another counted point | 40-51 |
| c16 | COMB4-R + prefill every 128 | 13,689 at 400.5 | -13.8% | +34.5% | 8.0 s (9.9) | 2,553 (0) | counted, dominated by another counted point | 45-51 |
| c16 | COMB4-R + prefill every 64 | 14,014 at 386.9 | -14.3% | +29.1% | 4.1 s (8.9) | 2,588 (0) | counted, dominated by another counted point | 37-44 |
| c16 | COMB4-R kernels only | 14,184 at 375.7 | -15.4% | +13.9% | 3.1 s (8.1) | 2,625 (0) | counted, dominated by another counted point | 35-36 |
| c16 | COMB6 + prefill every 128 | 13,900 at 404.1 | -11.7% | +38.8% | 6.5 s (10.2) | 2,574 (0) | counted, dominated by another counted point | 64-65 |
| c16 | head code + c16 cell: 4 slots, prefill every 128 | 13,975 at 406.1 | -10.8% | +40.8% | 5.6 s (10.3) | 2,580 (0) | counted, dominated by another counted point | 73-80 |
| c16† | head code + c16 cell with B300's exact c16 settings: 3 slots, prefill every 88, stream-interval 40 + ISO, shortest-prefill-first (attempt 2 after a warm-up restart, disclosed) | 13,621 at 440.7 | -5.7% | +90.2% | 10.4 s (12.9) | 2,536 (0) | counted, dominated by another counted point | tree of parts 73-95 with the run's own serve.json |
| c24 | COMB4-R + collective swap | 21,754 at 305.9 | -1.4% | +0.4% | 6.1 s (8.3) | 3,767 (0) | counted, dominated by another counted point | 38-51 |
| c28 | COMB4-R + prefill every 128 + cache share 0.4 | 22,946 at 312.6 | +5.5% | +10.0% | 4.5 s (7.3) | 4,138 (0) | counted, dominated by another counted point | 46-51 |
| c28 | head code (part 73: COMB7 + exact all-reduce + FIXA) + prefill every 128 + cache share 0.4 (run 1 of 2; mean of the two runs +5.6%) | 22,907 at 315.0 | +6.1% | +11.4% | 4.1 s (7.0) | 4,143 (0) | counted, dominated by another counted point | 73-89 |
| c28 | head code (part 73: COMB7 + exact all-reduce + FIXA) + prefill every 128 + cache share 0.4 (run 2 of 2, same tree and cell; mean of the two runs +5.6%) | 22,798 at 314.3 | +5.1% | +10.4% | 4.4 s (7.1) | 4,139 (0) | counted, dominated by another counted point | 73-89 |
| c32 | parts 01-24 tree | 29,084 at 235.2 | +0.1% | +11.5% | 1.4 s (14.0) | 4,678 (1) | counted, dominated by another counted point | 24 |
| c40 | COMB4-R + prefill every 64 | 32,076 at 240.2 | +13.9% | +29.3% | 8.8 s (14.0) | 5,478 (1) | counted, dominated by another counted point | 51 |
| c40 | head code (part 73: COMB7 + exact all-reduce + FIXA) + prefill every 64 (run 2 of 2, same tree and cell; mean of the two runs +13.4%) | 31,925 at 238.9 | +12.4% | +26.9% | 9.3 s (14.0) | 5,483 (1) | counted, dominated by another counted point | 73-95 (+96-104 with the new switches off) |
| c48 | COMB4-R + prefill every 48 + cache share 0.3 (node 2) | 38,200 at 203.6 | +10.0% | +12.5% | 10.5 s (13.7) | 7,092 (1) | counted, dominated by another counted point | 48-51 |
| c48 | head code (part 73: COMB7 + exact all-reduce + FIXA) + prefill every 48 + cache share 0.3 (node 2) (run 1 of 2; mean of the two runs +11.1%) | 38,357 at 204.0 | +10.6% | +13.3% | 9.2 s (13.7) | 7,120 (1) | counted, dominated by another counted point | 73-95 (+96-104 with the new switches off) |
| c56 | head code (part 73: COMB7 + exact all-reduce + FIXA) + c56 cell (prefill delayer) + prefill every 32 (run 1 of 2; mean of the two runs +6.5%) | 41,939 at 167.0 | +6.2% | +9.1% | 11.1 s (13.7) | 8,392 (1) | counted, dominated by another counted point | 74-76 |
| c56 | parts 01-24 tree | 42,801 at 143.9 | +3.4% | +6.6% | 2.0 s (14.0) | 8,605 (1) | counted, dominated by another counted point | 24 |
| c64 | COMB4-R + prefill every 24 (node 2) | 47,182 at 139.6 | +12.5% | +16.6% | 13.5 s (14.2) | 9,860 (1) | counted, dominated by another counted point | 47-51 |
| c64 | COMB4-R kernels only | 48,040 at 132.9 | +9.9% | +16.6% | 7.9 s (15.2) | 10,108 (1) | counted, dominated by another counted point | 35-46 |
| c64 | parts 01-24 tree | 47,154 at 128.3 | +4.9% | +11.2% | 8.9 s (15.8) | 9,949 (1) | counted, dominated by another counted point | 24 |
| c72 | COMB4-R + prefill every 16 (node 2) | 47,822 at 117.8 | +0.2% | +5.9% | 16.2 s (17.0) | 10,468 (1) | counted, dominated by another counted point | 43-51 |
| c72 | head code (part 73) + original c72 cell, prefill every step (run 2 of 2 on node 1, a cross-node repeat of the node-2 run; mean of the two runs +0.9%) | 47,931 at 117.4 | +0.3% | +6.0% | 13.3 s (17.0) | 10,530 (1) | counted, dominated by another counted point | 79-91 |
| c72 | parts 01-24 tree | 47,090 at 112.3 | -3.7% | +1.1% | 14.4 s (16.6) | 10,374 (1) | counted, dominated by another counted point | 24 |
| c80 | COMB4-R, 48 running slots (node 2) | 50,452 at 96.4 | -3.8% | -0.5% | 9.5 s (15.5) | 11,436 (1) | counted, dominated by another counted point | 50-51 |
| c80 | COMB6, 48 running slots (node 2) | 51,144 at 97.1 | -2.2% | +1.2% | 7.9 s (15.6) | 11,547 (1) | counted, dominated by another counted point | 64-65 |
| c80 | head code + c80 cell: 48 running slots, prefill every step | 51,218 at 97.6 | -1.8% | +1.7% | 8.5 s (15.6) | 11,538 (1) | counted, dominated by another counted point | 73-92 |
| c88 | head code + c88 cell: 48 running slots, prefill every step (rerun of a run voided by a warm-up timeout, which it reproduces within noise) | 52,147 at 96.0 | -0.7% | +2.7% | 12.8 s (15.5) | 11,939 (1) | counted, dominated by another counted point | 91-93 |
| c4 | COMB7, 2-slot c4 cell (warm-up overlapped the window) | 4,603 at 497.3 | -48.2% | -5.8% | 2.0 s (7.8) | 700 (0) | measured, not counted | none (measured tree, not a part) |
| c4† | head code + c4 cell: 1 slot, stream-interval 40 + ISO (B300's c4 settings); TTFT p95 over the limit | 4,496 at 529.3 | -20.1% | out of range | 9.8 s (7.5, over) | 676 (0) | measured, not counted | tree of parts 73-95 with the run's own serve.json |
| c4 | earlier tree (warm-up overlapped) | 4,564 at 461.4 | -66.1% | -27.9% | 1.9 s (13.8) | 686 (0) | measured, not counted | none (measured tree, not a part) |
| c10 | earlier tree (warm-up overlapped) | 8,767 at 409.9 | -43.6% | -10.1% | 9.4 s (10.6) | 1,562 (2) | measured, not counted | - |
| c12 | COMB6 + exact all-reduce + prefill every 128 (no part has this tree and setting) | 8,157 at 434.8 | -44.3% | +10.2% | 5.3 s (12.4) | 1,606 (0) | measured, not counted | none (measured tree, not a part) |
| c20 | head code + c20 cell: 4 slots; TTFT p95 over the limit | 16,278 at 386.0 | -0.7% | +48.2% | 14.1 s (8.9, over) | 2,985 (0) | measured, not counted | tree of parts 73-95 with the run's own serve.json |
| c40 | COMB4-R c40 with exact all-reduce (A/B arm) | 31,907 at 239.2 | +12.6% | +27.3% | 10.6 s (14.0) | 5,473 (1) | measured, not counted | none (measured tree, not a part) |
| c56 | COMB4-R + prefill every 32 (below B300's line) | 37,920 at 166.4 | -4.1% | -1.4% | 12.8 s (13.7) | 7,526 (1) | measured, not counted | none (measured tree, not a part) |
| c80 | COMB4-R + cache share 0.3 (over the waiting-time limit) | 49,803 at 99.7 | -3.7% | -0.1% | 17.6 s (15.8, over) | 11,263 (1) | measured, not counted | none (measured tree, not a part) |
| c88 | head code + c88 cell: 48 running slots; a warm-up request timed out before the measured hour (preregistered warm-up condition), rerun as c88m48b | 52,144 at 95.8 | -0.8% | +2.5% | 12.8 s (15.5) | 11,966 (1) | measured, not counted | 91-93 |
| c40 | InferenceX MI355X image 1027, unmodified | 24,677 at 124.5 | -46.3% | -43.1% | 19.1 s (16.4, over) | 4,598 (1) | stock InferenceX image (reference) | - (stock image) |

Notes:
- **c48 36,106 at 212.2 (COMB4-R, prefill every 64):** counted under the 2026-10-28 B300 data. Under the 2026-11-04 data its TTFT p95 (14.5 s) is over the limit (13.8 s), as the row shows. It is kept as counted and disclosed.
- **Stock image:** InferenceX's own MI355X image run exactly as shipped, as a reference: c40 at -46% vs the 2026-11-04 B300 data (-43% vs 2026-10-28). The gains come from the engine changes.
- **Dropped requests:** at c32 and above, every hour drops exactly one empty one-token reply (InvalidInferenceResultError), counted in the totals.

## Not part of this build

Three points ran a separate code layer with AMD's 1027 monokernels. That kernel fails the exactness bar ([`docs/low-concurrency.md`](docs/low-concurrency.md)), and the layer's code is not released. They are listed for reference only and are not in the plots.

| Point | Build | tok/s/GPU at median interactivity | vs B300 (2026-11-04) | vs B300 (2026-10-28) | TTFT p95 (limit) | Requests (dropped) |
|---|---|---|---|---|---|---|
| c2 | monokernel layer | 3,401 at 503.2 | -58.2% | -26.9% | 1.1 s (6.8) | 480 (0) |
| c4 | monokernel layer | 4,581 at 494.7 | -50.3% | -8.2% | 2.0 s (8.2) | 693 (0) |
| c8 | monokernel layer, hybrid cell | 7,623 at 425.4 | -49.1% | -15.7% | 5.4 s (11.8) | 1,385 (0) |
