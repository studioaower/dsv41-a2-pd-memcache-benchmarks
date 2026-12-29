# DeepSeek-V4.1-Flash Ascend 800I A2 — vLLM-Ascend 0.34.0rc1 + MindIE-Motor 3.3.0 + MemCache + MooncakeConnectorV2 + 原生 Rust Render 6 轮全量压测归档

> 报告时间：`2026-12-29 10:05 PST`（`America/Los_Angeles`）｜ 零报错（`0.00%`）｜ 原生 Rust Render 零回退（`0`）

本实验严格对齐 [vLLM-Ascend v0.34.0rc DeepSeek-V4.1-Flash 官方教程](https://docs.vllm.ai/projects/ascend/zh-cn/v0.34.0rc/tutorials/models/DeepSeek-V4.1-Flash.html) 与 [MindIE-Motor PR #2293（0.34.0rc 典配更新）](https://gitcode.com/Ascend/MindIE-Motor/merge_requests/2293)，在 **2 机 16 卡 Atlas 800I A2（910B3）** 上完成 **冷启动（重建命名空间清空池与缓存）vs 不重启连续预热 × 12 / 32 / 64 并发** 共 **6 组 900 秒 AgentX 256K** 全量压测，并落盘基线/适配配置、5 张彩色 Diff 图、K8s YAML、6 轮全套组件日志与 Prometheus `t0/t1` 增量快照。

---

## 一、环境与软件栈快照

| 维度 | 配置明细 |
| :--- | :--- |
| **硬件拓扑** | Atlas 800I A2（Ascend 910B3），**2 机 16 卡 1P1D**（`node-01` 独占 Prefill 8 卡、`node-02` 部署 Decode 8 卡 + 控制面） |
| **模型权重** | `DeepSeek-V4.1-Flash-1017-w4a8`（W4A8 量化） |
| **并行策略** | Prefill `DP2 / TP1 / PCP4`；Decode `DP8 / TP1`（对齐官方 0.34.0rc 典配，不启用 `--async-scheduling`） |
| **底座镜像** | `swr.cn-south-1.myhuaweicloud.com/ascendhub/mindie-motor:3.3.0b2-vllm_ascend0.34.0rc1-a2-ubuntu22.04-py3.12` |
| **自构建 Motor 3.3.0 镜像** | 基于上述官方 0.34.0rc1 底座，采用 `Ascend/MindIE-Motor` `upstream/v3.3.0` HEAD（`2bef24ca`）源码构建 `motor-3.3.0-py3-none-linux_aarch64.whl`（3.5 MB，SHA-256 `6fff42e3e364516930e91b830d98220c0aff8e8ed7b523e2eca560da7276ec2e`）封包为 `mindie-motor:3.3.0-v330head-vllm_ascend0.34.0rc1-a2-ubuntu22.04-py3.12`（`49483f7acf687`） |
| **核心组件版本** | `vllm 0.34.0`、`vllm_ascend 0.34.0rc1`（`f76408ca5`）、`motor 3.3.0`（`2bef24ca`）、`vllm-rs 0.34.0`、`memcache_hybrid 1.3.1`、`mooncake-transfer-engine-npu 0.3.14.post1` |
| **Render 引擎** | Motor 3.3.0 原生 Rust Render（`render_config.enable=true`, `backend="rust"`，`vllm-rs 0.34.0`） |
| **P/D 传输与 KV 池化** | `MultiConnector`：`MooncakeConnectorV2`（`pull_transfer_mode: "batch"`）+ `AscendStoreConnector`（`backend: "memcache"`, `use_layerwise: false`, Decode 侧 `save_decode_cache: true`） |
| **MemCache 池容量** | `local_service_mode: "inprocess"`, `protocol = device_rdma`, `dram.size = 25GB` × 16 Worker = **400.0 GiB 共享 L2 DRAM 池**（宿主机无 2MB 大页，已显式配置 `MF_HYBM_ENABLE_4K_PAGE=1`；`dshm_size: "512Gi"` 满足 Engram 共享内存） |
| **压测负载** | `AgentX 256K`（`cc-traces-weka-062126-256k-json`），`aiperf profile --benchmark-duration 900.0 --concurrency {12,32,64}` |

---

## 二、相对官方 PR #2293 的适配 Diff 与上游缺陷记录

本目录完整保存了官方基线（`baseline_pr2293/`、`baseline_v330_pre2293/`）、实际运行配置（`adapted_v330_034rc/`）及 **5 张彩色对比 Diff 图**：

1. **`user_config.json`**（[vs PR #2293](diff_images_vs_pr2293/diff_034rc_vs_pr2293_1_user_config.png) ｜ [vs v3.3.0 pre-#2293](diff_images_vs_v330_pre2293/diff_034rc_vs_v330pre2293_1_user_config.png)）：切至 2 机 16 卡 1P1D、挂载本地 W4A8 权重路径、`dshm_size: "512Gi"`、显式启用 `MooncakeConnectorV2` + `AscendStoreConnector(memcache)`、`render_config.backend="rust"`。
2. **`env.json`**（[Diff 图](diff_images_vs_pr2293/diff_034rc_vs_pr2293_2_env.png)）：补充 `MF_HYBM_ENABLE_4K_PAGE=1`（宿主机 `HugePages_Total=0` 时走 4K 页兜底），确保 400 GiB DRAM 池稳定挂载。
3. **`mmc-local-inprocess.conf`**（[Diff 图](diff_images_vs_pr2293/diff_034rc_vs_pr2293_3_mmc_local_inprocess.png)）：PR #2293 默认为 `protocol = device_sdma` 且 `dram.size = 0GB`，按 v0.34.0rc §5.3.3.1 修正为 `protocol = device_rdma` 与 `dram.size = 25GB`（16 Worker 共 `400.0 GiB`）。
4. **`controller.sh` — 上游 `v3.3.0` Controller 5 秒超时缺陷最小补丁**（[Diff 图](diff_images_vs_pr2293/diff_034rc_vs_pr2293_4_controller_sh.png)）：
   - **现象与根因**：`motor/controller/api_client/node_manager_api_client.py:55` 调用 `SafeHTTPSClient(**client_args)` 时使用默认 `timeout=5s`。Decode 侧 `DP=8` 拉起 8 个 `vllm serve` 进程耗时略超 5 秒，触发 `Read timed out (read timeout=5)`，随后第 2/3 次重试收到 HTTP 500 `Engine endpoint 0 is already running with a different launch spec`，导致 Controller 将刚启动的 P0/D0 全部 `abort`。
   - **修复**：启动 `motor.controller.main` 前将该调用点超时调整为 `timeout=60`，经 Pair 2 / Pair 3 多次冷重启实测 `PATCH=1 ABORT=0` 一次拉起成功。

---

## 三、6 组全量实测结果（冷启动 vs 连续预热 × c=12 / c=32 / c=64）

> 每组并发的 **Cold** 均先删除并重建整个 K8s 命名空间（清空 400 GiB MemCache 池、HBM KV Cache 及容器内 Triton 编译缓存）；**Warm** 不重启任何 Pod 直接连续运行第二轮 900s 压测。

### 核心三项对比图（`09a`）与全量扩展指标表（`09b`）

![09a 034rc 6-Run Core 3 Metrics](charts/09a_034rc_6run_cold_vs_warm_core_3metrics.png)

![09b 034rc 6-Run Full Metrics](charts/09b_034rc_6run_cold_vs_warm_full_metrics.png)

### 6 组完整原始数值汇总

| 指标 | `R1 c=12 冷` | `R2 c=12 热` | `R3 c=32 冷` | `R4 c=32 热` | `R5 c=64 冷` | `R6 c=64 热` |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| **完成请求数 / 报错率** | 495 / 0.00% | 476 / 0.00% | 1,042 / 0.00% | 1,049 / 0.00% | 1,526 / 0.00% | **1,550 / 0.00%** |
| **TTFT avg (ms) ↓** | 2,141.27 | **1,890.98** (`-11.7%`) | 3,221.40 | **3,124.55** (`-3.0%`) | 5,180.14 | 5,771.90 (`+11.4%`) |
| **TTFT P50 (ms) ↓** | 1,636.77 | **1,551.87** (`-5.2%`) | 2,393.72 | **2,275.94** (`-4.9%`) | 3,306.13 | 3,511.85 |
| **TTFT P90 (ms) ↓** | 3,517.39 | **2,935.25** (`-16.6%`) | 6,452.81 | **5,710.68** (`-11.5%`) | 10,556.95 | 12,825.13 |
| **TTFT P99 (ms) ↓** | 10,470.24 | **7,187.02** (`-31.4%`) | 12,754.27 | 13,174.08 | 23,568.82 | 26,410.27 |
| **TPOT / ITL avg (ms) ↓** | 24.68 | **22.82** (`-7.5%`) | 29.95 | 30.08 | 37.93 | **35.76** (`-5.7%`) |
| **TPOT / ITL P50 (ms) ↓** | 23.73 | **22.88** | 30.18 | 30.40 | 38.57 | **36.57** |
| **TPOT / ITL P99 (ms) ↓** | 45.62 | **30.26** (`-33.7%`) | 43.45 | 44.89 | 60.97 | **51.59** (`-15.4%`) |
| **总吞吐 Total TPS (tok/s) ↑** | 45,883.05 | 43,771.94 | 92,499.66 | 92,841.71 | 138,443.78 | **141,793.02** (`+2.4%`) |
| **输入吞吐 Input TPS (tok/s) ↑** | 45,561.64 | 43,476.22 | 91,798.63 | 92,135.29 | 137,328.50 | **140,667.86** |
| **输出吞吐 Output TPS (tok/s) ↑** | 321.41 | 295.72 | 701.03 | 706.41 | 1,115.28 | **1,125.16** |
| **单卡总吞吐 (tok/s/NPU) ↑** | 2,867.7 | 2,735.7 | 5,781.2 | 5,802.6 | 8,652.7 | **8,862.1** |
| **单用户输出速度 (tok/s/user) ↑** | 42.49 | **44.95** | 35.14 | 34.87 | 27.90 | **29.65** |
| **TTST avg / P50 (ms) ↓** | 26.31 / 10.24 | **14.74 / 7.93** | 31.74 / 29.07 | 34.80 / 29.32 | 55.89 / 47.60 | **47.69 / 43.12** |
| **E2E 延迟 avg / P50 (ms) ↓** | 15,310 / 7,567 | **13,858 / 6,883** | 20,238 / 10,497 | **19,980 / 10,490** | 28,690 / 16,217 | **27,818 / 16,822** |
| **Prefill HBM 命中率** | 82.63% | 80.74% | 33.82% | 32.12% | 12.89% | 13.00% |
| **MemCache 条件命中率 (EXT/EXT_Q)** | 55.97% | 60.40% | 87.49% | 87.63% | 89.71% | **89.72%** |
| **MemCache 占总 Token (EXT/Total)** | 9.72% | 11.63% | 57.90% | 59.49% | **78.15%** | 78.06% |
| **综合前缀覆盖 (HBM+MemCache)** | 92.35% | **92.37%** | 91.72% | 91.61% | 91.04% | 91.06% |
| **DRAM 池已用 / 总容量 (GiB)** | 17.29 / 400 | 33.76 / 400 | 40.22 / 400 | 80.96 / 400 | 69.49 / 400 | 139.60 / 400 |
| **累计 DRAM 命中次数 / Rust 回退** | 170,620 / **0** | 367,008 / **0** | 2,293,348 / **0** | 4,654,644 / **0** | 5,253,304 / **0** | **10,566,072 / 0** |

---

## 四、跨代稳态对比：Motor 3.2.0 + 0.30（4 机 32 卡 W8A8）vs Motor 3.3.0 + 0.34rc1（2 机 16 卡 W4A8）

均启用 **Rust Render + MemCache L2 DRAM 池**、均取**预热稳态（Warm）**，硬件卡数直接**减半（32 卡 → 16 卡）**后，新栈在全部三档并发的所有核心指标上实现全面超越：

![10a Cross-Gen Warm Core 3 Metrics](charts/10a_034rc_vs_320_rust_warm_core_3metrics.png)

![10b Cross-Gen Warm Full Metrics](charts/10b_034rc_vs_320_rust_warm_full_metrics.png)

| 并发 | 关键指标 | `3.2.0+0.30`（4 机 32 卡 W8A8） | `3.3.0+0.34rc1`（2 机 16 卡 W4A8） | 变化幅度（硬件减半） |
| :--- | :--- | ---: | ---: | ---: |
| **`c=12`** | TTFT avg / P50 (ms) | 2,250.40 / 1,930.84 | **1,890.98 / 1,551.87** | **-16.0% / -19.6%** |
| | TPOT avg / P99 (ms) | 38.48 / 51.68 | **22.82 / 30.26** | **-40.7% / -41.4%** |
| | 总吞吐 / 单卡吞吐 (tok/s) | 38,620 / 1,206.9 | **43,772 / 2,735.7** | **+13.3% / +126.7% (每卡)** |
| | 单用户输出速度 (tok/s/user) | 26.52 | **44.95** | **+69.5%** |
| **`c=32`** | TTFT avg / P50 (ms) | 3,278.48 / 2,992.34 | **3,124.55 / 2,275.94** | **-4.7% / -23.9%** |
| | TPOT avg / P99 (ms) | 40.04 / 59.59 | **30.08 / 44.89** | **-24.9% / -24.7%** |
| | 总吞吐 / 单卡吞吐 (tok/s) | 82,029 / 2,563.4 | **92,842 / 5,802.6** | **+13.2% / +126.4% (每卡)** |
| | 单用户输出速度 (tok/s/user) | 25.58 | **34.87** | **+36.3%** |
| **`c=64`** | TTFT avg / P50 / P99 (ms) | 6,018.41 / 4,350.08 / 28,096.43 | **5,771.90 / 3,511.85 / 26,410.27** | **-4.1% / -19.3% / -6.0%** |
| | TPOT avg / P99 (ms) | 43.85 / 63.07 | **35.76 / 51.59** | **-18.4% / -18.2%** |
| | 总吞吐 / 单卡吞吐 (tok/s) | 128,206 / 4,006.4 | **141,793 / 8,862.1** | **+10.6% / +121.2% (每卡)** |
| | 综合 KV 覆盖率 (HBM+MemCache) | 87.49%（HBM 5.87%） | **91.06%**（HBM 13.00%） | **+3.57 pp** |

---

## 五、核心工程洞察

1. **高并发下 MemCache L2 DRAM 成为决定性底座**：
   - 在 `c=12` 时单机 Prefill HBM 仍能兜住 `80.7%~82.6%` 的前缀，MemCache 补齐约 `10%~12%`；
   - 一旦进入 `c=32 / c=64`，多会话 256K 长上下文工作集彻底撑爆 HBM（HBM 命中率降至 `32%~34%` → `12.9%~13.0%`），此时 **400 GiB MemCache L2 DRAM 接住了 `87.5%~89.7%` 的全部 HBM Miss**（在 `c=64` 承担全量 Prompt Token 的 **`78.1%`**，两轮累计命中 **1,056 万次 DRAM 读取**），将综合前缀覆盖率牢牢锁死在 **`91.0%~92.4%`**！
2. **冷启动 vs 连续预热在不同并发下的真实机理**：
   - **`c=12`（轻队列，平均并发 Prefill 仅 `0.97~1.14`）**：冷启动阶段首次 Triton / ACL 图编译与内存预分配带来的长尾尖刺直接体现在指标上，预热轮（R2）将 **TTFT avg 降 11.7%、TTFT P99 降 31.4%、TPOT P99 降 33.7%、TTST 降 44.0%**。
   - **`c=32`**：预热轮（R4）继续压低 **TTFT avg -3.0% / P50 -4.9% / P90 -11.5%**，同时总吞吐微升至 `92,842 tok/s`。
   - **`c=64`（高排队，1,500+ 请求）**：冷启动前置冒烟及前 1 分钟编译成本已被 1,526 条请求摊薄；预热轮（R6）的 Decode 更顺滑（**TPOT avg -5.7%、P99 -15.4%、TTST -14.7%**），推动多轮对话更快折返进入 Prefill（`Effective Prefill Concurrency` 由 `8.50 → 9.62`，`+13.2%`，平均 ISL 也略长 `84,401 vs 83,694`），因此单轮多跑出 `+24` 条请求、总吞吐创下 **`141,793 tok/s`（`8,862 tok/s/NPU`）** 新高且 E2E 延迟降 `3.0%`，代价仅是 Prefill 瞬时排队使 TTFT avg 略高。
3. **2 机 16 卡反超 4 机 32 卡**：借助 W4A8 量化释放的显存带宽与更大 HBM KV 空间（`c=64` HBM 命中率由 `5.87%` 翻倍至 `13.00%`）、`vLLM-Ascend 0.34.0rc1` 算子优化、`MooncakeConnectorV2` 批量拉取与 Motor 3.3.0 原生 Rust Render，**单卡吞吐效率暴涨 `+121% ~ +127%`**，在 `c=64` 下 16 卡仍将 TPOT 稳压在 **`35.76 ms`**（远低于 50ms SLO）。

---

## 六、目录结构（`tree`）

```text
motor_v330_034rc_memcache_mcv2_rust_1229/
├── README.md                                        # 本实验总结报告（配置、6 组数据、跨代对比与工程洞察）
├── baseline_pr2293/                                 # 官方 MindIE-Motor PR #2293 0.34.0rc 典配基线
│   ├── controller.sh
│   ├── env.json
│   ├── mmc-local-inprocess.conf
│   └── user_config.json
├── baseline_v330_pre2293/                           # PR #2293 合入前 v3.3.0 旧典配基线
│   ├── env.json
│   └── user_config.json
├── adapted_v330_034rc/                              # 本次实测最终配置 + 自构建 Motor 3.3.0 wheel & Dockerfile
│   ├── Dockerfile
│   ├── controller.sh                                # 含 SafeHTTPSClient timeout=60 补丁
│   ├── env.json                                     # 含 MF_HYBM_ENABLE_4K_PAGE=1
│   ├── mmc-local-inprocess.conf                     # device_rdma + 25GB×16 = 400 GiB DRAM Pool
│   ├── motor-3.3.0-py3-none-linux_aarch64.whl       # 从 upstream/v3.3.0 (2bef24ca) 实编的 wheel (3.5 MB)
│   ├── motor-3.3.0.whl.sha256
│   └── user_config.json                             # 1P1D W4A8 + MooncakeConnectorV2 + MemCache + Rust Render
├── diff_images_vs_pr2293/                           # 相对 PR #2293 典配的 4 张彩色对比 Diff 图
│   ├── diff_034rc_vs_pr2293_1_user_config.png
│   ├── diff_034rc_vs_pr2293_2_env.png
│   ├── diff_034rc_vs_pr2293_3_mmc_local_inprocess.png
│   └── diff_034rc_vs_pr2293_4_controller_sh.png
├── diff_images_vs_v330_pre2293/                     # 相对 v3.3.0 pre-#2293 的彩色对比 Diff 图
│   └── diff_034rc_vs_v330pre2293_1_user_config.png
├── generated_k8s_yamls/                             # 实际下发运行的 5 份 K8s YAML
│   ├── mindie_motor_controller.yaml
│   ├── mindie_motor_coordinator.yaml
│   ├── mindie_motor_kv_store.yaml
│   ├── vllm_d0.yaml
│   └── vllm_p0.yaml
├── charts/                                          # 本次 2 组 × 2 张 = 4 张高清配对对比图（同步存根目录 charts/）
│   ├── 09a_034rc_6run_cold_vs_warm_core_3metrics.png
│   ├── 09b_034rc_6run_cold_vs_warm_full_metrics.png
│   ├── 10a_034rc_vs_320_rust_warm_core_3metrics.png
│   └── 10b_034rc_vs_320_rust_warm_full_metrics.png
├── aisbench_r1_c12_cold/                            # R1: c=12 冷启动原始压测证据包（含 summary/jsonl/t0-t1/delta）
├── aisbench_r2_c12_warm/                            # R2: c=12 不重启连续预热原始压测证据包
├── aisbench_r3_c32_cold/                            # R3: c=32 冷启动原始压测证据包
├── aisbench_r4_c32_warm/                            # R4: c=32 不重启连续预热原始压测证据包
├── aisbench_r5_c64_cold/                            # R5: c=64 冷启动原始压测证据包
├── aisbench_r6_c64_warm/                            # R6: c=64 不重启连续预热原始压测证据包
└── proof_logs/                                      # 全 6 轮无截断服务端原始日志（Controller/Coordinator/P0/D0/KVS/Render）
    ├── r1_c12_cold/
    ├── r2_c12_warm/
    ├── r3_c32_cold/
    ├── r4_c32_warm/
    ├── r5_c64_cold/
    ├── r6_c64_warm/
    ├── orchestrator_r3_r6.log                       # Pair 2 & Pair 3 全自动编排完整执行日志
    └── run_pair2_pair3_orchestrator.sh              # 复现用编排脚本
```
