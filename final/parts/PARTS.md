# The parts, in the order they were built

The final tree is the seed plus these 103 parts applied in order (`git am final/parts/*.patch` on the seed reproduces it
commit for commit; `repro/make_state.sh` does the same for any part). Parts 01-24 are the first tree, parts 25-79 the
build of 2026-11-05 morning, and parts 80-95, 99, 100 and 102-104 the cells measured after it. Parts 96-98 and 101 are
the exact low-concurrency code, each behind a switch that is off by default (byte-identical behavior when off). The cells
of parts 99, 100 and 103 switch on the twin and the replicated embedding for c7, c5 and c6; the c4 cell of part 102 and
the c10 cell of part 104 switch on both and the drained-wait skip. No cell switches on part 98 (fc-SP). There is no part
11.
`SGLANG_TREES.tsv` lists the git tree of `sglang/` after each part, which `make_state.sh` checks.

Every point in [`RESULTS.md`](../../RESULTS.md) names the parts it reproduces at: the parts whose `sglang/` tree equals
the tree it ran and whose `serve.json` cells equal the ones it ran. Later parts change code or cells that some earlier
points depended on, so not every point reproduces at the last part.

Precision classes: **E** = bit-identical output; **R** = summation order only, at equal or higher precision, with an
fp64 precision test and GSM8K; **R+** = an fp32 reformulation at equal or higher precision, with its error bound or test.

