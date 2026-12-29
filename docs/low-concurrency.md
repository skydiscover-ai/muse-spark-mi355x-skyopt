# Why c4-c10 trail B300, from first principles

**Status on Nov 7.** With B300's own settings, this build trails B300 at the fastest-per-user end:
- c16: -4.6% to -5.5%
- c10: -32.9% (mean of two runs; with B200's c10 settings both runs beat B200 and GB300 Dynamo at c10)
- c7: -33.1% (mean of two runs; -35.1% without the stack)
- c6: -30.9% (mean of two runs)
- c5: -31.8% (mean of two runs)
- c4: -22.3% (mean of two runs)

It is ahead from c18 to c64 and level at c17, c20 and c72-c88. This page explains the gap and lists every lever measured against it. The measurements are SkyOpt's records from Nov 5. Single-GPU numbers come from an MI350X (gfx950) sandbox, where ratios of 10% or more carry over to MI355X; the stamped step profile was taken on MI355X.

## 1. What the score measures at low concurrency

- **Throughput is set by the trace.** In AgentX the number of requests a client sends in the hour is set by the trace replay, not by the server. At c16, B300 completed 2,558 requests and this build 2,574. So throughput per GPU barely moves, and speed per user (interactivity) is the whole gap.
- **Speed per user is step time over acceptance.** Per-token time is one decode step divided by the accepted tokens per step. InferenceX fixes that at 4.05 for 7 draft tokens, its largest tabulated draft length, so a longer draft is not a lever. Step time is the only lever.
- **B300's curve is steep here.** It runs from 13,795 at 458.7 (c16) to 6,224 at 518.1 (c7). A few percent of speed per user is therefore worth tens of percent on the gap:
  - Our c7 matches B300's throughput (6,388 vs 6,224) but is 5.8% slower per user (489.8 vs 518.1), which reads as -35%.

## 2. Where one decode step goes (one request in flight, 8.3 ms)

The stamped profile on the head code (parts 73-95):

| Bucket | ms per step |
|---|---|
| MoE layers | 4.44 (experts 1.86, tail 1.66, front 0.92) |
| Dense GEMMs | 1.07 |
| Tensor-parallel all-reduce, 74 calls | 0.70 |
| Verify attention | 0.75 at one request, 1.33 at four |
| Draft model | 0.49 |
| Layer boundaries | 0.33 |
| Sampler | 0.13 |

- **What a step is made of:** every one of the 62 layers waits on about four GPU-to-GPU exchanges (attention all-reduce, MoE front, MoE combine, MoE tail) and about a dozen kernel launches. Reading weights is the smaller part.
- **Bandwidth is not the gap.** Both chips have about 8 TB/s of HBM bandwidth, so the byte floors are equal.

## 3. What the gap is made of

**The exchange (measured).** A one-shot exchange of 64 KB across the 8 GPUs costs 6.6 µs on MI355X's direct GPU-to-GPU links (xGMI mesh):

| Component | µs |
|---|---|
| Graph launch | 1.86 |
| Two signalling rounds (one-way link latency is 0.57-0.68) | 2 x 1.33 |
| Pulling 7 x 64 KB from the peers | 1.87 |
| Reduce | 0.19 |

Changing the memory type or poll kind moves it by at most 0.1 µs. Only 0.8-1.6 µs per exchange is removable in software, worth at most about 0.35 ms per step even if all of it went.

**Where B300's edge comes from (not measured):**
- Its NVLink switch reduces inside the switch (NVLS multimem), in about 2-3 µs per exchange.
- Its programmatic dependent launch overlaps each kernel's start with the previous one's end.
- With about 248 exchanges per step, those two account for the 5-6% per-user gap at one or two requests in flight that remains after matching B300's settings.

## 4. Every lever measured against it

| Lever | Idea | Result | Status |
|---|---|---|---|
| Persistent one-kernel MoE | Route, gate/up and down in one launch, removing ~15 µs/layer of non-streaming time | Synthetic bound 9.25 µs/layer after fixing a false-sharing bug in the sync counters. The real build was bit-exact but **7.6 µs/layer slower**: memset node +2.2, fused gate/up +2.0, down loses its pipelining +3.4. Its deep prefetch does not fit in each CU's registers and LDS | closed |
| Two-batch overlap | Run two half-batches at once so one waits while the other computes | Two requests in one batch already cost only 1.19x one request. A deadlock-free overlapped pair costs 1.25-1.29x the batch. The MoE kernels hold one block per CU, so two cannot co-reside | closed |
| Staging weights in the 256 MB on-chip cache (MALL) | Preload the next layer's dense weights while exchanges wait | Ideal bound 4.85 µs/layer at one request (3.5%), 1.5% at two. In the real chain, -1.1 µs/layer | closed (below the 4% bar) |
| Overlapping prefill with decode | Running requests verify inside prefill chunks (upstream SGLang has this form only for DSPARK, PR #41893, open) | True stall at c8 is 3.2-5.5% of decode time. Priced +0.3 to +1.0%, a 5-10 day build | closed |
| Faster all-reduce (payload-as-signal) | Remove one signalling round | Correct, but 4.3-5.9 µs slower than AITER's 2-stage: uncached mailbox stores and polls cost more than the round saved | closed |
| Expert tensor parallelism | Split experts instead of placing them | Muse's per-route norm needs an extra all-reduce of every route row | closed |
| Draft length | More draft tokens per step | InferenceX's acceptance table stops at 7 drafts (4.05) | not available |
| Streaming setting | B300's stream-interval 40 | Matched: +8.6% at c16-c20, +4.5% at c4 in a same-cell A/B (a measurement convention, disclosed); c4 went from -46.5% to -22.6% | in this build |
| Running-request caps and spacing | B300's caps (c4 1 slot, c7 2, c16 3) and prefill spacing | Matched at c16 and c7. c4 at one slot fails the waiting-time rule (TTFT p95 9.8 s). A grid over c4-c12 found nothing within -1% at interactivity 480-520. c5 and c6 at 2 slots with stream-interval 40 + ISO moved c5 from -42.5% to -31.8% (mean of two runs) and c6 from -52% to -33.7% | in this build |
| Exact low-concurrency code | Twin a16w16 tiles at 8-32 rows, replicated embedding (no vocab all-reduce), skipping a drained-stream wait | Bit-exact gate passed; the decode step did not change (8.30 ms with one request, 10.08 ms with two) | in this build, on in the cells that use it; no lever credit |
| Nov 7 kill tests | Next-layer weight prefetch under the cross-GPU wait; slimmer one-kernel MoE; fused split-KV merge; one graph with parallel branches; early dispatch; draft qk-norm fusion; skipping per-step invariant work | Prefetch -0.05 µs/layer (noise); slim MoE +31 µs/layer; merge +7.4 µs/layer; branches +126-143 µs/step; early dispatch is a no-op on gfx950 (flags +4.9 µs/edge); draft fusion inside noise; invariant skip -25..-34 µs/step | closed (the last one parked, under the bar for a part) |
| AMD's monokernel | AMD's persistent per-layer kernel from its own image | 0.15-0.3 ms faster at one request, ~1 ms slower at two; four built-in lower-precision steps (bf16 roundings, 16-bit router weight, routing key that can flip near-tied experts) | excluded on precision |
| Queue memory placement | `HSA_ALLOCATE_QUEUE_DEV_MEM=1` | 0.10 µs per kernel in a microbenchmark; served A/B at c4 null (-0.6% throughput, +0.04% speed per user) | closed |

## 5. What would close it

- **A faster exchange primitive.** That means switch-side reduction or a lower-latency link. It is a hardware or system-level change, not a software one.
- **Or fewer exchanges per layer.** Removing one means replicating the pooler or unpooler weights (80 / 67 MB per layer). That costs more extra reading than the exchange it saves at one request.
- **What is still open:** the remaining exact levers are each worth under 1%. The settings range where our curve meets B300's line is now filled: c17 at 5 and 4 slots measured -0.7% and +1.6%, so the curve is at or above B300 up to interactivity ~435.
