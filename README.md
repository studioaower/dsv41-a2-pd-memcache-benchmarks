# DeepSeek-V4.1-Flash Ascend 800I A2 PD 分离 + MemCache + MindIE-Motor 3.2.0 压测归档

4 机 32 卡（`2P + 2D`，Prefill `DP2×TP8`、Decode `DP8×TP2 EP16`）在 `DeepSeek-V4.1-Flash-1017-w8a8` 模型与 `AgentX 256K`（`cc-traces-weka-062126-256k-json`，900s）数据集上的完整实验配置、原始日志、性能证据包与 12 张高清对比图表。

> **自动同步说明**：本仓库由本地 `/Users/aower/Desktop/aiInfra/dianxinUnion` 原样自动同步（零脱敏，保留全部原始日志与配置），仅忽略 `>= 50 MB` 超大文件、Docker 镜像分片目录（`motor_v320_image_parts/`）以及与已解压目录重复的 `.tar / .tar.gz / .zip` 归档包。

---

## 一、目录与文件说明（`tree` 结构）

```text
.
├── README.md                                        # 本说明文档（目录树 + 12 张配对对比图 + 核心结论）
├── .gitignore                                       # 忽略规则（跳过 8.46GB 镜像分片、重复压缩包及 >=50MB 文件）
├── EXP1_EXP2_EXP3_C12_900S_COMPARISON.md            # 本地 3 组核心实验（Exp 1 直拉 vs Exp 2 LB vs Exp 3 KVA）详细对比报告
├── EXP_6WAY_C12_900S_COMPARISON.md                  # 本地全量 6 组实验（含控制面放 P 与 KVA 最小配置）综合对比报告
│
├── charts/                                          # 【可视化对比图】6 组 × 2 张 = 12 张高清 PNG（A=核心三指标 / B=全量29项详表）
│   ├── 01a_lab_3way_core_3metrics.png               # 组1-A：本地核心 3 组（Exp 1/2/3）核心三指标（TTFT / TPOT / 吞吐 + 柱状图）
│   ├── 01b_lab_3way_full_metrics.png                # 组1-B：本地核心 3 组（Exp 1/2/3）全量常用 29 项指标详表
│   ├── 02a_lab_6way_core_3metrics.png               # 组2-A：本地全量 6 组（Exp 1/2/2P/3/3P/3Min）核心三指标 + 柱状图
│   ├── 02b_lab_6way_full_metrics.png                # 组2-B：本地全量 6 组全量常用 29 项指标详表
│   ├── 03a_site_4way_c12_core_3metrics.png          # 组3-A：客户现场 c=12/900s 四组（Direct/LB/KVA r4/r1）核心三指标 + 柱状图
│   ├── 03b_site_4way_c12_full_metrics.png           # 组3-B：客户现场 c=12/900s 四组全量常用 29 项指标详表
│   ├── 04a_clean_steady_core_3metrics.png           # 组4-A：剔除 t=300s 24s 编译窗口后，现场 vs 本地稳态核心三指标 + 柱状图
│   ├── 04b_clean_steady_full_metrics.png            # 组4-B：剔除 t=300s 编译窗口后，稳态全量指标 + 严格同请求交集 + 环境差异表
│   ├── 05a_t300s_freeze_core_3metrics.png           # 组5-A：t=300s Triton JIT 冻结对核心三指标影响（9 组对照 + 柱状图）
│   ├── 05b_t300s_freeze_full_metrics.png            # 组5-B：t=300s 双节点接力冻结 9 组全量细粒度诊断参数表
│   ├── 06a_site_c32_core_3metrics.png               # 组6-A：客户现场高并发 c=32/900s（LB vs KVA）核心三指标 + 柱状图
│   └── 06b_site_c32_full_metrics.png                # 组6-B：客户现场高并发 c=32/900s（LB vs KVA）全量常用 29 项指标详表
│
├── repro_proof_1226/                                # 【本地 Exp 1】原生直拉 Proxy 基准（vllm-ascend 0.30.0 + 50G×4 MemCache）
│   ├── exp1_direct_proxy_c12_900s_1226.log          # Exp 1 终端式全流程实录（c=12 / 900s）
│   ├── repro_p0_1226.log / repro_p1_1226.log        # 本地复现 P0/P1 节点启动与运行实录
│   ├── repro_d0_1226.log / repro_d1_1226.log        # 本地复现 D0/D1 节点启动与运行实录
│   ├── repro_aisbench_m2_05_1226.log                # 压测机 3 分钟冒烟验证实录
│   └── aisbench_c12_900s/                           # Exp 1 正式 c=12 / 900s 压测原始证据包（结构见下方“标准证据包说明”）
│       └── exp_evidence_repro1226_direct_50gx4_c12_900s_20261226_153412Z/
│
├── motor_v320_exp2_1226/                            # 【本地 Exp 2】MindIE-Motor 3.2.0 均衡模式 LB（关亲和，控制面在 D，16G×4）
│   ├── EXP1_VS_EXP2_SUMMARY.md                      # Exp 1 vs Exp 2 对比摘要
│   ├── exp2_motor_v320_all_in_one_1226.log          # Exp 2 终端式聚合验证实录（含镜像版本、3 分钟冒烟等核心信息）
│   ├── exp2_motor_v320_c12_900s_1226.log            # Exp 2 正式 c=12 / 900s 压测实录
│   ├── baseline_v320/                               # 官方 v3.2.0 典配基线（env.json / mmc-local-inprocess.conf / user_config.json）
│   ├── adapted_v320/                                # Exp 2 实际运行的 Motor 适配配置（3 个文件）
│   ├── diff_images/                                 # Exp 2 相对 v3.2.0 典配的 3 张彩色 Diff 图
│   ├── generated_k8s_yamls/                         # deployer 生成的 5 份 K8s 部署 YAML
│   ├── proof_logs/                                  # Exp 2 全套 Pod 运行日志（p0/p1/d0/d1/controller/coordinator/kv_store/metrics）
│   ├── aisbench_results/                            # 3 分钟 c=8 冒烟压测原始证据包
│   └── aisbench_c12_900s/                           # Exp 2 正式 c=12 / 900s 压测原始证据包
│
├── motor_v320_exp2p_1226/                           # 【本地 Exp 2-P】Motor LB 变体：控制面从 Decode 挪至 Prefill
│   ├── exp2p_motor_v320_c12_900s_1226.log           # Exp 2-P 压测实录
│   ├── adapted_exp2p/                               # Exp 2-P 实际配置文件（3 个文件）
│   ├── diff_images_vs_exp2/                         # 相对 Exp 2 的 user_config.json Diff 图
│   └── aisbench_c12_900s/                           # Exp 2-P 正式 c=12 / 900s 压测原始证据包
│
├── motor_v320_exp3_1226/                            # 【本地 Exp 3】MindIE-Motor 3.2.0 KV 亲和模式 KVA（控制面在 D，16G×4）
│   ├── exp3_motor_v320_all_in_one_1226.log          # Exp 3 终端式聚合实录
│   ├── exp3_motor_v320_c12_900s_1226.log            # Exp 3 正式 c=12 / 900s 压测实录
│   ├── baseline_v320/                               # 官方 v3.2.0 典配基线（含 memcache_meta_service.py）
│   ├── exp2_final/                                  # Exp 2 最终配置快照（用于与 Exp 3 做 Diff 对照）
│   ├── adapted_exp3/                                # Exp 3 实际运行配置（开启 kv_cache_affinity 与 kv_conductor）
│   ├── diff_images_vs_exp2/                         # 相对 Exp 2 的 2 张 Diff 图
│   ├── diff_images_vs_v320/                         # 相对 v3.2.0 典配的 4 张 Diff 图
│   ├── generated_k8s_yamls/                         # deployer 生成的 6 份 K8s YAML
│   ├── proof_logs/                                  # Exp 3 全套 Pod 日志（含 coordinator_full / kv_conductor / vllm_render）
│   ├── aisbench_results/                            # 3 分钟 c=8 冒烟压测原始证据包
│   └── aisbench_c12_900s/                           # Exp 3 正式 c=12 / 900s 压测原始证据包
│
├── motor_v320_exp3p_1226/                           # 【本地 Exp 3-P ★全量最优】Motor KVA 变体：控制面放 Prefill
│   ├── exp3p_motor_v320_c12_900s_1226.log           # Exp 3-P 压测实录（39,253 tok/s，TPOT P99 63.14ms）
│   ├── adapted_exp3p/                               # Exp 3-P 实际配置文件（4 个文件）
│   ├── diff_images_vs_exp3/                         # 相对 Exp 3 的 user_config.json Diff 图
│   └── aisbench_c12_900s/                           # Exp 3-P 正式 c=12 / 900s 压测原始证据包
│
├── motor_v320_exp3min_1226/                         # 【本地 Exp 3-Min】Motor KVA 最小亲和配置消融实验
│   ├── exp3min_motor_v320_c12_900s_1226.log         # Exp 3-Min 压测实录
│   ├── adapted_exp3min/                             # 最小 KVA 配置（精简调优项，验证各亲和参数收益）
│   ├── diff_images_vs_exp2/                         # 相对 Exp 2 的 Diff 图
│   ├── diff_images_vs_exp3/                         # 相对 Exp 3 的 2 张 Diff 图
│   └── aisbench_c12_900s/                           # Exp 3-Min 正式 c=12 / 900s 压测原始证据包
│
├── motor_v320_exp3w1_1226/                          # 【待跑配置】Exp 3-W1（renderer_num_workers=1 修复配置）
│   └── adapted_exp3w1/                              # 含标准版 user_config.json 及无 node_selector 版 user_config_no_selector.json
│
├── dx_file_d0_1226/                                 # 【客户原始脚本 v1】12-26 客户首次提供的 4 节点终端日志及还原脚本
│   ├── dx_file_{p0,p1,d0,d1}_1226.log               # 客户 4 节点原始终端回显日志
│   └── restored/{p0,p1,d0,d1}/                      # 从终端日志还原的 server.sh / proxy.sh / mmc / meta.conf 等脚本
│
├── new_customer/                                    # 【客户修正脚本 v2】客户修正 MemCache=50G 后的 4 节点最新终端日志
│   ├── dx_file_p0_1226.log / dx-file-p1-12261446.log
│   └── dx-file-d0-12261448.log / dx-file-d1-12261452.log
│
├── logs_20261227224438/                             # 【客户现场 12-27 日志】首次拉起 Motor KVA 时的 8 个 Pod 原始日志
│   ├── mindie-motor-{controller,coordinator,kv-conductor,kv-store}_*.log
│   └── vllm-{p0,d0}_*.log                           # 包含 2MB 大页分配失败回退 4K、Render 4-worker 并发冲突等现场证据
│
├── 分析日志/                                         # 【客户现场 12-28 完整服务端+汇总日志】c=12 LB vs KVA 根因定位核心证据
│   ├── motor log/
│   │   ├── 20261228_150507_no_kvaffinity.log        # 客户 c=12 Motor LB 全部 7 个 Pod 完整合并日志（实锤 t=300s Triton JIT）
│   │   └── 20261228_164850_kvaffinity.log           # 客户 c=12 Motor KVA r=4 全部 8 个 Pod 完整合并日志（实锤 HBM +8.4pp 及冻结）
│   └── 性能log/                                     # 客户 Direct / LB / KVA 三组 agentx_summary.csv 终端捕获
│       ├── exp_evidence_direct_c12_20261228_113152Z.log
│       ├── exp_evidence_motor_nokvaffinity_c12_20261228_073105Z.log
│       └── exp_evidence_motor_kvaffinity_c12_20261228_082256Z.log
│
└── 性能log/                                          # 【客户现场 12-28 逐请求明细分片日志】支持同请求严格交集分析
    ├── exp_evidence_direct_c12_20261228_113152Z.log              # Direct 汇总表
    ├── exp_evidence_direct_c12_20261228_113152Z-profile.log      # Direct 完整 profile_export.jsonl（522 条逐请求明细）
    ├── exp_evidence_motor_nokvaffinity_c12_20261228_073105Z.log  # Motor LB 汇总表
    ├── exp_evidence_motor_nokvaffinity_c12_20261228_073105Z-profile.log # Motor LB 完整 profile_export.jsonl（500 条）
    ├── exp_evidence_motor_kvaffinity_c12_20261228_082256Z.log    # Motor KVA 汇总表
    └── exp_evidence_motor_kvaffinity_c12_20261228_082256Z-profile.log   # Motor KVA 完整 profile_export.jsonl（533 条）
```

