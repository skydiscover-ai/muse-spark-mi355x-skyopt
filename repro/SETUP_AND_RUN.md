# Reproducing a point on 8x MI355X

This rebuilds any measured point's SGLang tree from AMD's published image plus `final/parts/`, checks it, and reruns it with InferenceX's own harness.

## What you need

- An 8x MI355X host with Docker, `git`, `python3` and `curl`, and a ROCm 7.2 host driver.
- About 2.6 TB of free host RAM for the host-cache (HiCache) points, c32 and above (`TOTAL_CPU_DRAM_GB=2549`).
- About 0.5 TB of free disk for the weights, the draft model and the traces.
- Your own Hugging Face login if a download asks for one. No credentials are stored here.

## What is pinned

`run.sh setup` pins everything that served the points:
- InferenceX `a87a377ee` ([`INFERENCEX_COMMIT`](INFERENCEX_COMMIT)) and its srt-slurm submodule;
- uv 0.13.5 and the client env in `harness/venv-freeze.txt` (Python 3.12.3);
- the model `amd/Muse-Spark-Open-816B-A42B-Quark-MXFP4` at `c7bc74fd`;
- the draft model `RadixArk/Muse-Spark-Open-DFlash2` at `46c90f41`;
- the traces `semianalysisai/cc-traces-weka-062126` at `23f152f6`;
- the image `lmsysorg/sglang-rocm:muse-spark-open-1020@sha256:7343002d...` ([`harness/ci_env.sh`](harness/ci_env.sh)).

## Steps

1. **Set up.** Make a working directory, copy `harness/*` into it, and run `./run.sh setup` there.
2. **Add our recipes.** Copy `recipes/agentic_kvn.yaml` and `recipes/agentic_hiconc.yaml` into `InferenceX/inferencex-e2e/benchmarks/single_node/srt-slurm-recipes/musespark/sglang/mi355x-fp4-mtp/`.
   - Each block in them is one of InferenceX's MI355X blocks with only `CONC` changed. That gives the concurrencies InferenceX does not list: c3, c5-c7, c9, c15, c17-c20, c22, c28, c40, c56, c72, c80, c88.
   - `agentic_kvn.yaml` also holds InferenceX's c4 no-offload block, used for c10-c28 when the point's `serve.json` has a `kvnone_c<conc>` cell. B300's own TP8 c4-c24 recipes also run without KV offload.
3. **Run a point.** From the working directory, run `<this repo>/repro/run_point.sh <run>`, where `<run>` is a directory under `results/points/` whose "Reproduces at" entry in `RESULTS.md` names a part, for example `v6r3pr79c18m5p128si40iso-7d61ea41`. It:
   - looks up the run in `results/points.json` and takes the first part it reproduces at;
   - rebuilds that part's tree with `make_state.sh`: the image's SGLang plus `final/parts/` through that part, checked against `final/parts/SGLANG_TREES.tsv`. It aborts on any mismatch;
   - copies in the run's own `serve.json`;
   - builds the serving image (`run.sh image`), runs the 1-hour AgentX point (`run.sh point`), and prints the gap to B300 (`gap_readout.py`).
     `gap_readout.py` scores against InferenceX's 2026-10-28 B300 data, the "vs B300 (2026-10-28)" column of `RESULTS.md`; the headline
     gaps against the 2026-11-04 data come from `plots/plot_side_by_side.py` (`plots/draw.sh`, `plots/tables.txt`).

   Each point needs the 8 GPUs to itself for about 80 minutes. `run.sh` waits until every GPU has less than 4 GiB of VRAM in use and the root file system has at least 20 GB free before it starts the server. If a tokenizer worker's warm-up times out or fails, it restarts the server once, before the measured hour, and keeps the first attempt's log as `server_attempt1.log`.
4. **Optional:** start `./hang_guard.sh` in the background first. It voids a point that hangs during its measured hour within about 3 minutes.

## Building the latest tree without running

`repro/make_state.sh <out dir>` builds the latest tree (part 104) with `final/serve.json`. `repro/make_state.sh <out dir> <part> <serve.json>` builds any part with any cell set. No GPU is needed, but Docker must be able to pull the image.

## How run.sh picks the recipe

- **c4 and c8:** InferenceX's `agentic.yaml`, no KV offload.
- **c3, c5-c7 and c9:** `agentic_kvn.yaml`.
- **c10-c28:** `agentic_kvn.yaml` when the run's `serve.json` has a `kvnone_c<conc>` cell. Otherwise `agentic.yaml`, or `agentic_hiconc.yaml` for c20, c28, c40 and c56.
- **Above c64:** `agentic_hiconc.yaml`, the c64 block with `CONC` changed.
- **Point settings:** the run's `serve.json` is applied on top of InferenceX's server arguments, in this order: `all`, then the mode (`kvnone` or `hicache`), then the concurrency cell (`<mode>_c<conc>`).
