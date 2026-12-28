# 实验二实测报告：MindIE-Motor v3.2.0 官方镜像（`load_balance` + MemCache `inprocess 16GB`）vs 客户直连 Proxy（实验一）

> - **测试时间**：`2026-12-25 23:08:20 – 23:16:22 PST`（America/Los_Angeles，对应北京时间 `2026-12-26 15:08:20 – 15:16:22`）
> - **镜像一致性（零修改）**：
>   - 实验一：`quay.nju.edu.cn/ascend/vllm-ascend:v0.30.0`（官方未改镜像）
>   - 实验二：`swr.cn-south-1.myhuaweicloud.com/ascendhub/mindie-motor:3.2.0-vllm_ascend0.30.0-a2-ubuntu22.04-py3.12`（官方未改镜像，经逐层 SHA256 验证：`16/16` 基础层与 `vllm-ascend:v0.30.0` 完全一致 + 4 个官方 Motor 层）
> - **配置基线**：严格基于 `Ascend/MindIE-Motor` 仓库 `v3.2.0` 分支（commit `344a816b`）典配，仅改动 3 个文件（见 `baseline_v320/` vs `adapted_v320/` 及 `diff_images/`）。
> - **压测口径**：完全一致的离线压测镜像 `dsv41-agentx-bench:v1`（256K AgentX weka_trace 393 条轨迹），`CONCURRENCY=8`，`DURATION_SEC=180.0s`，模型名 `dsv41`。

---

## 1. 硬件拓扑与部署形态对比

| 维度 | 实验一（客户 12/26 直连 Proxy 复现） | 实验二（MindIE-Motor `v3.2.0` 官方典配适配） |
| :--- | :--- | :--- |
| **物理节点（4 机 32 卡 910B3）** | 2P（DP2×TP8）+ 2D（DP8×TP2） | 2P（DP2×TP8，独占 2 机）+ 2D（DP8×TP2，共享控制面 2 机） |
| **调度与路由层** | 客户单点 Python `proxy.py`（简单轮询） | 官方 MindIE-Motor Coordinator（`load_balance` + `late_select_d`）+ Controller |
| **MemCache 池化模式与容量** | `standalone`（4 进程：`50+100+100+100 = 350 GiB`） | `inprocess`（32 个 vLLM worker × `16 GiB` = **`512 GiB`**，A2 强制 `inprocess`） |
| **引擎核心参数** | P: `262144/16384/256`; D: `262144/400/64`, `no-enable-prefix-caching`, `dspark(5)`, `FULL_DECODE_ONLY`, `async-scheduling`, `engram` | **1:1 完全一致**（含 P/D 并行度、`dspark(5)`、`FULL_DECODE_ONLY`、`engram`、`MooncakeHybridConnector`） |
| **集群冷启动总耗时** | ~15 分 25 秒（P0 11m20s，D0 15m25s） | **13 分 13 秒**（7/7 Pod `1/1 Running`，0 报错，0 重启） |

---

## 2. AISBench / AgentX 3 分钟 1:1 对照结果（`c=8, 180s`）

