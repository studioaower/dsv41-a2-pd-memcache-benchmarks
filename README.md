# DeepSeek-V4.1-Flash Ascend 800I A2 PD 分离 + MemCache + MindIE-Motor（3.2.0 & 3.3.0 / 0.34rc1）压测归档

覆盖 **4 机 32 卡（`2P+2D`，W8A8，Motor 3.2.0 + vLLM-Ascend 0.30.0）** 与 **2 机 16 卡（`1P+1D`，W4A8，Motor 3.3.0 + vLLM-Ascend 0.34.0rc1 + MooncakeConnectorV2 + 原生 Rust Render）** 在 `AgentX 256K`（`cc-traces-weka-062126-256k-json`，900s）数据集上的完整实验配置、彩色 Diff 图、原始日志、性能证据包、**20 张高清对比图表**与 **离线集成 Rust Render 操作手册 PDF**。

> **自动同步说明**：本仓库由本地 `/Users/aower/Desktop/aiInfra/dianxinUnion` 原样自动同步（零脱敏，保留全部原始日志与配置），仅忽略 `>= 50 MB` 超大文件、Docker 镜像分片目录（`motor_v320_image_parts/`）以及与已解压目录重复的 `.tar / .tar.gz / .zip` 归档包。

---

## 一、目录与文件说明（`tree` 结构）