| Part | What it does | Class |
|---|---|---|
| 01 | launch / serving glue, proof-line logging, Triton fast launch, scheduler / tokenizer / warmup | E (host and scheduling only) |
| 02 | integer custom all-gather, registered-pool collectives, input-pool guard | E |
| 03 | per-width GEMM picks (class R table), router bf16x3, GEMM dispatch replay | R, R+ |
| 04 | verify / extend attention kernels and the fused QK-norm / RoPE / FP8 KV paths | E, R, R+ |
| 05 | DFlash fused sparse verify, selector, commit, draft-graph and conv paths | E, R |
| 06 | sharded MoE front / tail (moe_shard), compact / native A4 experts, routing front, prefill SP MoE glue | E, R |
| 07 | expert placement maps, replicated hot experts, --expert-map-dir / --expert-replicas | E, R |
| 08 | HiCache fixes: eviction backstop, lagged ready-ack sync, TP agreement, THP host pool | E (scheduling and memory) |
| 09 | collective swap (packed accept-pair sync, fused tail); every rank uses rank 0's simulated-acceptance draw | E |
| 10 | benchmark/ provenance tools, per-point serve.json cells | no numerics |
| 12 | fill replicated-expert rows from their home rows after any load (dummy and sharded loaders included); the fill vote runs on the CPU group | E (a no-op on real weights) |
| 13 | --load-format dummy initializes uint8 (MXFP4) parameters | test path only |
| 14 | scope every Muse Spark serving path to ROCm + Muse Spark (CUDA and other models unchanged) and log how the gate resolved | E |
| 15 | collective swap tail: fp fusion pinned on both chain-sampler launches with a bitwise on/off test; the selector transform uses the base's torch ops | E |
| 16 | enforce the aiter registered input pool split and its ownership; 8-rank byte-equality test of the registered collectives | E |
| 17 | sparse verify keyed on temperature-scaled logits; window-only test; verify-reduce tile guard; output-buffer checks before raw-pointer launches | E |
| 18 | fused FP8 KV store tested against set_kv_buffer (overflow saturation disclosed); cached KV pointers invalidated on change | E (bitwise except FP8 overflow saturation, disclosed) |
| 19 | width-table picks: determinism enforced at load and in the replay test | E |
| 20 | one-time path lines instead of per-step counters; expert maps shipped once as package data; no run-internal names; class-R docstrings | no numerics |
| 21 | test: the native-A4 prefill requantization equals the seed's compact-A4 requantization bit for bit | test |
| 22 | test the replicated-expert fill vote and that it never runs on the expert-parallel device group | test |
| 23 | serve.json cells of every counted record (c4 at 2 slots, c56 with the prefill delayer, c72 at 36 slots, c96 at 48 slots) | settings (serve.json) |
| 24 | serve.json cell of the uncapped c40 point (40 slots, with the host cache) | settings (serve.json) |
| 25 | aiter backend pads the page-table storage tail (startup-fault fix) | E |
| 26 | DFLASH draft KV pool on the hybrid-SWA target's sliding-window ids (SGLANG_ENABLE_DFLASH_SWA_DRAFT_KV, default off) | E (default off) |
| 27 | serve.json kvnone_c28 enables the SWA-indexed DFLASH draft KV pool (SGLANG_ENABLE_DFLASH_SWA_DRAFT_KV=1) | settings (serve.json) |
| 28 | _qkv_epilogue K/V program split + hoisted loads in both decode kernels; fused_norm_residual load hoist | E |
| 29 | bf16_splitk_gemm block_m kwarg; the qkv call uses block_m=32 above 16 rows | E |
| 30 | full-layer short extends through aiter unified_attention_3d at BLOCK_M 32 | E |
| 31 | one-request full-layer verify (head-tile / head-partials split, load-first reduce) | E |
| 32 | moe_shard_hip logit reduce + tail kernel | E |
| 33 | HIP lm_head-tail selection with a load-time byte-identity self-check | E (load-time byte-identity self-check) |
| 34 | route_a4 v2, the same integer algorithm with fewer dependent LDS round trips | E |
| 35 | stream-K extend attention (class R) | R |
| 36 | serve.json hicache_c48 prefill-decode-interval 64 | settings (serve.json) |
| 37 | serve.json kvnone_c16 prefill-decode-interval 64 | settings (serve.json) |
| 38 | serve.json kvnone_c24 spec-collective-swap on | settings (serve.json) |
| 39 | serve.json kvnone_c28 prefill-decode-interval 32 and swa-full-tokens-ratio 0.4 | settings (serve.json) |
| 40 | serve.json kvnone_c12 prefill-decode-interval 128 | settings (serve.json) |
| 41 | serve.json kvnone_c8 prefill-decode-interval 64 and spec-collective-swap on | settings (serve.json) |
| 42 | serve.json kvnone_c20 prefill-decode-interval 48 and swa-full-tokens-ratio 0.4 | settings (serve.json) |
| 43 | serve.json hicache_c72 prefill-decode-interval 16 and swa-full-tokens-ratio 0.3 | settings (serve.json) |
| 44 | serve.json kvnone_c10 prefill-decode-interval 32 | settings (serve.json) |
| 45 | serve.json kvnone_c16 prefill-decode-interval 128 | settings (serve.json) |
| 46 | serve.json kvnone_c28 prefill-decode-interval 128 | settings (serve.json) |
| 47 | serve.json hicache_c64 prefill-decode-interval 24 | settings (serve.json) |
| 48 | serve.json hicache_c48 prefill-decode-interval 48 and swa-full-tokens-ratio 0.3 | settings (serve.json) |
| 49 | serve.json kvnone_c8 prefill-decode-interval 128 | settings (serve.json) |
| 50 | serve.json adds hicache_c80 (48 running slots) | settings (serve.json) |
| 51 | serve.json hicache_c40 prefill-decode-interval 64 | settings (serve.json) |
| 52 | fused_norm_residual hoists only at <= 256 rows (removes part 28's prefill FFN-boundary cost); bits unchanged | E |
| 53 | lm_head_select v2.1, plus two draft-graph data-movement cuts | E |
| 54 | custom Ulysses all-to-all through the aiter registered pool, plus copy folds | E |
| 55 | one-time proof log when a curated fused-op rule applies | log only |
| 56 | exact verify-head GEMM pick at M24/32 | E |
| 57 | packed DFlash aux-hidden captures | E |
| 58 | router bf16x3 path from 257 rows (ROUTER_BF16X3_MIN_M 1024 -> 257) | R |
| 59 | MI355X fused Triton op autotune rule (rms_norm_gate n_rows >= 65536) | R |
| 60 | verify-head width GEMM, class R rows at M8/16 | R |
| 61 | first-layer fused norm path (embed norm, residual cast and pre-norm in one launch) | R |
| 62 | drop unconsumed stream-event records (WAR barrier already off on ROCm) | E |
| 63 | one tagged broadcast launch per speculative TP sync pair (collective-swap cells) | E |
| 64 | a16w16 tiles for the draft gate/up/down and O projection at decode widths, warm-up byte-identity gated | E |
| 65 | serve.json adds kvnone_c6 (2 slots, stream-interval 20, spec-collective-swap, prefill-decode-interval 128) | settings (serve.json) |
| 66 | SWA verify partials num_warps 2 -> 4, reduce 4 -> 1 (target-side) | R |
| 67 | DFlash draft conv projection on the tiled split-K GEMM at 8-16 rows (draft-side) | R |
| 68 | log lines only: the conv-projection ACTIVE line and the stream-K extend-attention call counter (no behavior change) | log only |
| 69 | serve.json sets ROCM_QUICK_REDUCE_QUANTIZATION=NONE for every cell (exact all-reduce) | settings (env: exact all-reduce) |
| 70 | serve.json kvnone_c8 prefill-decode-interval 128 -> 64 | settings (serve.json) |
| 71 | serve.json kvnone_c20 prefill-decode-interval 48 -> 128 | settings (serve.json) |
| 72 | serve.json kvnone_c20 prefill-decode-interval 128 -> 64 | settings (serve.json) |
| 73 | FIXA: HiCache eviction-entry agreement, MAX-reduce the shortfalls before evict_for_alloc | E |
| 74 | serve.json hicache_c56 prefill-decode-interval 32 | settings (serve.json) |
| 75 | serve.json kvnone_c4 prefill-decode-interval 128 | settings (serve.json) |
| 76 | serve.json hicache_c64 prefill every step | settings (serve.json) |
| 77 | serve.json hicache_c56 back to the original cell (prefill delayer, prefill every step) | settings (serve.json) |
| 78 | serve.json kvnone_c20 8 slots, prefill-decode-interval 128 | settings (serve.json) |
| 79 | serve.json hicache_c72 back to the original cell (prefill every step) | settings (serve.json) |
| 80 | serve.json kvnone_c20: 6 slots, prefill every 128, stream-interval 40 with incremental streaming output | settings (serve.json) |
| 81 | serve.json kvnone_c16: 4 slots, prefill every 128, stream-interval 40 with incremental streaming output | settings (serve.json) |
| 82 | serve.json kvnone_c16: 3 slots, prefill every 128, stream-interval 40 with incremental streaming output | settings (serve.json) |
| 83 | serve.json kvnone_c7: 2 slots, prefill every 64, stream-interval 40 | settings (serve.json) |
| 84 | serve.json kvnone_c5: 2 slots, prefill every 128, stream-interval 40 with incremental streaming output | settings (serve.json) |
| 85 | serve.json kvnone_c20: 5 slots, prefill every 128, stream-interval 40 with incremental streaming output | settings (serve.json) |
| 86 | serve.json kvnone_c18: 5 slots, prefill every 128, stream-interval 40 with incremental streaming output | settings (serve.json) |
| 87 | serve.json kvnone_c17: 5 slots, prefill every 128, stream-interval 40 with incremental streaming output | settings (serve.json) |
| 88 | serve.json kvnone_c17: 4 slots, prefill every 128, stream-interval 40 with incremental streaming output | settings (serve.json) |
| 89 | serve.json kvnone_c4: 2 slots, prefill every 128, stream-interval 40 with incremental streaming output | settings (serve.json) |
| 90 | serve.json kvnone_c28: prefill every 128, stream-interval 40 with incremental streaming output | settings (serve.json) |
| 91 | serve.json adds hicache_c88: 48 running slots, prefill every step | settings (serve.json) |
| 92 | serve.json hicache_c72: prefill every step, stream-interval 40 with incremental streaming output | settings (serve.json) |
| 93 | serve.json hicache_c80: 48 running slots, prefill every step, stream-interval 40 with incremental streaming output | settings (serve.json) |
| 94 | serve.json hicache_c88: 48 running slots, prefill every step, stream-interval 40 with incremental streaming output | settings (serve.json) |
| 95 | serve.json kvnone_c4 adds HSA_ALLOCATE_QUEUE_DEV_MEM=1 (env only) | settings (serve.json) |
| 96 | twin: a16w16 O projection and DFlash draft down at 8-32 rows from a tile-contiguous weight copy (default off) | E (code, default off; bit-exact with the switch on) |
| 97 | replicated target embedding for target verify and the DFlash draft block (default off) | E (code, default off; bit-exact with the switch on) |
| 98 | fc-SP: DFlash fc projection on the sequence-parallel token shard, with an exception-safe rank probe (default off) | E (code, default off; bit-exact with the switch on) |
| 99 | serve.json kvnone_c7 switches on the twin and the replicated embedding | settings (serve.json) |
| 100 | serve.json kvnone_c5 switches on the twin and the replicated embedding | settings (serve.json) |
| 101 | skip the overlap step's forward wait on a drained schedule stream (SGLANG_MUSE_SKIP_DRAINED_SCHED_WAIT, default off) | E (code, default off; bit-exact with the switch on) |
| 102 | serve.json kvnone_c4 switches on the twin, the replicated embedding and the drained-wait skip, and drops HSA_ALLOCATE_QUEUE_DEV_MEM | settings (serve.json) |
| 103 | serve.json kvnone_c6: 2 slots, stream-interval 40 with incremental streaming output, with the twin and the replicated embedding | settings (serve.json) |
| 104 | serve.json kvnone_c10: B200's c10 settings (3 slots, prefill every 128, swa-full-tokens-ratio 0.4, stream-interval 40) with collective swap, the twin, the replicated embedding and the drained-wait skip | settings (serve.json) |