| 指标 | 实验一（直连 Proxy + standalone 350GB） | 实验二（Motor `v3.2.0` `load_balance` + inprocess 512GB） | 对比变化 |
| :--- | ---: | ---: | ---: |
| **Exit Code / 请求错误率** | `0` / `0.00%` | **`0` / `0.00%`** | 持平（零错误） |
| **完成请求数 / 总输入 / 总输出 tokens** | `7` / `471,994` / `5,052` | `7` / `471,990` / `5,052` | 负载 100% 对齐 |
| **Inter Token Latency (ITL) avg** | `41.80 ms` | **`33.55 ms`** | **-19.7%（更快）** |
| **Inter Token Latency (ITL) p50 / p99 / std** | `38.54 / 50.27 / 5.08 ms` | **`33.19 / 37.22 / 2.74 ms`** | **p99 -26.0%，抖动减半** |
| **单用户输出速度 (tokens/sec/user) avg / p50** | `24.25 / 25.95` | **`30.00 / 30.13`** | **+23.7%（更快）** |
| **E2E 单用户输出速度 (tokens/sec/user) avg** | `19.90` | **`24.01`** | **+20.7%（更快）** |
| **Time to Second Token (TTST) avg / p50** | `80.75 / 64.46 ms` | **`39.30 / 38.21 ms`** | **-51.3%（更快）** |
| **Request Latency (整请求延迟) avg / p50 / p99** | `31,051.89 / 24,313.38 / 95,907.35 ms` | **`25,764.20 / 17,768.92 / 81,052.24 ms`** | **avg -17.0%，p50 -26.9%** |
| **Time to First Token (TTFT) avg / p50 / p99** | `1,563.91 / 1,575.90 / 1,689.69 ms` | `1,600.22 / 1,523.17 / 1,816.40 ms` | **p50 -3.3%，avg 基本持平 (+2.3%)** |
| **总 Token 吞吐 (tokens/sec)** | `2,271.64` | `2,271.61` | 持平（受 180s 回放节奏决定） |
| **Prefill HBM 命中率 (HBM/Total)** | `58.05%` (`4,539,264 / 7,819,829`) | **`61.24%`** (`4,798,208 / 7,835,285`) | **+3.19 pct** |
| **Prefill MemCache 占比 (EXT/Total)** | `24.26%` (`1,897,472 / 7,819,829`) | `20.89%` (`1,636,992 / 7,835,285`) | -3.37 pct（更多被 HBM 直接命中） |
| **Prefill MemCache 条件命中 (EXT/EXT_Q)** | `57.84%` | `53.90%` | 正常 |
| **综合缓存覆盖率 (HBM + MemCache)** | **`82.31%`** | **`82.13%`** | **基本完全一致（理论上限 95.50%）** |

---

## 3. MemCache `inprocess` 512 GiB 实测健康指标

采集自 `mindie-motor-kv-store` (`:50090/metrics`，见 `proof_logs/memcache_512gb_metrics_post.log`)：
- **注册容量**：`32/32` 个 worker（`rank-0-dram` ~ `rank-31-dram`）每进程精准注册 `17,179,869,184 bytes`（`16.0 GiB`），总池 **`549,755,813,888 bytes`（`512.0 GiB`）**。
- **压测后分配均衡度**：32 个 rank 均匀分布于 `1.88 ~ 1.99 GB / rank`（全池合计约 `62.08 GB`，占用率 ~11.3%）。
- **零失败、零淘汰**：
  - `memcache_get_requests_total = 104,728`
  - `memcache_get_successes_total = 104,728`（**100.00% 成功**）
  - `memcache_get_hits_dram_total = 104,728`（**100.00% DRAM 命中**）
  - `memcache_get_failures_total = 0`
  - `memcache_evict_operations_total = 0`

---

## 4. 关键结论与归档文件索引

1. **官方未改 Motor `v3.2.0` 镜像 + 最小化典配改动 100% 跑通**：无需对镜像做任何修改，仅按官方 `v3.2.0` 典配改动 3 份配置文件即可在 4 机 A2 上完整拉起 PD 分离 + MemCache `inprocess` 512GB 服务并通过 0 错误 AgentX 压测。
2. **在完全相同的引擎参数下，Motor `load_balance` 调度已显著降低 Decode 侧延迟与抖动**：实测 ITL 均值降低 **19.7%**（`41.80 → 33.55 ms`）、p99 降低 **26.0%**、单用户输出速度提升 **+23.7%**（`24.25 → 30.00 tokens/s/user`）、整请求延迟均值降低 **17.0%**。主要得益于 Coordinator 的 `late_select_d` + 实时负载均衡（避免简单代理轮询造成的 8 个 Decode DP 端点负载偏斜与排队）。
3. **本目录归档资产清单**：
   - `baseline_v320/`：官方 `v3.2.0 @ 344a816b` 原始典配（3 个文件）
   - `adapted_v320/`：实验二最小改动后的配置文件（`user_config.json`, `env.json`, `mmc-local-inprocess.conf`）
   - `diff_images/`：3 份配置文件的高清逐行图片 Diff（`diff_1_user_config.png`, `diff_2_env.png`, `diff_3_mmc_local_inprocess.png`）
   - `generated_k8s_yamls/`：`deploy.py` 实际下发的 5 份 K8s YAML 清单
   - `aisbench_results/`：完整 AgentX 压测原始产物（`agentx_summary.csv`, `profile_export_aiperf.*`, `metrics_delta.txt`, `.tar.gz`）
   - `proof_logs/`：K8s 集群状态、MemCache 512GB 压测后指标、Coordinator/Controller/KV-Store/P0/D0 尾部日志及 `aisbench_m2_05_exp2_1226.log`
