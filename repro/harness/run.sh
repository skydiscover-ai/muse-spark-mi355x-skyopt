#!/usr/bin/env bash
# Reproduce InferenceX's MI355X Muse Spark Open AgentX line on one 8x MI355X node, with InferenceX's own code.
# Config key musespark-fp4-mi355x-sglang-agentic-dflash at InferenceX a87a377ee. Every step lands in TIMELOG.md.
#   ./run.sh setup          clone and pin InferenceX, build the venv, download model, draft, and traces
#   ./run.sh point <conc>   serve and benchmark one concurrency (1 2 4 8 16 32 48 64)
#   ./run.sh all            every point, one after another
#   ./run.sh image <state>  the submission: the published image with a SkyOpt state's SGLang tree and serve.json
#   PUSHED=<dir> ./run.sh point|all   the same method on that image (dir from `image`; results in <dir>/points)
set -euo pipefail
D=$(cd "$(dirname "$0")" && pwd)
COMMIT=a87a377ee
CONCS=(1 2 4 8 16 32 48 64)
E2E=$D/InferenceX/inferencex-e2e
PY=$D/venv/bin/python
export HF_HOME=$D/hf HF_HUB_CACHE=$D/hf/hub HF_HUB_DISABLE_TELEMETRY=1
log() { echo "$(date -u +%FT%TZ) $*" | tee -a "$D/TIMELOG.md"; }

setup() {
  log "setup start"
  [ -d "$D/InferenceX" ] || git clone -q https://github.com/SemiAnalysisAI/InferenceX.git "$D/InferenceX"
  git -C "$D/InferenceX" fetch -q origin && git -C "$D/InferenceX" checkout -q "$COMMIT"
  git -C "$D/InferenceX" submodule update -q --init inferencex-e2e/utils/srt-slurm
  [ -x "$D/bin/uv" ] || { mkdir -p "$D/bin"; curl -sSL https://github.com/astral-sh/uv/releases/download/0.13.5/uv-x86_64-unknown-linux-gnu.tar.gz | tar -xz -C "$D/bin" --strip-components=1; }
  [ -x "$PY" ] || "$D/bin/uv" venv -q --python 3.12 "$D/venv"
  # the client env that served the records (venv-freeze.txt, Python 3.12.3), then the two editable InferenceX packages
  grep -v "^-e " "$D/venv-freeze.txt" > "$D/venv-freeze.noeditable.txt"
  VIRTUAL_ENV=$D/venv "$D/bin/uv" pip install -q -r "$D/venv-freeze.noeditable.txt"
  VIRTUAL_ENV=$D/venv "$D/bin/uv" pip install -q --no-deps -e "$E2E/utils/srt-slurm" -e "$E2E"
  # the exact revisions that served the records; refs/main is pinned too, since the server resolves the draft via "main"
  pin() { "$D/venv/bin/hf" download -q "$1" --revision "$2" --max-workers 16 ${3:+--repo-type $3}
          local kind=models; [ "${3:-}" = dataset ] && kind=datasets
          mkdir -p "$HF_HUB_CACHE/$kind--${1//\//--}/refs" && echo -n "$2" > "$HF_HUB_CACHE/$kind--${1//\//--}/refs/main"; }
  pin amd/Muse-Spark-Open-816B-A42B-Quark-MXFP4 c7bc74fd64371315a091bc15f9723882eead0dc1
  pin RadixArk/Muse-Spark-Open-DFlash2 46c90f412549c472941a68382d91a99e5e6372a0
  pin semianalysisai/cc-traces-weka-062126 23f152f6f0f9399a85901b89a6458def0ef16729 dataset
  log "setup done: InferenceX $(git -C "$D/InferenceX" rev-parse --short HEAD), image pull below"
  docker pull -q "$(. "$D/ci_env.sh"; echo "$IMAGE")" >/dev/null && log "image ready"
}

image() {
  local state=$1 out=$D/pushed/$(basename "$1") site tag
  tag=infx-musespark-pushed:$(cd "$state" && find sglang serve.json -type f ! -name '*.pyc' -print0 | sort -z | xargs -0 sha256sum | sha256sum | cut -c1-12)
  site=$(. "$D/ci_env.sh"; docker run --rm --workdir /tmp --entrypoint python3 "$IMAGE" -c 'import os, sglang; print(os.path.dirname(os.path.dirname(sglang.__file__)))')
  (. "$D/ci_env.sh"; printf 'FROM %s\nRUN rm -rf %s/sglang\nCOPY sglang %s/sglang\n' "$IMAGE" "$site" "$site") \
    | docker build -q -t "$tag" -f - "$state" >/dev/null
  mkdir -p "$out" && cp "$state/serve.json" "$out/serve.json" && echo "$tag" > "$out/IMAGE"
  log "image $tag from $state (sglang at $site/sglang)"
  echo "$out"
}

point() {
  local conc=$1 kv=none backend="" meta="" dram=0 name
  [ "$conc" -ge 16 ] && kv=dram backend=hicache meta='{"name": "hicache"}' dram=2549
  # c10-c28 without KV offload when the tree's serve.json has a kvnone_c<conc> entry (B300's own TP8 c8-c24 recipes use
  # KV_OFFLOADING none): agentic_kvn.yaml = agentic.yaml with those blocks in the c8 (kvnone) form, disclosed
  local k16=0; [ "$conc" -ge 10 ] && [ "$conc" -le 28 ] && [ -n "${PUSHED:-}" ] && grep -q "\"kvnone_c$conc\"" "$PUSHED/serve.json" && k16=1 kv=none backend="" meta="" dram=0
  name=musespark_tp8_conc${conc}_kv$([ "$kv" = none ] && echo none || echo dram-hicache)_spec-draft_model
  local plan=${PUSHED:-$D}/points/c$conc && rm -rf "$plan" && mkdir -p "$plan/result"
  cd "$E2E"
  . benchmarks/runtime_settings.sh
  . "$D/ci_env.sh"
  [ -z "${PUSHED:-}" ] || IMAGE=$(cat "$PUSHED/IMAGE")
  export CONC=$conc KV_OFFLOADING=$kv KV_OFFLOAD_BACKEND=$backend KV_OFFLOAD_BACKEND_METADATA=$meta TOTAL_CPU_DRAM_GB=$dram EXP_NAME=$name
  export RESULT_FILENAME_BASE="${EXP_NAME}_${PRECISION}_${FRAMEWORK}_tp${TP}-pp${PP_SIZE}-dcp${DCP_SIZE}-pcp${PCP_SIZE}-ep${EP_SIZE}-dpa${DP_ATTENTION}_disagg-${DISAGG}_spec-${SPEC_DECODING}_conc${CONC}_a1_$(hostname)"
  export RESULT_FILENAME=$("$PY" -m infx.results.result_filename)
  local recipe=agentic.yaml; [ "$conc" -gt 64 ] && recipe=agentic_hiconc.yaml  # c96/c128: the c64 block with CONC changed (agentic_hiconc.yaml), disclosed
  case "$conc" in 20|28|40|56) recipe=agentic_hiconc.yaml ;; esac  # extra HiCache points: the c32 block with CONC changed (agentic_hiconc.yaml), disclosed
  case "$conc" in 3|5|6|7|9) recipe=agentic_kvn.yaml ;; esac  # c3/c5/c6/c7/c9: the c4 block with CONC changed (agentic_kvn.yaml), disclosed
  [ "$k16" = 1 ] && recipe=agentic_kvn.yaml
  "$PY" -m infx.srt_slurm.single_node prepare "benchmarks/single_node/srt-slurm-recipes/musespark/sglang/mi355x-fp4-mtp/$recipe:override_tp8_c$conc" "$plan/args.bin" --fabric '{}'
  "$PY" "$D/render.py" "$plan" > "$plan/server_command.txt"
  local box=infx-musespark-c$conc
  "$PY" - "$plan" "$box" "$IMAGE" "$E2E" "$D/hf" "${PUSHED:-}" "$([ "$kv" = none ] && echo kvnone || echo hicache)" <<'PYEOF'