```text
.
├── README.md                                        # 本说明文档（目录树 + 20 张配对对比图 + 核心结论）
├── .gitignore                                       # 忽略规则（跳过 8.46GB 镜像分片、重复压缩包及 >=50MB 文件）
├── MindIE-Motor_3.2.0_离线集成Rust_Render操作手册与实测报告.pdf  # 【交付手册】面向离线环境的 Rust Render 集成指南（含 hostPath 与 4 行 Dockerfile 封镜像两种方案）
├── EXP1_EXP2_EXP3_C12_900S_COMPARISON.md            # 本地 3 组核心实验（Exp 1 直拉 vs Exp 2 LB vs Exp 3 KVA）详细对比报告
├── EXP_6WAY_C12_900S_COMPARISON.md                  # 本地全量 6 组实验（含控制面放 P 与 KVA 最小配置）综合对比报告
│
├── charts/                                          # 【可视化对比图】10 组 × 2 张 = 20 张高清 PNG（A=核心三指标 / B=全量详表）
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
│   ├── 06b_site_c32_full_metrics.png                # 组6-B：客户现场高并发 c=32/900s（LB vs KVA）全量常用 29 项指标详表
│   ├── 07a_triton_cache_r1_vs_r2_core_3metrics.png  # 组7-A：持久化 /root/.triton/cache 停删重建 Pod（R1 vs R2）与 Rust 连续预热核心三指标
│   ├── 07b_triton_cache_r1_vs_r2_full_metrics.png   # 组7-B：Triton 缓存持久化与连续预热全量指标明细
│   ├── 08a_warm_py_vs_rust_c12_c32_c64_core_3metrics.png # 组8-A：预热态 Python Render vs Rust Render（c=12/32/64）核心三指标 + 柱状图
│   ├── 08b_warm_py_vs_rust_c12_c32_c64_full_metrics.png  # 组8-B：预热态 Python Render vs Rust Render（c=12/32/64）全量指标详表
│   ├── 09a_034rc_6run_cold_vs_warm_core_3metrics.png     # 组9-A：0.34.0rc1 + Motor 3.3.0 + MemCache + MooncakeV2 + Rust Render 6 组核心三指标
│   ├── 09b_034rc_6run_cold_vs_warm_full_metrics.png      # 组9-B：0.34.0rc1 + Motor 3.3.0 6 组全量扩展指标（含 HBM/MemCache 实测命中率）
│   ├── 10a_034rc_vs_320_rust_warm_core_3metrics.png      # 组10-A：跨代稳态对比 3.2.0(32卡 W8A8) vs 3.3.0+0.34rc1(16卡 W4A8) 核心三指标
│   └── 10b_034rc_vs_320_rust_warm_full_metrics.png       # 组10-B：跨代稳态对比 3.2.0(32卡 W8A8) vs 3.3.0+0.34rc1(16卡 W4A8) 全量扩展指标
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
├── motor_v320_exp3_rust_1229/                       # 【本地 Rust Render 4 轮实测】原 3.2.0 镜像 + 14MB vllm-rs 离线补丁（0 回退）
│   ├── baseline_exp3_py/ & adapted_exp3_rust/       # Python 基线 vs Rust Render 适配配置（user_config.json / render.py / env.json）
│   ├── diff_images_vs_exp3/                         # 相对 Exp 3 的 4 张彩色 Diff 图（含 1 行 request.rs 补丁）
│   ├── generated_k8s_yamls/                         # 部署器生成的全套 K8s YAML
│   ├── proof_logs/                                  # 全套 Pod 日志与 t=300s 窗口前后 Triton 编译目录增减实锤快照
│   ├── aisbench_c12_900s_r1_cold/                   # Rust Render c=12 / 900s R1 冷缓存证据包
│   ├── aisbench_c12_900s_r2_warm/                   # Rust Render c=12 / 900s R2 连续预热证据包（TTFT Avg 2,250ms）
│   ├── aisbench_c32_900s_warm/                      # Rust Render c=32 / 900s 预热证据包（TTFT Avg 3,279ms, P99 9,471ms）
│   └── aisbench_c64_900s_warm/                      # Rust Render c=64 / 900s 预热证据包（总吞吐 128,206 tok/s）
│
├── motor_v320_exp3_py_persist_1229/                 # 【本地 Python Render 持久化 Triton 缓存 4 轮实测】停删重建 Pod 验证 + 三并发基线
│   ├── baseline_exp3/ & adapted_exp3_triton_persist/# 6 行 engine_template.yaml 挂载 /opt/motor-triton-cache -> /root/.triton/cache
│   ├── diff_images/                                 # engine_template.yaml 6 行持久化挂载 Diff 图
│   ├── generated_k8s_yamls/                         # 部署器生成的全套 K8s YAML
│   ├── proof_logs_r1_cold/ & proof_logs_r2_c32_c64/ # R1 冷启、R2 重建 Pod 暖启、c=32 Coordinator 与 Render 日志快照
│   ├── aisbench_c12_900s_r1_cold/                   # Python Render c=12 / 900s R1 空缓存冷启证据包
│   ├── aisbench_c12_900s_r2_restart_warm/           # Python Render 彻底停删重建全新 Pod 后复用 12MB 缓存证据包（P99 -77.6%）
│   ├── aisbench_c32_900s_warm/                      # Python Render c=32 / 900s 预热对照证据包
│   └── aisbench_c64_900s_warm/                      # Python Render c=64 / 900s 预热对照证据包
│
├── motor_v330_034rc_memcache_mcv2_rust_1229/        # 【★新一代 2 机 16 卡全量 6 轮实测】vLLM-Ascend 0.34.0rc1 + Motor 3.3.0 + MemCache + MooncakeV2 + 原生 Rust Render
│   ├── README.md                                    # 完整实验报告（配置、6 组结果、跨代对比、Controller 5s 超时补丁）
│   ├── baseline_pr2293/ & baseline_v330_pre2293/    # 官方 PR #2293 0.34.0rc 典配基线 & 合入前旧基线
│   ├── adapted_v330_034rc/                          # 实际配置 + 自构建 motor-3.3.0 wheel (3.5 MB) & Dockerfile
│   ├── diff_images_vs_pr2293/ & diff_images_vs_v330_pre2293/ # 5 张彩色配置 Diff 图（含 controller.sh timeout=60 补丁）
│   ├── generated_k8s_yamls/                         # 实际下发的 5 份 K8s 部署 YAML
│   ├── charts/                                      # 09a/09b（6 组冷/热）与 10a/10b（跨代 32卡 vs 16卡）配对图
│   ├── aisbench_r{1..6}_c{12,32,64}_{cold,warm}/    # 全 6 轮（c=12/32/64 × 冷/热）原始压测证据包（0 报错）
│   └── proof_logs/                                  # 全 6 轮无截断 Pod 组件日志 + orchestrator_r3_r6.log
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

## 二、20 张配对对比图表（每组含 A 核心三指标 + B 全量详表）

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

### 组 7：持久化 `/root/.triton/cache` 停删重建 Pod 验证与 Rust 连续预热（`c=12 / 900s`）
**7-A：核心三指标（TTFT / TPOT / 吞吐 + 柱状图）**
![07a Triton Cache R1 vs R2 Core 3 Metrics](charts/07a_triton_cache_r1_vs_r2_core_3metrics.png)

**7-B：全量指标明细**
![07b Triton Cache R1 vs R2 Full Metrics](charts/07b_triton_cache_r1_vs_r2_full_metrics.png)

---

### 组 8：预热态全并发横向对比 — Python Render vs Rust Render 14 MB 离线补丁（`c=12 / c=32 / c=64`）
**8-A：核心三指标（TTFT / TPOT / 吞吐 + 柱状图）**
![08a Warm Python vs Rust Core 3 Metrics](charts/08a_warm_py_vs_rust_c12_c32_c64_core_3metrics.png)

**8-B：全量指标明细**
![08b Warm Python vs Rust Full Metrics](charts/08b_warm_py_vs_rust_c12_c32_c64_full_metrics.png)

---

### 组 9：新一代 `vLLM-Ascend 0.34.0rc1 + Motor 3.3.0 + MemCache + MooncakeConnectorV2 + 原生 Rust Render` 6 组冷/热对比（2 机 16 卡 W4A8）
**9-A：核心三指标（TTFT / TPOT / 吞吐 + 柱状图）**
![09a 034rc 6-Run Cold vs Warm Core 3 Metrics](charts/09a_034rc_6run_cold_vs_warm_core_3metrics.png)

**9-B：全量扩展指标明细（含 TTST / E2E / HBM & MemCache 实测命中增量）**
![09b 034rc 6-Run Cold vs Warm Full Metrics](charts/09b_034rc_6run_cold_vs_warm_full_metrics.png)

---

### 组 10：跨代稳态对比 — `Motor 3.2.0 + 0.30`（4 机 32 卡 W8A8）vs `Motor 3.3.0 + 0.34.0rc1`（2 机 16 卡 W4A8）
**10-A：核心三指标与单卡吞吐效率对比（硬件减半全面领先）**
![10a Cross-Gen Warm Core 3 Metrics](charts/10a_034rc_vs_320_rust_warm_core_3metrics.png)

**10-B：全量扩展指标与 KV 分层命中对比**
![10b Cross-Gen Warm Full Metrics](charts/10b_034rc_vs_320_rust_warm_full_metrics.png)

---

## 三、核心结论速览

1. **同起跑线本地基准（`c=12 / 900s`）**：Motor LB（`38,534 tok/s`，`+4.81%`）与 Motor KVA（`38,873 tok/s`，`+5.73%`）全面胜出原生直拉（`36,766 tok/s`），TPOT 降 **13.4%~14.6%**，E2E 延迟降 **4.5%~6.8%**；控制面挪至 Prefill 的 **Exp 3-P** 取得全量最优：**`39,253 tok/s`（`+6.76%`）**、TTFT Avg **`2,824 ms` / P50 `2,231 ms`**、TPOT Avg **`39.07 ms` / P99 `63.14 ms`**。
2. **第 5 分钟 24~27 秒冻结根因与 6 行持久化挂载实锤**：官方 `engine_template.yaml` 漏挂 `/root/.triton/cache`，导致重建 Pod 后在 `t=300s` 触发双 Decode 节点 Triton JIT 编译冻结。仅新增 6 行 `hostPath: /opt/motor-triton-cache -> /root/.triton/cache`（单机仅占 `12 MB`），**彻底停删重建全新 Pod 后**：启动时间从 `10m 40s → 7m 47s`（**-27.0%**），TTFT P99 从 `27,165 ms → 6,084 ms`（**-77.6%**），TTFT Avg `-13.7%`，ITL Max `-91.4%`，且联合 KV 命中稳定在 `91.5%`（无跨轮 KV 污染）。
3. **Rust Render 14 MB 离线补丁三档并发全胜（零重传 9 GB 镜像、Coordinator 零改动）**：
   - `c=12`（预热态）：TTFT Avg `2,531 → 2,250 ms`（**-11.1%**），P50 `2,283 → 1,931 ms`（**-15.4%**），Render 回退 `17.4% → 0%`。
   - `c=32`（预热态）：TTFT Avg `3,992 → 3,279 ms`（**-17.9% / -713 ms**），P50 `-17.0%`，P99 `14,333 → 9,471 ms`（**-33.9% / -4.86 s**），总吞吐 `80,091 → 82,029 tok/s`（**+2.42%**），Render 回退 **`26.0% → 0%`**。
   - `c=64`（预热态）：总吞吐突破 **`128,206 tok/s`**（**+1.73%**），Output 达 **`994.0 tok/s`**（**+1.61%**），TTFT P50 `4,935 → 4,350 ms`（**-11.9%**），ITL Max `163.6 → 83.8 ms`（**-48.8%**），全 4 轮 **0 报错 / 0 Render 回退**。
4. **新一代 `vLLM-Ascend 0.34.0rc1 + Motor 3.3.0 + MemCache 400G + MooncakeConnectorV2 + 原生 Rust Render`（2 机 16 卡 W4A8，6 轮 0 报错 / 0 回退）全面超越上一代 4 机 32 卡**：
   - **`c=12`（冷 → 热）**：预热使 TTFT Avg `2,141 → 1,891 ms`（**-11.7%**）、TTFT P99 `10,470 → 7,187 ms`（**-31.4%**）、TPOT Avg `24.68 → 22.82 ms`（P99 `-33.7%` 至 `30.26 ms`，单用户 `44.95 tok/s/user`）；相较 32 卡 3.2.0 稳态，**硬件减半下 TTFT -16.0%、TPOT -40.7%、单卡吞吐 +126.7%**。
   - **`c=32`（冷 → 热）**：预热使 TTFT Avg `3,221 → 3,125 ms`（P90 `-11.5%`）、总吞吐 **`92,842 tok/s`（`5,803 tok/s/NPU`）**，MemCache 条件命中达 **`87.63%`**（综合覆盖 `91.61%`）；相较 32 卡 3.2.0 稳态，**TPOT -24.9%、绝对总吞吐 +13.2%、单卡吞吐 +126.4%**。
   - **`c=64`（冷 → 热）**：总吞吐冲至 **`141,793 tok/s`（`8,862 tok/s/NPU`）**、Output 达 **`1,125.2 tok/s`**、TPOT 稳压 **`35.76 ms`（P99 `51.59 ms`）**，MemCache 接住 **`89.72%`** 的 HBM Miss（占全量 Prompt Token `78.1%`，两轮累计 DRAM 命中 `1,057 万次`），综合覆盖率稳守 **`91.06%`**；相较 32 卡 3.2.0 稳态，**硬件减半下绝对总吞吐反超 +10.6%、单卡吞吐 +121.2%、TPOT -18.4%**。详情见 [motor_v330_034rc_memcache_mcv2_rust_1229/README.md](motor_v330_034rc_memcache_mcv2_rust_1229/README.md)。