### 标准压测证据包（`exp_evidence_*`）内部 22 个文件说明

```text
exp_evidence_<实验名>_<时间戳>/
├── agentx_summary.csv                               # 压测汇总指标表（TTFT/TPOT/吞吐/请求数/报错率，最常看）
├── agentx_console.log                               # AIPerf 压测过程终端完整输出
├── command.txt / run_env.txt / bench_timing.txt     # 精确压测命令、环境变量、起止 UTC 时间
├── preflight/smoke_test.json                        # 压测前连通性冒烟检查结果
├── metrics_t0.json / metrics_t1.json / metrics_delta.txt # Coordinator 压测前后指标快照与差值
├── p0_metrics_t{0,1}.txt / p1_metrics_t{0,1}.txt    # P0/P1 vLLM Prometheus 指标快照（含 HBM 前缀命中率）
├── metaservice_metrics_t{0,1}.txt                   # MemCache MetaService 压测前后指标快照
└── agentx_raw/
    ├── profile_export.jsonl                         # 【核心】每条请求的起止纳秒时间戳、ISL/OSL、TTFT/TPOT/TTST/E2EL
    ├── profile_export_aiperf.{csv,json}             # AIPerf 原始汇总导出
    ├── profile_export_aiperf_timeslices.{csv,json}  # 按时间切片统计的吞吐与延迟曲线原始数据
    ├── profile_export_console.txt                   # AIPerf 渲染的终端汇总表格
    └── logs/aiperf.log                              # AIPerf 自身运行日志
```

