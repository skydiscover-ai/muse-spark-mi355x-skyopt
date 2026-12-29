# What changed

The change from the seed (the SGLang inside `lmsysorg/sglang-rocm:muse-spark-open-1020`) to the final tree, in 13 areas.
Every changed file belongs to exactly one area. Areas 01-12 give the tree of part 86; area 13 adds the default-off
low-concurrency code (parts 96-98 and 101); [`serve.json`](serve.json) holds every cell (part 104). Each area lists the
parts that built it; [`parts/PARTS.md`](parts/PARTS.md) gives their precision classes.

## 01. Serving glue: launch, scheduler, tokenizer, warmup, Triton fast launch, ROCm scoping, stream-event fix

Launch and serving plumbing for Muse Spark on ROCm: the Triton fast-launch path, warm-up of extend shapes, request broadcast over shared memory, parallel prompt encode and a tokenizer pool, one-time proof-line logging, every Muse Spark path scoped to ROCm + Muse Spark (CUDA and other models unchanged), uint8 init for dummy loads, and dropping unconsumed stream-event records (part 62).

- **Class:** E (host and scheduling)
- **Size:** 28 files, +1,531 / -19
- **Built by parts:** 01, 13, 14, 20, 62

<details><summary>Files</summary>

- `.gitignore`
- `sglang/kernels/triton_fast_launch.py`
- `sglang/srt/arg_groups/muse_spark_hook.py`
- `sglang/srt/entrypoints/http_server.py`
- `sglang/srt/entrypoints/openai/parallel_prompt_encode.py`
- `sglang/srt/entrypoints/openai/serving_chat.py`
- `sglang/srt/entrypoints/warmup.py`
- `sglang/srt/managers/overlap_utils.py`
- `sglang/srt/managers/scheduler.py`
- `sglang/srt/managers/scheduler_components/request_receiver.py`
- `sglang/srt/managers/tokenizer_manager.py`
- `sglang/srt/mem_cache/pool_host/base.py`
- `sglang/srt/mem_cache/pool_host/common.py`
- `sglang/srt/mem_cache/storage/nixl/hicache_nixl.py`
- `sglang/srt/model_executor/runner_utils/shared_read_event.py`
- `sglang/srt/model_loader/weight_utils.py`
- `sglang/srt/utils/active_log.py`
- `sglang/srt/utils/muse_spark_gate.py`
- `sglang/srt/utils/weight_checker.py`
- `test/registered/kernels/ops/muse_spark/test_triton_fast_launch.py`
- `test/registered/misc/test_muse_spark_rocm_scope.py`
- `test/registered/misc/test_no_internal_refs.py`
- `test/registered/scheduler/test_extend_shape_warmup.py`
- `test/registered/scheduler/test_no_token_admission_stops_pass.py`
- `test/registered/scheduler/test_request_broadcast_shm.py`
- `test/registered/scheduler/test_scheduler_env_inherit.py`
- `test/registered/tokenizer/test_parallel_prompt_encode.py`
- `test/registered/tokenizer/test_tokenizer_env_defaults.py`

</details>

## 02. Collectives: integer all-gathers, registered-pool AR, Ulysses all-to-all

Integer all-gathers on AITER's custom all-gather (BF16 words moved bit-exactly), the registered input pool split and its ownership checks, and a custom Ulysses all-to-all through the AITER pool (part 54).

- **Class:** E
- **Size:** 7 files, +989 / -0
- **Built by parts:** 02, 14, 16, 20, 54

<details><summary>Files</summary>

- `sglang/kernels/jit/csrc/muse_spark/ulysses_a2a_hip.cuh`
- `sglang/kernels/ops/muse_spark/ulysses_a2a.py`
- `sglang/srt/distributed/device_communicators/aiter_pool_layout.py`
- `test/registered/kernels/ops/communication/test_aiter_registered_input.py`
- `test/registered/kernels/ops/communication/test_aiter_registered_input_tp8.py`
- `test/registered/kernels/ops/communication/test_crossrank_invariants.py`
- `test/registered/kernels/ops/muse_spark/test_int_custom_allgather_multi_gpu.py`

