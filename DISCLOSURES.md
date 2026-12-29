# Disclosures

What to weigh alongside the numbers in [`RESULTS.md`](RESULTS.md).

## How the points were measured

- **Self-measured, not InferenceX-official.** Every point is one 60-minute run with InferenceX's own client and recipe on our nodes; SemiAnalysis has not re-run them. Run-to-run noise is about 1-2%, hence the +4.15% bar for a claimed beat.
- **Two runs, never best-of.** Repeated points show both runs and their mean. Low-concurrency means: c5 stack -31.8% (-28.3% and -35.2%), c4 stack -22.3% (-22.2% and -22.3%), c7 stack -33.1% (-33.8% and -32.5%), c6 stack -30.9% (-33.7% and -28.1%).
- **The waiting-time rule is ours.** It checks TTFT p95 against 1.5x B300's published p95 at the same interactivity; InferenceX has no such rule. The prefill-decode-interval 128 + shortest-prefill-first cells starve a few long prompts: c28's TTFT max is 979 s (p99 38.5 s) and c16's is 254 s (p99 28.6 s). B300's own TP4 c28-c40 points use the same scheduling family and show TTFT std of 49-90 s.
- **Per-concurrency tuning.** Every concurrency has its own cell, and five concurrencies count two settings; B300's recipe is also tuned per concurrency. Every measured run of this build is plotted, with non-counted runs as hollow markers.
- **Synthetic acceptance.** InferenceX forces a simulated speculative acceptance (4.05) on every chip. No cell here changes the draft width or the acceptance. Collective swap (on in the c4-c24 no-offload cells) fuses the commit and simulated-acceptance step into one launch, with bit-identical output.
- **Second node.** c48 (prefill every 48), c64 (prefill every 24), c72 and c80 ran on a second node (same image, newer amdgpu 7.1.3); node-to-node parity A/A agreed within 0.5%.
- **Dropped requests.** Every hour at c32 and above drops exactly one empty one-token reply (InvalidInferenceResultError), counted in the totals.
- **Warm-up guard (harness, from Nov 6).** A server whose startup warm-up times out or fails is restarted once, before the measured hour; the first attempt's log is kept. A c88 run voided by a warm-up timeout under the preregistered condition was rerun (c88m48b, -0.7%), not counted twice. A c56 run that produced no data (host disk full) was rerun as c56p32c; the harness now waits for 20 GB of free disk before a server start.

## Streaming setting

B300's published recipe (InferenceX commit 7516df00) sets `stream-interval` at every point except c1:
- 40 at tp8 c4, c7 and c16, with `incremental-streaming-output` at c16;
- 20 at tp8 c20 and c24, and at every tp4 point.

Our cells use 20, except the points marked †, which use 40 (with incremental streaming output, ISO, where noted).
- **What it does:** the server streams tokens in chunks of 40 instead of 20. The first token is still sent at once.
- **What it does not do:** it is not a decode speedup. On our c20, the server-side decode rate per running-request count and the running-request histogram were unchanged, and throughput moved -0.5%.
  - Median interactivity rose 8.6%, because InferenceX's client times the tokens before the first content chunk into TTFT instead of per-token latency.
  - TTFT rose about 100 ms and end-to-end latency about 2%.
  - The effect depends on the mix of running requests: about +8.6% where two or more are usually running (c16-c20), and +4.5% interactivity / +2.1% throughput where one request dominates (a same-cell A/B at c4).
- **Output:** bit-identical. The setting is a stock SGLang flag.
- **Headline rule:**
  - Below c20, B300's own points use 40, so the † number is the like-for-like headline.
  - At c17 and c18 there is no setting-20 twin. B300's line there is the chord between its c16 (40 + ISO) and c20 (20) points. Our estimated gaps without the setting are about -1.8% (c18), -7.3% (c17 at 5 slots) and -5.7% (c17 at 4 slots). The estimate uses throughput +0.5% and speed per user / 1.086, which reproduces c20's measured setting-20 twin exactly (+1.3%).
  - At c20 and above, B300 uses 20, so the headline is our setting-20 point. For c20 that is +1.3%, not the † +7.3% to +7.6%.

## Baselines and comparison scope