---

## 二、12 张配对对比图表（每组含 A 核心三指标 + B 全量 29 项详表）

### 组 1：本地 4 机 32 卡核心三组（`Exp 1` vs `Exp 2` vs `Exp 3`，`c=12 / 900s`）
**1-A：核心三指标（TTFT / TPOT / 吞吐）**
![01a Lab 3-Way Core 3 Metrics](charts/01a_lab_3way_core_3metrics.png)

**1-B：全量常用指标详表（29 项全参数）**
![01b Lab 3-Way Full Metrics](charts/01b_lab_3way_full_metrics.png)

---

### 组 2：本地 4 机 32 卡全量 6 组实验（含控制面放 P 与 KVA 最小配置）
**2-A：核心三指标（TTFT / TPOT / 吞吐）**
![02a Lab 6-Way Core 3 Metrics](charts/02a_lab_6way_core_3metrics.png)

**2-B：全量常用指标详表（29 项全参数）**
![02b Lab 6-Way Full Metrics](charts/02b_lab_6way_full_metrics.png)

---

### 组 3：客户现场 4 机 32 卡 `c=12 / 900s` 四组实验（`Direct` / `LB` / `KVA r=4` / `KVA r=1`）
**3-A：核心三指标（TTFT / TPOT / 吞吐）**
![03a Site 4-Way Core 3 Metrics](charts/03a_site_4way_c12_core_3metrics.png)