</details>

## 03. GEMM: per-width picks, FP32-exact router, split-K and small-M tiles, fused-op autotune

Per-width GEMM library picks from a measured table, the FP32-exact three-term BF16 router GEMM and its 257-row path (part 58), the qkv split-K block size (part 29), tiled small-M split-K for the draft conv projection, a16w16 draft tiles at decode widths (part 64), exact and R verify-head GEMM picks (parts 56 and 60), and an MI355X autotune rule for fused Triton ops (part 59).

- **Class:** E, R, R+
- **Size:** 20 files, +2,828 / -12
- **Built by parts:** 01, 03, 14, 19, 20, 29, 55, 56, 58, 59, 64, 67

<details><summary>Files</summary>

- `sglang/kernels/ops/gemm/bf16_splitk_gemm.py`
- `sglang/kernels/ops/gemm/bf16_tiled_small_m_gemm.py`
- `sglang/kernels/ops/gemm/configs/README_verify_width_gemm.md`
- `sglang/kernels/ops/gemm/configs/verify_width_gemm,device_name=AMD_Instinct_MI355X.json`
- `sglang/kernels/ops/gemm/resolved_a16w16.py`
- `sglang/kernels/ops/gemm/router_gemm_bf16x3.py`
- `sglang/kernels/ops/gemm/router_gemm_fp32.py`
- `sglang/kernels/ops/gemm/verify_width_gemm.py`
- `sglang/kernels/ops/gemm/width_triton_gemm.py`
- `sglang/kernels/ops/muse_spark/fused_op_tuning.py`
- `sglang/srt/autotune_configs/fused_triton_ops/AMD_Instinct_MI355X.json`
- `sglang/srt/layers/quantization/unquant.py`
- `sglang/srt/rocm_muse_spark/fused_op_tuning.py`
- `test/registered/kernels/benchmark/muse_spark/bench_muse_draft_mlp_gemm.py`
- `test/registered/kernels/benchmark/muse_spark/bench_router_gemm_bf16x3.py`
- `test/registered/kernels/benchmark/muse_spark/bench_verify_width_gemm.py`
- `test/registered/kernels/ops/muse_spark/test_gemm_dispatch_replay.py`
- `test/registered/kernels/ops/muse_spark/test_muse_draft_mlp_dispatch.py`
- `test/registered/kernels/ops/muse_spark/test_router_gemm_bf16x3.py`
- `test/registered/kernels/ops/muse_spark/test_verify_width_gemm.py`

</details>

## 04. Attention: verify and extend kernels, stream-K extend, fused QK-norm/RoPE/FP8 KV store