- **B300 re-published on 2026-11-04** (new SGLang image `nightly-dev-cu13-20261030-302b78cc`, recipe at InferenceX commit 7516df00). Headline gaps use the current frontier; the 2026-10-28 frontier is kept for comparison. Our low-concurrency points (c4-c16) went from above B300 to below it with that update. The waiting-time limits are 1.5x the current B300 p95 at the same interactivity; under them, the c48 prefill-every-64 point is now over its limit (14.5 s vs 13.8 s).
- **InferenceX data re-pulled** at 2026-11-05 20:25Z, 2026-11-06 04:36Z and 16:55Z, and 2026-11-07 08:12Z. B300 is unchanged since 2026-11-04. B200 and GB200 were re-published on 2026-11-06, and six TPU7x (Ironwood) points were added. The plots use the 11-06 04:36Z snapshot ([`plots/inferencex_musespark_api_20261106T0436Z.json`](plots/inferencex_musespark_api_20261106T0436Z.json)), which the 11-07 pull matches byte for byte.
- **Other frameworks.** The main plot draws every system InferenceX publishes on SGLang. [`plots/all_systems_throughput_and_tco.png`](plots/all_systems_throughput_and_tco.png) adds every other framework. There, the GB300 NVL72 rack on TRT-LLM leads this build per GPU at c48-c80 (by 5-23%), and next-generation Vera Rubin NVL72 leads everywhere. Both are rack-scale systems; the like-for-like target is the 8-GPU node (B300).
- **Same concurrency, the rival's own settings.**
  - c10 uses B200's published c10 settings: B200 run 41297696082 at InferenceX commit c965ca2e, recipe blob 0432524e, with 3 slots, prefill every 128, cache share 0.4 and stream-interval 40; its NVIDIA-only flags are skipped. On top of those settings it adds our collective swap and exact stack. Results: 9,159 at 460.6 and 9,150 at 459.1 (two runs, same tree and cell), both ahead of B200's c10 (8,822 at 442.5) and GB300 Dynamo's c10 (9,024 at 436.7).
  - c1 uses B300's c1 settings verbatim (1 slot, no stream-interval setting) plus the exact stack, without collective swap. Result: 3,303 at 476.7. That is more throughput than B300, B200 and AMD at c1, but 3-6% slower per user. AMD's published c1 runs AMD's monokernel and the image's integer all-reduce.

## What the build contains

- **Parts 80-95, 99, 100 and 102-104 are settings only** (`serve.json` cells), mostly at stream-interval 40: c20 at 6 and 5 slots; c16 at 4 and 3 slots; c17 at 5 and 4 slots; c18 at 5 slots; c28, c72, c80 and c88 at stream-interval 40, beyond B300's setting there; c88 at 48 slots; c4, c5, c6 and c7; and c10 with B200's published c10 settings (part 104).
- **Parts 96-98 and 101 add exact code behind switches that are off by default:** twin a16w16 tiles, replicated embedding, sharded DFlash fc, and the drained-wait skip. Each passed a bit-exact gate with its switch on, and behaves byte-identically with it off. The cells that use them (the rows marked "exact stack" in RESULTS.md) switch on the twin and the replicated embedding; no cell switches on the sharded fc. The decode step did not change with them on (8.30 ms with one request, 10.08 ms with two), so the stack points get no lever credit. Their differences from the earlier c5-c7 cells come from the cells and run-to-run variance.
- **AMD's monokernel is excluded on precision.** Its post-attention stage rounds intermediates to bf16 before fp32 sums. It keeps the router weight at 16 bits. Its routing key overwrites the score's low 8 bits with the expert id, so near-ties can flip experts. These steps are built in, not switchable. Its speed edge is 0.15-0.3 ms at one request; it is about 1 ms slower at two. Every other low-concurrency lever we measured is in [`docs/low-concurrency.md`](docs/low-concurrency.md).

## Audits

Every counted point was audited:
- **Tree identity:** its measured `sglang/` tree is byte-identical (0 differing files) to the part it reproduces at. On 2026-11-05 this covered the 24 counted frontier points of that day; each later cell's `sglang/` tree is byte-identical to the tree that served it.
- **Settings identity:** its `serve.json` cells (`all`, the mode, and `<mode>_c<conc>`) equal those of every part in its "Reproduces at" range, and those parts' `sglang/` trees are identical.
- **Warm-up:** the server's last warm-up ended before the benchmark started, with 0 warm-up ReadTimeouts. Three points overlapped and are measured, not counted: COMB7 c4 (4,603 at 497.3) and the earlier tree's c4 and c10.
- **Hang guard:** every measured hour ran under a hang guard, so a stall voids the run and cannot distort a result.

## InferenceX acceptability

These results are **not submittable to InferenceX as they stand**. InferenceX's review checklist requires:
- an upstream `lmsysorg` image run exactly as shipped (no patches, no overwritten engine files, no forked wheels unless a waiver is filed);
- every production-useful flag documented in the SGLang cookbook, merged first;
- passing InferenceX's evals;
- simulated acceptance taken from the golden AL curve.

This stack is a patched SGLang (the seed `lmsysorg/sglang-rocm:muse-spark-open-1020` plus our parts). What would make it acceptable:
1. Upstream the kernel parts (and `--spec-collective-swap`, `--expert-replicas`, the SWA draft KV pool) to SGLang and aiter, so they ship in an `lmsysorg` image.
2. Add cookbook entries for the settings.
3. Re-run on that image and pass InferenceX evals.