import json, subprocess, sys
plan, box, image, e2e, hf, pushed, shape = sys.argv[1:]
spec = json.load(open(f"{plan}/server.json"))
if pushed:  # the state's serve.json on top of InferenceX's own args, as the grade served it
    serve = json.load(open(f"{pushed}/serve.json"))
    argv = spec["argv"]
    conc = box.rsplit("-c", 1)[-1]  # per-concurrency entries ("hicache_c64") apply last, like InferenceX per-point recipes
    for part in (serve.get("all") or {}, serve.get(shape) or {}, serve.get(f"{shape}_c{conc}") or {}):
        for key, value in (part.get("args") or {}).items():
            flag = f"--{key}"
            if flag in argv:
                i = argv.index(flag)
                del argv[i : i + (2 if i + 1 < len(argv) and not argv[i + 1].startswith("--") else 1)]
            if value is True:
                argv.append(flag)
            elif value not in (None, False):
                argv += [flag, str(value)]
        spec["env"].update({k: str(v) for k, v in (part.get("env") or {}).items()})
    json.dump(spec, open(f"{plan}/server.json", "w"), indent=1)
env = [f"--env={k}={v}" for k, v in {**spec["env"], "HF_HOME": "/hf", "HF_HUB_CACHE": "/hf/hub"}.items()]
json.dump(["docker", "run", "-d", f"--name={box}", "--network=host", "--ipc=host", "--shm-size=32G",
           "--device=/dev/kfd", "--device=/dev/dri", "--group-add=video", "--cap-add=SYS_PTRACE",
           "--security-opt=seccomp=unconfined", f"--volume={hf}:/hf", f"--volume={e2e}:/infmax-workspace",
           "--workdir=/infmax-workspace", *env, image, *spec["argv"]], open(f"{plan}/docker_run.json", "w"), indent=1)