**3-B：全量常用指标详表（29 项全参数）**
![03b Site 4-Way Full Metrics](charts/03b_site_4way_c12_full_metrics.png)

---

### 组 4：剔除 `t=300s` 24 秒编译窗口后 — 现场 vs 本地稳态对照
**4-A：稳态核心三指标（TTFT / TPOT / 吞吐）**
![04a Clean Steady Core 3 Metrics](charts/04a_clean_steady_core_3metrics.png)

**4-B：稳态全量指标、严格同请求交集与环境差异详表**
![04b Clean Steady Full Metrics](charts/04b_clean_steady_full_metrics.png)

---

### 组 5：`t=300s` 双节点接力 Triton JIT 编译冻结（9 组全量复现对照）
**5-A：冻结对核心三指标的定量影响**
![05a t=300s Freeze Core 3 Metrics](charts/05a_t300s_freeze_core_3metrics.png)

**5-B：9 组全量细粒度诊断参数表**
![05b t=300s Freeze Full Metrics](charts/05b_t300s_freeze_full_metrics.png)

---

### 组 6：客户现场高并发 `c=32 / 900s`（`Motor LB` vs `Motor KVA`）
**6-A：核心三指标（TTFT / TPOT / 吞吐）**
![06a Site c=32 Core 3 Metrics](charts/06a_site_c32_core_3metrics.png)

**6-B：全量常用指标详表（29 项全参数）**
![06b Site c=32 Full Metrics](charts/06b_site_c32_full_metrics.png)

---

## 三、核心结论速览

1. **同起跑线本地基准（`c=12 / 900s`）**：Motor LB（`38,534 tok/s`，`+4.81%`）与 Motor KVA（`38,873 tok/s`，`+5.73%`）全面胜出原生直拉（`36,766 tok/s`），TPOT 降 **13.4%~14.6%**，E2E 延迟降 **4.5%~6.8%**；控制面挪至 Prefill 的 **Exp 3-P** 取得全量最优：**`39,253 tok/s`（`+6.76%`）**、TTFT Avg **`2,824 ms` / P50 `2,231 ms`**、TPOT Avg **`39.07 ms` / P99 `63.14 ms`**。
2. **第 5 分钟 24~26 秒冻结根因已 100% 实锤**：8/8 新建容器/Pod（含本地 2MB 大页直拉）在 `t=300.00s` 首次触发 Decode 单引擎 `Running >= 2` 时，两台 Decode 节点依次触发 Triton JIT 编译（`triton/language/semantic.py:1736`，每次 `11~13s`，`DP8×TP2 EP16` 全局锁步导致两棒叠加 `24~26s`）。**零代码规避方案**：压测前发 20~32 条短并发暖机，或持久化挂载 `TRITON_CACHE_DIR`。
3. **剔除该 24s 编译窗口后，现场与本地结论一致**：客户现场 Motor KVA 稳态 TTFT Avg `2,816 ms`（反超 Direct `2,834 ms`）、TTFT P50 `2,515 ms`（胜 Direct `2,661 ms`，`-5.5%`）、TPOT Avg `45.56 ms`（胜 Direct `48.87 ms`，`-6.8%`），且实测 Prefill P1 HBM 命中率提升 `+8.4 pp`（`54.5% → 62.9%`）。