Already compliant:
- **Upstream flags:** prefill-decode-interval, schedule-policy, swa-full-tokens-ratio, max-running-requests, HiCache flags, init-expert-location and chunk sizes all exist in the stock image.
- **Acceptance and draft:** simulated acceptance 4.05 (InferenceX's value); the draft model is served as shipped.
- **Model compute:** no FLOP-reducing changes.
- **All-reduce:** Muse Spark is grandfathered under InferenceX's integer all-reduce policy (it is listed at the 2026-10-28 policy baseline). The seed image `muse-spark-open-1020` and InferenceX's own MI355X image `muse-spark-open-1027` both set `ROCM_QUICK_REDUCE_QUANTIZATION=INT8` in their environment, and points measured before part 69 inherit it, as AMD's published points and the seed do. Exactness comparisons (bitwise gates, GSM8K) ran under the same setting on both arms. A/B at c40: with `NONE`, 31,907 at 239.2; with the inherited INT8, 32,076 at 240.2. That is -0.5%, within noise, so the integer all-reduce does not drive these results. Part 69 sets `NONE` for every cell, so all points measured on parts 69+ are fully exact.

**Stock image.** InferenceX's own MI355X image (`muse-spark-open-1027`), run as shipped (5,806 of 5,806 engine files hash-identical; integer quick all-reduce inherited from the image), upstream flags only, c40 with prefill every 64 = 24,677 at 124.5: -46.3% vs B300 (-43.1% vs its 2026-10-28 data) and -19.8% vs AMD's published MI355X curve. With the stock engine, AMD's published recipe is the better MI355X curve. The wins here come from the engine changes, which must be upstreamed to count on InferenceX.

## Why the gains are exact

- **Kernel parts 28-34 (class E):** bit-for-bit identical outputs to the parts 01-24 tree on all six gate setups: c4, c8 and c16 without KV offload, c32, the host-cache c48-c64 block, and c96. All 12 cells passed (candidate vs base, plus a same-tree repeat), with 0 GPU faults, and every new kernel's path proof was active on 8 of 8 ranks. The bitwise gates ran with dummy (random) weights, greedy sampling and 1 tokenizer worker. Kernel selection depends on shapes, not weight values, so the same code paths run as with real weights. Real-weight accuracy for the combined kernel tree is GSM8K c64 0.99. Parts 36-51 change only serve.json settings, so their numerics are those of the part-35 tree.
- **Part 35 (class R, stream-K extend attention):** precision battery PASS (relative L2 ratio at most 0.99995 vs the base path) and GSM8K c64 0.99 on the combined tree.
- **Part 26 (SWA draft KV pool):** default off, and bit-for-bit on all 6 setups on the second node.
- **Part 25 (startup-fault fix):** pads the aiter page-table storage tail so aiter's unmasked block-table load stays in bounds. Outputs are unchanged (E, inside the 12/12 gate). The startup fault was traced to AMD's aiter unified attention (unmasked block-table load) plus the seed's exact-width page table. The fix removes it by mechanism. Since 2026-11-03 05:00Z there have been 0 faults in 16 server starts on the first node and 9 point runs on the second, on padded trees. That is consistent with removal, but still not proof at the earlier ~1-3% rate.
- **COMB6 (parts 52-64):** 9 class E parts (bitwise gates PASS on all six gate setups, path proofs 8/8) and 4 class R parts: 58 router bf16x3 (max error 5x lower, top-8 identical), 59 autotune rule (max error identical, at most 1 ulp), 60 verify-head GEMM rows (error ratio 0.72), 61 l0 fused norm (stream bitwise >= 0.999996, attention <= 1 ulp). Real-weight GSM8K c64 0.99 = seed.
- **COMB7 (parts 66-68):** two class R parts, so R+: outputs diverge from the COMB6 tree at about token 5 (median) under simulated acceptance. 66 is target-side (99.97-100% elementwise bitwise, fp64 error identical). 67 is draft-side (fp64 error ratio 1.0000); under InferenceX's real-draft-token simulated acceptance, draft tokens are committed, so it changes committed text there, while in real decoding the target verifies every token. Gated items PASS; GSM8K c64 0.99 = seed.
- **Part 73 (FIXA):** class E robustness fix (eviction-entry agreement; see below). Gate A bitwise PASS on c32/c48/c64 forced-eviction/c96 with the agreement active 8/8. Gate B inconclusive: patched arms clean, but the unpatched control did not hang.
- **Parts 27, 36-51, 65, 69-72 and 74:** settings only (serve.json cells; 69 = exact all-reduce).

## HiCache eviction stall (known issue; fix in part 73)

The eviction entry (`swa.py` `evict_to_free_tokens`) is rank-local in the seed code. In the seed, a divergent entry silently forks the ranks' radix trees; with the HiCache agreement collective added on Oct 29, it becomes a stall instead. It was seen on an expert-rebalancing arm at c80 (KV pool 8.4% smaller), which is not in this build, and in 2 of 3 host-cache runs of the COMB6 bundle (c64 and c72 during warm-up, same traceback through `_hicache_tp_agree`; the COMB6 c80 run was clean). It was never seen on parts 25-51 (0 of about 7 host-cache runs). Part 73 (FIXA) makes the ranks agree on the eviction entry with one MAX all-reduce. Its reproducer test was inconclusive: the unpatched control did not hang.