Verify attention (length-balanced split-KV, split counts, mask-free tiles, the one-request full-layer split (part 31), the sliding-window verify launch config), extend attention (sliding-window Triton, full-layer FP8 HIP, short extends through AITER's unified 3D kernel (part 30), stream-K extend (part 35)), and the fused QK-norm / RoPE / FP8 KV store, with their tests.

- **Class:** E, R, R+
- **Size:** 40 files, +5,720 / -106
- **Built by parts:** 01, 04, 05, 14, 17, 18, 20, 28, 29, 30, 31, 35, 52, 61, 66, 68

<details><summary>Files</summary>

- `sglang/kernels/jit/csrc/muse_spark/extend_attention.cuh`
- `sglang/kernels/jit/csrc/muse_spark/extend_attention_sk.cuh`
- `sglang/kernels/jit/csrc/muse_spark/verify_attention.cuh`
- `sglang/kernels/ops/attention/extend_attention.py`
- `sglang/kernels/ops/attention/fp8_q_quant.py`
- `sglang/kernels/ops/attention/gqa_verify_splitkv_2kv.py`
- `sglang/kernels/ops/attention/metadata.py`
- `sglang/kernels/ops/attention/muse_extend_unified.py`
- `sglang/kernels/ops/attention/qk_norm_rope_cache.py`
- `sglang/kernels/ops/attention/swa_verify_splitkv.py`
- `sglang/kernels/ops/attention/verify_mla.py`
- `sglang/kernels/ops/attention/verify_splitkv.py`
- `sglang/kernels/ops/kvcache/cache_move.py`
- `sglang/kernels/ops/muse_spark/extend_attention.py`
- `sglang/kernels/ops/muse_spark/verify_attention.py`
- `sglang/srt/layers/attention/swa_write_targets.py`
- `sglang/srt/rocm_muse_spark/attention_kv_write.py`
- `sglang/srt/rocm_muse_spark/fused_norm_gate.py`
- `sglang/srt/rocm_muse_spark/fused_norm_residual.py`
- `sglang/srt/rocm_muse_spark/muse_qk_norm.py`
- `test/registered/kernels/benchmark/muse_spark/bench_dflash_draft_attention.py`
- `test/registered/kernels/benchmark/muse_spark/bench_muse_extend_attention.py`
- `test/registered/kernels/benchmark/muse_spark/bench_muse_verify_attention.py`
- `test/registered/kernels/benchmark/muse_spark/bench_prefix_valid_fp8_commit.py`
- `test/registered/kernels/benchmark/muse_spark/bench_target_verify_metadata.py`
- `test/registered/kernels/ops/attention/test_gqa_verify_bn_guard.py`
- `test/registered/kernels/ops/muse_spark/test_aiter_swa_refill.py`
- `test/registered/kernels/ops/muse_spark/test_extend_attention_strided_kv.py`
- `test/registered/kernels/ops/muse_spark/test_muse_extend_attention.py`
- `test/registered/kernels/ops/muse_spark/test_muse_extend_qk_norm_rope_cache.py`
- `test/registered/kernels/ops/muse_spark/test_muse_extend_unified_precision.py`
- `test/registered/kernels/ops/muse_spark/test_muse_fp8_q_quant.py`
- `test/registered/kernels/ops/muse_spark/test_muse_verify_attention.py`
- `test/registered/kernels/ops/muse_spark/test_prefix_valid_fp8_noscale.py`
- `test/registered/kernels/ops/muse_spark/test_target_verify_metadata.py`
- `test/registered/kernels/ops/muse_spark/test_verify_partials_buffer_checks.py`
- `test/registered/kernels/ops/muse_spark/test_verify_reads_window_only.py`
- `test/registered/mem_cache/test_fp8_prefix_valid_targets_invalidation.py`
- `test/registered/mem_cache/test_set_kv_buffer_fused_fp8_vs_stock.py`
- `test/registered/spec/dflash/test_unified_verify_no_host_seq_lens.py`

</details>

## 05. DFlash: exact sparse verify, selector, commit, draft graphs, lm_head-tail selection

DFlash speculative decoding: exact sparse verify and its selector keyed on temperature-scaled logits, the fused commit, draft graphs and conv paths, HIP lm_head-tail selection with a load-time byte-identity check (parts 33 and 53), and packed aux-hidden captures (part 57).

- **Class:** E, R
- **Size:** 38 files, +4,595 / -26
- **Built by parts:** 01, 05, 14, 15, 17, 18, 20, 26, 33, 53, 57, 62

<details><summary>Files</summary>

- `sglang/kernels/jit/csrc/muse_spark/lm_head_select.cuh`
- `sglang/kernels/ops/attention/dflash_block_splitkv.py`
- `sglang/kernels/ops/speculative/cache_locs.py`
- `sglang/kernels/ops/speculative/dflash.py`
- `sglang/kernels/ops/speculative/dflash_conv_norm.py`
- `sglang/kernels/ops/speculative/dflash_conv_prepare.py`
- `sglang/kernels/ops/speculative/dflash_sparse_front.py`
- `sglang/kernels/ops/speculative/dflash_sparse_prep.py`
- `sglang/kernels/ops/speculative/fused_kv_materialize.py`
- `sglang/kernels/ops/speculative/lm_head_select.py`
- `sglang/kernels/ops/speculative/sparse_verify_select.py`
- `sglang/srt/layers/aux_hidden_states.py`
- `sglang/srt/model_executor/cuda_graph_buffer_registry.py`
- `sglang/srt/model_executor/replay_inputs.py`
- `sglang/srt/model_executor/runner/decode_cuda_graph_runner.py`
- `test/registered/kernels/benchmark/muse_spark/bench_compact_draft_lens.py`
- `test/registered/kernels/benchmark/muse_spark/bench_dflash_conv_norm.py`
- `test/registered/kernels/ops/muse_spark/test_compact_draft_lens.py`
- `test/registered/kernels/ops/muse_spark/test_dflash_candidate_merge.py`
- `test/registered/kernels/ops/muse_spark/test_dflash_commit_accept.py`
- `test/registered/kernels/ops/muse_spark/test_dflash_conv_norm.py`
- `test/registered/kernels/ops/muse_spark/test_dflash_ctx_proj_split_precision.py`
- `test/registered/kernels/ops/muse_spark/test_dflash_deferred_topk_gate.py`
- `test/registered/kernels/ops/muse_spark/test_dflash_deferred_topk_multi_gpu.py`
- `test/registered/kernels/ops/muse_spark/test_dflash_sparse_front.py`
- `test/registered/kernels/ops/muse_spark/test_dflash_splitkv_bs128_precision.py`
- `test/registered/kernels/ops/muse_spark/test_fused_kv_store_fp8.py`
- `test/registered/kernels/ops/muse_spark/test_muse_aux_packer.py`
- `test/registered/spec/dflash/test_decode_replay_inputs.py`
- `test/registered/spec/dflash/test_dflash_append_graph_replay.py`
- `test/registered/spec/dflash/test_dflash_async_h2d.py`
- `test/registered/spec/dflash/test_dflash_commit_accept_seed.py`
- `test/registered/spec/dflash/test_dflash_conv_prepare_bitwise.py`
- `test/registered/spec/dflash/test_dflash_greedy_deferred_argmax.py`
- `test/registered/spec/dflash/test_sparse_verify_class_doc.py`
- `test/registered/spec/dflash/test_sparse_verify_exact.py`
- `test/registered/spec/dflash/test_sparse_verify_log_once.py`
- `test/registered/spec/dflash/test_sparse_verify_temps_keying.py`

</details>

## 06. MoE: front and tail sharded across 8 GPUs, compact and native MXFP4 experts, route_a4

The MoE front and tail sharded across the 8 GPUs (moe_shard, from 8 rows; HIP logit reduce and tail kernel, part 32), compact verify experts and native MXFP4 prefill experts (the seed's own requantization recipe), route_a4 v2 (part 34), and the sequence-parallel prefill MoE glue.

- **Class:** E, R
- **Size:** 40 files, +7,967 / -197
- **Built by parts:** 01, 06, 07, 16, 20, 21, 32, 34, 54

<details><summary>Files</summary>

- `sglang/kernels/jit/csrc/muse_spark/moe_shard_hip.cuh`
- `sglang/kernels/jit/csrc/muse_spark/mxfp4_a4_grouped.cuh`
- `sglang/kernels/jit/csrc/muse_spark/mxfp4_compact_a4.cuh`
- `sglang/kernels/jit/csrc/muse_spark/route_a4.cuh`
- `sglang/kernels/ops/moe/__init__.py`
- `sglang/kernels/ops/moe/mxfp4_a4_grouped.py`
- `sglang/kernels/ops/moe/mxfp4_compact_a4_moe.py`
- `sglang/kernels/ops/moe/mxfp4_quant_align.py`
- `sglang/kernels/ops/moe/router_pooler_topk.py`
- `sglang/kernels/ops/muse_spark/moe_shard.py`
- `sglang/kernels/ops/muse_spark/sp_pack.py`
- `sglang/kernels/ops/quantization/mxfp4_quant_rows.py`
- `sglang/srt/rocm_muse_spark/fused_muse_spark_routing.py`
- `sglang/srt/rocm_muse_spark/sequence_parallel.py`
- `test/registered/kernels/benchmark/muse_spark/bench_muse_moe_shard.py`
- `test/registered/kernels/ops/muse_spark/a4_requant_shim.cuh`
- `test/registered/kernels/ops/muse_spark/moe_shard_hip_test.cuh`
- `test/registered/kernels/ops/muse_spark/test_a4_hip_jit_loader.py`
- `test/registered/kernels/ops/muse_spark/test_muse_a4_requant_seed.py`
- `test/registered/kernels/ops/muse_spark/test_muse_align_local.py`
- `test/registered/kernels/ops/muse_spark/test_muse_compact_a4_moe.py`
- `test/registered/kernels/ops/muse_spark/test_muse_compact_a4_route.py`
- `test/registered/kernels/ops/muse_spark/test_muse_moe_quant_align.py`
- `test/registered/kernels/ops/muse_spark/test_muse_moe_shard.py`
- `test/registered/kernels/ops/muse_spark/test_muse_moe_shard_boundary.py`
- `test/registered/kernels/ops/muse_spark/test_muse_moe_shard_finalize.py`
- `test/registered/kernels/ops/muse_spark/test_muse_moe_shard_frontmap.py`
- `test/registered/kernels/ops/muse_spark/test_muse_moe_shard_regions.py`
- `test/registered/kernels/ops/muse_spark/test_muse_moe_shard_replicas.py`
- `test/registered/kernels/ops/muse_spark/test_muse_moe_shard_source_proof.py`
- `test/registered/kernels/ops/muse_spark/test_muse_moe_shard_sync8.py`
- `test/registered/kernels/ops/muse_spark/test_muse_native_a4_moe.py`
- `test/registered/kernels/ops/muse_spark/test_muse_native_a4_precision.py`
- `test/registered/kernels/ops/muse_spark/test_muse_sp_pack.py`
- `test/registered/kernels/ops/muse_spark/test_muse_sp_shard.py`
- `test/registered/kernels/ops/muse_spark/test_mxfp4_quant_rows.py`
- `test/registered/kernels/ops/muse_spark/test_pf_pack_gather.py`
- `test/registered/kernels/ops/muse_spark/test_router_pooler_front_dispatch.py`
- `test/registered/kernels/ops/muse_spark/test_triton_fast_launch_kernels.py`
- `test/registered/moe/test_mxfp4_a4w4_default.py`

</details>

## 07. Expert placement and replicated hot experts

Expert placement and replicated hot-expert maps (--expert-map-dir, --expert-replicas), the map path resolver, and filling replica rows from their home rows after any load.

- **Class:** E, R (placement)
- **Size:** 12 files, +905 / -0
- **Built by parts:** 07, 20, 22

<details><summary>Files</summary>

- `sglang/srt/arg_groups/field_order.py`
- `sglang/srt/arg_groups/fields/exec_.py`
- `sglang/srt/eplb/expert_location.py`
- `sglang/srt/eplb/map_path.py`
- `sglang/srt/rocm_muse_spark/expert_replicas.py`
- `sglang/srt/rocm_muse_spark/maps/placement_neutral.json`
- `sglang/srt/rocm_muse_spark/maps/replicas_hot64.json`
- `test/registered/eplb/test_expert_map_path.py`
- `test/registered/eplb/test_muse_expert_replicas_loading.py`
- `test/registered/eplb/test_muse_replica_fill_vote.py`
- `test/registered/kernels/ops/muse_spark/test_compact_a4_replicas.py`
- `test/registered/kernels/ops/muse_spark/test_router_pooler_lut.py`

</details>

## 08. HiCache and KV memory: eviction backstop and agreement, THP pool, SWA draft KV pool

HiCache: the eviction backstop, lagged ready-ack sync, TP agreement, staged write-back and the THP host pool; the DFlash draft KV pool on the sliding-window target's ids (default off, on in the c28 cell); and the eviction-entry agreement fix (FIXA).

- **Class:** E
- **Size:** 21 files, +2,492 / -25
- **Built by parts:** 08, 14, 20, 26, 73

<details><summary>Files</summary>

- `sglang/kernels/jit/csrc/kvcacheio/staged_write_back.cuh`
- `sglang/srt/managers/cache_controller.py`
- `sglang/srt/mem_cache/allocator/swa.py`
- `sglang/srt/mem_cache/hybrid_cache/hybrid_pool_assembler.py`
- `sglang/srt/mem_cache/kv_cache_configurator.py`
- `sglang/srt/mem_cache/kv_index_translator.py`
- `sglang/srt/mem_cache/lagged_count_sync.py`
- `sglang/srt/mem_cache/storage/mmap/mmap_allocator.py`
- `sglang/srt/mem_cache/unified_radix_cache.py`
- `sglang/srt/model_executor/pool_configurator.py`
- `test/registered/hicache/test_hicache_backstop_stream_ordered.py`
- `test/registered/hicache/test_hicache_backup_agree.py`
- `test/registered/hicache/test_hicache_evict_backstop.py`
- `test/registered/hicache/test_hicache_tp_agree.py`
- `test/registered/hicache/test_hicache_tp_agree_urc.py`
- `test/registered/hicache/test_kvio_coalesce_writeback.py`
- `test/registered/hicache/test_unified_cache_no_hicache_evict.py`
- `test/registered/mem_cache/test_dflash_swa_draft_kv.py`
- `test/registered/mem_cache/test_environ_thp_populate.py`
- `test/registered/mem_cache/test_lagged_count_sync.py`
- `test/registered/mem_cache/test_thp_alloc_mmap.py`

</details>

## 09. Collective swap: packed accept-pair sync, fused tail, tagged broadcast

Collective swap: the packed accept-pair sync and fused tail, every rank using rank 0's simulated-acceptance draw, and one tagged broadcast per speculative TP sync pair (part 63).

- **Class:** E
- **Size:** 14 files, +1,870 / -1
- **Built by parts:** 09, 14, 15, 20, 63

<details><summary>Files</summary>

- `sglang/kernels/jit/csrc/speculative/tp_tag_broadcast.cuh`
- `sglang/kernels/ops/speculative/dflash_csw.py`
- `sglang/kernels/ops/speculative/dflash_sparse_front_prep.py`
- `sglang/kernels/ops/speculative/dflash_sparse_prep_v2.py`
- `sglang/kernels/ops/speculative/reject_sampling.py`
- `sglang/kernels/ops/speculative/tp_tag_broadcast.py`
- `sglang/kernels/ops/speculative/triton_fast_launch.py`
- `sglang/srt/speculative/spec_tp_sync.py`
- `test/registered/kernels/ops/muse_spark/test_dflash_csw_on_off.py`
- `test/registered/kernels/ops/muse_spark/test_dflash_sparse_front_prep.py`
- `test/registered/kernels/ops/muse_spark/test_dflash_sparse_prep_v2.py`
- `test/registered/kernels/ops/muse_spark/test_spec_tp_sync_pair_multi_gpu.py`
- `test/registered/spec/dflash/test_dflash_commit_sim_forced_dev.py`
- `test/registered/spec/dflash/test_spec_tp_sync_packed.py`

</details>

## 10. Model integration: the parts wired into Muse Spark, DFlash and the attention backends

The parts wired into Muse Spark's model, the DFlash model and worker, the AITER and Triton attention backends, the logits processor, the memory pool, the parallel state and the env list. These files are shared by several areas, so they form one area.

- **Class:** E (wiring)
- **Size:** 13 files, +3,490 / -319
- **Built by parts:** 01, 02, 03, 04, 05, 06, 07, 08, 09, 12, 14, 16, 17, 18, 20, 25, 26, 33, 35, 53, 56, 57, 60, 61, 64, 67, 68

<details><summary>Files</summary>

- `sglang/srt/distributed/parallel_state.py`
- `sglang/srt/environ.py`
- `sglang/srt/layers/attention/aiter_backend.py`
- `sglang/srt/layers/attention/triton_backend.py`
- `sglang/srt/layers/logits_processor.py`
- `sglang/srt/mem_cache/memory_pool.py`
- `sglang/srt/models/dflash.py`
- `sglang/srt/rocm_muse_spark/model.py`
- `sglang/srt/rocm_muse_spark/muse_moe_triton.py`
- `sglang/srt/rocm_muse_spark/mxfp4_moe.py`
- `sglang/srt/rocm_muse_spark/router_pooler.py`
- `sglang/srt/speculative/dflash_sparse_verify.py`
- `sglang/srt/speculative/dflash_worker_v2.py`

</details>

## 11. Benchmark and provenance tools

Benchmark and provenance tools: the verify-width GEMM sweeps and audits, MoE benches, and the EPLB corpus and placement builders.

- **Class:** no numerics
- **Size:** 14 files, +1,380 / -0
- **Built by parts:** 10, 20

<details><summary>Files</summary>

- `benchmark/kernels/muse_spark/bench_compact_a4_moe.py`
- `benchmark/kernels/muse_spark/bench_native_a4_moe.py`
- `benchmark/kernels/muse_spark/verify_width_gemm/err_audit.py`
- `benchmark/kernels/muse_spark/verify_width_gemm/full_cold_sweep.py`
- `benchmark/kernels/muse_spark/verify_width_gemm/range_sweep.py`
- `benchmark/kernels/muse_spark/verify_width_gemm/range_to_configs.py`
- `benchmark/kernels/muse_spark/verify_width_gemm/single_kernel_sweep.py`
- `benchmark/kernels/muse_spark/verify_width_gemm/sk_to_configs.py`
- `benchmark/kernels/muse_spark/verify_width_gemm/validate.py`
- `benchmark/muse_spark_eplb/README.md`
- `benchmark/muse_spark_eplb/build_replicas.py`
- `benchmark/muse_spark_eplb/corpus.py`
- `benchmark/muse_spark_eplb/count_client.py`
- `benchmark/muse_spark_eplb/place.py`

</details>

## 12. serve.json: server settings per point on top of InferenceX's recipe

serve.json: the per-point server args and env on top of InferenceX's MI355X recipe (running slots, prefill-decode interval, sliding-window cache share, collective swap, exact all-reduce, stream-interval 40 + incremental streaming output at c5-c20).

- **Class:** settings only
- **Size:** 2 files, +462 / -4
- **Built by parts:** 10, 20, 23, 24, 27, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51, 65, 66, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 83, 84, 85, 86

<details><summary>Files</summary>

- `serve.json`
- `serve_c96m48.json`

</details>

## 13. The exact low-concurrency code (default off)

Four code parts landed last. Each sits behind an environment switch that is off by default, with byte-identical behavior when off, and each passed a bit-exact gate with its switch on (the gate's decode output was identical, and each new path was seen active on all 8 ranks).
- **Part 96, twin:** the attention O projection and the DFlash draft down projection at 8-32 rows run from a tile-contiguous copy of the weight, using an exact twin of AITER's Triton a16w16 kernel. A warm-up probe checks byte identity per width. Costs 1.42 GB per GPU. `SGLANG_MUSE_A16W16_TWIN`.
- **Part 97, replicated embedding:** target-verify and DFlash draft-block embeddings come from a replicated full-vocabulary table, a local lookup in place of the vocab-parallel lookup plus all-reduce. That is exact, since each element has one nonzero addend. A load-time self-check runs. Costs 3.3 GB per GPU. `SGLANG_MUSE_REPLICATED_EMBED`.
- **Part 98, fc-SP:** sequence-parallel DFlash fc projection in prefill, at allow-listed chunk sizes measured byte-identical, with a rank-agreed probe on first use. `SGLANG_MUSE_DFLASH_FC_SP`. No counted cell switches it on.
- **Part 101, drained-wait skip:** skips the overlap step's forward-stream wait on the schedule stream when that stream has already drained. `SGLANG_MUSE_SKIP_DRAINED_SCHED_WAIT`.

The c4-c7 stack cells (parts 99, 100, 102, 103) switch on the twin and the replicated embedding, and c4 also switches on the skip. On the step profile, these switches left the decode step unchanged (8.30 ms with one request in flight, 10.08 ms with two). Where the stack points differ from the earlier c5-c7 cells, the difference comes from the cells' settings and run-to-run variance, not from the code.

- **Class:** E (default off)
- **Size:** 10 files, +641 / -16 (8 code files and 2 tests)
- **Built by parts:** 96, 97, 98, 101