PYEOF
  # A HiCache server's GPU VM teardown runs 12-30 min after it exits (the kernel frees its page tables with an O(n)
  # sorted insert each), and a server started meanwhile spends that long in RCCL init. Wait it out: idle VRAM settles.
  until [ "$(cat /sys/class/drm/card*/device/mem_info_vram_used | sort -n | tail -1)" -lt $((4 << 30)) ]; do sleep 30; done
  # Disk guard: the bench client bootstraps a uv env under /tmp on the root fs; at 100% root it fails
  # with ENOSPC before the first request. Wait (with a log line every 10 min) until / has >= DISK_MIN_GB free.
  local dw0; dw0=$(date +%s)
  until [ "$(df --output=avail -BG / | tail -1 | tr -dc 0-9)" -ge "${DISK_MIN_GB:-20}" ]; do
    [ $(( ($(date +%s) - dw0) % 600 )) -lt 30 ] && log "c$conc root fs below ${DISK_MIN_GB:-20} GB free: waiting before the server start"
    sleep 30
  done
  # Warm-up race guard: a tokenizer worker whose warm-up request timed out ("read timeout=600") or that
  # logged "Initialization failed" fails the preregistered warm-up condition even when the gate held the bench, and a worker
  # that never fires up times the gate out. Either way the server is restarted once, before the bench starts; the first
  # attempt's log is kept as server_attempt1.log. The VRAM drain wait after a restart gives up after VRAMWAIT_S (2700 s).
  local attempt
  for attempt in 1 2; do
    docker rm -f "$box" >/dev/null 2>&1 || true
    log "c$conc server start"
    "$PY" -c 'import json, subprocess, sys; subprocess.run(json.load(open(sys.argv[1])), check=True, stdout=subprocess.DEVNULL)' "$plan/docker_run.json"
    trap "docker logs $box > $plan/server.log 2>&1; docker rm -f $box >/dev/null 2>&1 || true" RETURN
    # Env echo: the server container's effective environment (image ENV + --env), as process-level proof of
    # served-env claims (e.g. ROCM_QUICK_REDUCE_QUANTIZATION).
    docker inspect -f '{{json .Config.Env}}' "$box" > "$plan/container_env.json" 2>&1 || log "c$conc container env echo failed"
    until curl -sf "http://127.0.0.1:$PORT/health" >/dev/null; do
      docker inspect -f '{{.State.Running}}' "$box" | grep -q true || { log "c$conc server exited"; return 1; }
      sleep 10
    done
    log "c$conc server ready"
    # Warm-up gate: /health turns 200 as soon as ANY tokenizer worker is up, while another worker can still be
    # inside its server warm-up (one worker's warm-up request once ran 600 s into the benchmark window). Wait until EVERY
    # tokenizer worker has logged "The server is fired up and ready to roll!" (printed after its warm-up returns), up to WARMGATE_S.
    local want; want=$("$PY" -c 'import json,sys; a=json.load(open(sys.argv[1]))["argv"]; print(a[a.index("--tokenizer-worker-num")+1] if "--tokenizer-worker-num" in a else 1)' "$plan/server.json")
    local wg0; wg0=$(date +%s); local gate_timeout=0
    until [ "$(docker logs "$box" 2>&1 | grep -c 'The server is fired up and ready to roll!')" -ge "$want" ]; do
      docker inspect -f '{{.State.Running}}' "$box" | grep -q true || { log "c$conc server exited during warm-up gate"; return 1; }
      if [ $(( $(date +%s) - wg0 )) -ge "${WARMGATE_S:-1200}" ]; then
        log "c$conc warm-up gate TIMEOUT (fewer than $want workers fired up) on attempt $attempt"
        [ "$attempt" = 1 ] || return 1
        gate_timeout=1; break
      fi
      sleep 10
    done
    [ "$gate_timeout" = 1 ] || log "c$conc warm-up complete on all $want tokenizer workers"
    if [ "$attempt" = 1 ] && { [ "$gate_timeout" = 1 ] || docker logs "$box" 2>&1 | grep -qE 'read timeout=600|Initialization failed'; }; then
      log "c$conc warm-up race (gate timeout, or a warm-up read timeout / init failure before the bench): restarting the server once"
      docker logs "$box" > "$plan/server_attempt1.log" 2>&1
      docker rm -f "$box" >/dev/null 2>&1 || true
      local vw0; vw0=$(date +%s)
      until [ "$(cat /sys/class/drm/card*/device/mem_info_vram_used | sort -n | tail -1)" -lt $((4 << 30)) ]; do
        [ $(( $(date +%s) - vw0 )) -ge "${VRAMWAIT_S:-2700}" ] && { log "c$conc VRAM did not drain within ${VRAMWAIT_S:-2700} s after the restart: giving up"; return 1; }
        sleep 30
      done
      continue
    fi
    break
  done
  ( . "$plan/bench.env"; "$PY" -m infx.bench agentic ) > "$plan/bench.log" 2>&1 && log "c$conc benchmark done" || log "c$conc benchmark FAILED (see points/c$conc/bench.log)"
}

case ${1:-} in
  setup) setup ;;
  point) point "$2" ;;
  all) for c in "${CONCS[@]}"; do point "$c"; done ;;
  image) image "$2" ;;
  *) sed -n 2,8p "$0"; exit 1 ;;
esac
