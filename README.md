# Muse Spark Open on 8x MI355X, optimized by SkyOpt

[SkyOpt](https://github.com/skydiscover-ai/skydiscover)'s agents optimized SGLang to serve Muse Spark Open MXFP4 on one
8x AMD MI355X node. It is the same model at the same precision, measured with InferenceX's own AgentX benchmark, client
and recipe. These are the final results (Nov 7, 2026).

![Throughput per GPU and tokens per $1, against every system InferenceX publishes for this model on SGLang](plots/throughput_and_tco.png)

Blue stars are counted points, and the blue line joins those that no other counted point beats on both axes. Hollow
stars were measured but not counted, or were dominated by a counted point. The olive line is B300 and the red line is
AMD's own published MI355X result, from InferenceX's data as of 2026-11-06. Up and to the right is better.

## Results

Against 8x B300 (InferenceX's data of 2026-11-04), at the same speed per user:

- **Ahead at c18-c64,** by +4.7% (c18) to +14.0% (c64). A second run confirmed every win.
- **Level at c17, c20 and c72-c88,** between -1.8% and +2.4%.
- **Behind at c4-c16,** from -4.6% (c16) to about -33% (c5-c10). With one or two requests in flight, B300 is about 5%
  faster per user, most likely because it reduces inside its NVLink switch and overlaps its kernel launches. Every
  exact lever we could build was measured, and none closes the gap ([docs/low-concurrency.md](docs/low-concurrency.md)).

A point counts as a win only above +4.15%, about twice the run-to-run noise.

- **Per dollar** (InferenceX's TCO view, $1.50 per MI355X-hour vs $2.26 per B300-hour): ahead of B300 at every headline point,
  by +13% (c4) to +84% (c40).
- **Against AMD's published MI355X result:** +51% to +134% throughput per GPU at the same speed per user.
- **Same concurrency, the rival's own settings:** at c10, with B200's c10 settings, both runs beat B200 and GB300
  Dynamo on throughput and on speed per user. At c1, with B300's c1 settings, it has 2.7-4.4% more throughput than
  B300, B200 and AMD but is 3-6% slower per user.
- **Accuracy:** GSM8K 0.99, equal to the unmodified seed image (`muse-spark-open-1020`).

[RESULTS.md](RESULTS.md) lists every measured point, with its waiting time, request count and the part it reproduces at.

## What changed

SkyOpt's agents rewrote SGLang's hot paths for this model on MI355X:

- the MoE front and tail, sharded across the 8 GPUs, with an FP32-exact router;
- length-balanced verify attention;
- a fused accept-and-commit step for speculative decoding;
- expert placement with hot-expert replicas;
- HiCache fixes;
- server settings per concurrency.

Nothing is quantized or re-quantized. Every change is bit-exact, only reorders a sum at equal or higher precision, or
computes at equal or higher precision with an error bound. The change is 103 parts in 13 areas:
[final/CHANGES.md](final/CHANGES.md) describes each area and [final/parts/PARTS.md](final/parts/PARTS.md) classifies
every part. The parts apply to the SGLang inside `lmsysorg/sglang-rocm:muse-spark-open-1020`, not to a public SGLang
commit.

## Caveats

- **Self-measured.** Every point is one 60-minute run in a fresh container on our own nodes, with InferenceX's code,
  image, client and checks. InferenceX has not re-run these.
- **Not submittable yet.** This is a patched SGLang. To count on InferenceX, the changes would have to be upstreamed to
  SGLang and AITER and ship in an `lmsysorg` image.
- **Stream-interval 40.** The c4-c18 headline points (marked † in RESULTS.md) stream tokens in chunks of 40, as B300's
  own recipe does at c4-c16. It is not a decode speedup: InferenceX's client counts the tokens before the first chunk
  as waiting time. It is disclosed on every row. At c17 and c18, where B300's line falls between its c16 and c20 points,
  the estimated gaps without it are about -1.8% (c18) and -5.7% to -7.3% (c17).
- **Waiting-time rule.** A point counts only if its TTFT p95 is within 1.5x B300's p95 at the same speed per user. This
  rule is ours, not InferenceX's. One c48 point, counted under the earlier B300 data, is now over the limit; it is kept
  and disclosed.

[DISCLOSURES.md](DISCLOSURES.md) lists every caveat.

## Reproduce

You need 8x MI355X, Docker and a ROCm 7.2 host driver. From the repository root:

```
mkdir work && cd work && cp ../repro/harness/* . && ./run.sh setup
cp ../repro/recipes/*.yaml InferenceX/inferencex-e2e/benchmarks/single_node/srt-slurm-recipes/musespark/sglang/mi355x-fp4-mtp/
../repro/run_point.sh v6r3pr79c18m5p128si40iso-7d61ea41   # any run whose "Reproduces at" entry names a part
```

`run_point.sh` rebuilds the run's SGLang tree from the image and `final/parts/`, checks it against
`final/parts/SGLANG_TREES.tsv`, serves it with the run's own `serve.json`, and measures one hour. The full steps are in
[repro/SETUP_AND_RUN.md](repro/SETUP_AND_RUN.md).

## Data

- [results/](results/): each run's InferenceX result JSON and `serve.json`, indexed in `results/points.json`.
- [plots/](plots/): the plots, their tables, the InferenceX data they use, and `draw.sh`, which redraws them.
- The [release](https://github.com/skydiscover-ai/muse-spark-mi355x-skyopt/releases/tag/musespark-mi355x-final) has
  `musespark-mi355x-skyopt-logs.zip`, the raw logs of all 91 runs (server and client logs, per-request records, AIPerf
  summaries), and `musespark-mi355x-skyopt-final.zip`, this repository plus the full applied SGLang tree.

## License

Apache-2.0 ([LICENSE](LICENSE)). The SGLang changes are derived from SGLang, also Apache-2.0 ([NOTICE](NOTICE)).
