"""Server argv and env, and the AgentX client env, for one point InferenceX bound with its own code."""

import json
import os
import sys
from pathlib import Path

import yaml
from huggingface_hub import snapshot_download
from infx.srt_slurm.synthetic_acceptance import build_overrides
from srtctl.backends.sglang import _config_to_cli_args

plan = Path(sys.argv[1])
recipe = yaml.safe_load((plan / "recipe.yaml").read_text())
runtime = (plan / "args.bin").read_bytes().decode().split("\0")[:-1][2:]
role = recipe["roles"]["agg"]
args = dict(role["args"])
server_env = {k: str(v) for k, v in (role.get("env") or {}).items()}
overrides = build_overrides(recipe, "sglang", os.environ)
for op, path in zip(overrides[::2], overrides[1::2]):
    key, _, value = path.partition("=")
    if op == "--set" and key.startswith("roles.agg.env."):
        server_env[key.removeprefix("roles.agg.env.")] = json.loads(value)
for key in ("model-path", "model_path", "nccl-port", "nccl_port"):
    args.pop(key, None)
served = args.pop("served-model-name")
model = recipe["model"]["path"].removeprefix("hf:")
snapshot = snapshot_download(model, local_files_only=True).replace(os.environ["HF_HOME"], "/hf")
argv = ["python3", "-m", "sglang.launch_server", "--model-path", snapshot,
        "--served-model-name", served, "--host", "0.0.0.0", "--port", os.environ["PORT"],
        *_config_to_cli_args(args)]  # fmt: skip

bench_env = {k: str(v) for k, v in recipe["benchmark"]["env"].items()}
for op, path in zip(runtime[::2], runtime[1::2]):
    key, _, value = path.partition("=")
    if op == "--set" and key.startswith("benchmark.env."):
        bench_env[key.removeprefix("benchmark.env.")] = json.loads(value)
port = os.environ["PORT"]
bench_env.update(
    RESULT_DIR=str(plan / "result"),
    AGENTIC_OUTPUT_DIR=str(plan),
    AIPERF_SERVER_URL=f"http://127.0.0.1:{port}",
    AIPERF_SERVER_METRICS_URLS=f"http://127.0.0.1:{port}/metrics",
)
(plan / "server.json").write_text(json.dumps({"argv": argv, "env": server_env}, indent=1))
(plan / "bench.env").write_text("".join(f"export {k}={json.dumps(v)}\n" for k, v in bench_env.items()))
print(" ".join(argv))
print({k: v for k, v in server_env.items() if k.startswith("SGLANG_SIMULATE")})
