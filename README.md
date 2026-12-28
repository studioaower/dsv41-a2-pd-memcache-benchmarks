# DeepSeek-V4.1-Flash Ascend 800I A2 PD-Disaggregated Benchmarks (MindIE-Motor 3.2.0 + MemCache + KV Affinity)

4-node 32-NPU Atlas 800I A2 (`2P + 2D`, `Prefill DP2×TP8`, `Decode DP8×TP2 EP16`) benchmark archive comparing **Native Direct Proxy**, **MindIE-Motor 3.2.0 Load Balance (LB)**, and **MindIE-Motor 3.2.0 KV Cache Affinity (KVA)** on `DeepSeek-V4.1-Flash-1017-w8a8` with `AgentX 256K` (`cc-traces-weka-062126-256k-json`, 900s).

> Excludes `>= 50 MB` files, container image tarballs (`motor_v320_image_parts/`), and duplicate `.tar` / `.tar.gz` / `.zip` archives. All logs, configs, reports, and comparison charts are synced verbatim.

---

## Visual Comparison Charts

### 1. Lab 4-Node 3-Way Core Benchmark (`c=12 / 900s`)
![Lab 3-Way Core Metrics](charts/01_lab_3way_core_metrics.png)

### 2. Lab 4-Node 6-Way Full Comparison (Control Plane on D vs P & Minimal KVA)
![Lab 6-Way Full Comparison](charts/02_lab_6way_full_comparison.png)

### 3. Field Environment 4-Way Comparison (`c=12 / 900s`, 910B4)
![Field 4-Way Comparison](charts/03_site_4way_c12_comparison.png)

### 4. Clean Steady-State Comparison (Excluding `t=295~320s` One-Time Triton JIT Compile Window)
![Clean Steady-State Comparison](charts/04_site_vs_lab_clean_steady_state.png)

### 5. Root Cause Proof: `t=300s` Two-Node Relay Triton JIT Compile Freeze (9 Runs)
![t=300s Triton JIT 9-Run Reproduction](charts/05_t300s_triton_jit_9runs_repro.png)

### 6. Field Environment High-Concurrency `c=32 / 900s` (LB vs KVA)
![Field c=32 Comparison](charts/06_site_c32_comparison.png)

---

## Key Findings Summary

1. **Fair Same-Baseline Lab Comparison (`c=12 / 900s`)**:
   - Motor LB (`38,534 tok/s`, `+4.81%`) and Motor KVA (`38,873 tok/s`, `+5.73%`) both outperform Native Direct Proxy (`36,766 tok/s`), cutting TPOT by **13.4%–14.6%** and E2E latency by **4.5%–6.8%**.
   - Placing the Motor control plane on Prefill (`Exp 3-P`) delivers the best overall result: **`39,253 tok/s` (`+6.76%`)**, TTFT Avg **`2,824 ms` / P50 `2,231 ms`**, TPOT Avg **`39.07 ms` / P99 `63.14 ms`**.
2. **Root Cause of the `t=300s` 24–26s Decode Freeze**:
   - Verified across **8/8 freshly started containers/Pods** (including lab Direct Proxy with 2 MiB hugepages): during the first 5 minutes under `c=12`, all 8 Decode DP engines stay at `Running <= 1`.
   - At `t=300.00s`, `trace_idle_gap_cap_seconds = 300.0s` releases ~9 stalled conversations simultaneously, pushing Decode engines to `Running >= 2` for the first time.
   - Because each Decode Pod maintains an independent `/root/.triton/cache` and Decode runs `DP8×TP2 EP16` lockstep, Node A triggers Triton JIT compilation (`triton/language/semantic.py:1736`) for ~11–13s, followed immediately by Node B compiling for another ~12–13s (**total 24–26s**). Zero Triton JIT warnings occur thereafter.
   - **Zero-code mitigations**: (a) send 20–32 short concurrent warmup requests after startup so both Decode nodes execute `Running >= 2` once before formal benchmarking; (b) mount a persistent `TRITON_CACHE_DIR`.
3. **Field vs Lab Differences Explained**:
   - Excluding the single `t=295~320s` compile window (which only hit newly created Motor Pods while the persistent host Direct container had warm cache), field Motor KVA (`TTFT Avg 2,816 ms / P50 2,515 ms`, `TPOT 45.56 ms`) outperforms field Direct (`TTFT Avg 2,834 ms / P50 2,661 ms`, `TPOT 48.87 ms`), matching the lab trend.
   - Additional field factors: 32/32 ranks fell back from 2 MiB hugepages to 4 KiB pages (`ENOMEM`), `renderer_num_workers=4` caused 14% `Already borrowed` fallbacks (resolved by setting `renderer_num_workers=1`), and missing `node_selector` caused control-plane placement drift between runs.
