# ==============================================================================
# [客户 12/26 日志原样还原] 角色: D1 | 文件: run_dp_template.sh
# 客户原始位置 : dx_file_d1_1226.log (L106-L208) | 机器: huawei_user@pm-260f0008 | 目录: dsv41_flash_test_p2d2-v1/run_dp_template.sh
# 蓝区复现位置 : /mnt/share/dsv41_repro_1226/d1/run_dp_template.sh  (容器内: /data01/d1/run_dp_template.sh)
# 蓝区对应机器 : m2-04 (node-03) | 管理 IP: 179.171.2.3 | 数据面 IP: 178.27.3.209
# 蓝区适配说明 : 仅适配 NIC_NAME="data0.173"、LOCAL_IP 直写本机数据面 IP（官方 v0.30.0 无 ip 命令）及 MODEL_PATH="/data01/DeepSeek-V4.1-Flash-1017-w8a8"；其余（含 no_proxy/LD_PRELOAD/全部 vllm 参数）1:1 原样保留
# ==============================================================================
#!/usr/bin/env bash

set -euo pipefail

NIC_NAME="eno0"
LOCAL_IP=`hostname -I|awk -F " " '{print$1}'`
MODEL_PATH="/data01/DeepSeek-V4.1-Flash-w8a8"
MEMCACHE_INSTALL_PATH="/usr/local/python3.12.16/lib/python3.12/site-packages"
MEMCACHE_CONFIG_DIR="$(pwd)"

export no_proxy="127.0.0.1,localhost,<PREFILL_NODE_1_IP>,<PREFILL_NODE_2_IP>,<DECODE_NODE_1_IP>,<DECODE_NODE_2_IP>"
export HCCL_IF_IP="$LOCAL_IP"
export GLOO_SOCKET_IFNAME="$NIC_NAME"
export TP_SOCKET_IFNAME="$NIC_NAME"
export HCCL_SOCKET_IFNAME="$NIC_NAME"
export VLLM_USE_V2_MODEL_RUNNER=0
export VLLM_ENGINE_READY_TIMEOUT_S=360000
export HCCL_BUFFSIZE=1800
export VLLM_HOST_IP="$LOCAL_IP"
export HCCL_CONNECT_TIMEOUT=1200
export HCCL_INTRA_ROCE_ENABLE=1
export PYTORCH_NPU_ALLOC_CONF=expandable_segments:True
export LD_PRELOAD=/usr/lib/aarch64-linux-gnu/libjemalloc.so.2
export ASCEND_RT_VISIBLE_DEVICES=$1

# Parameters required by the Memcache KV Cache Pool.
export PYTHONHASHSEED=0
export MMC_LOCAL_CONFIG_PATH="$MEMCACHE_CONFIG_DIR/mmc-local.conf"
export LD_LIBRARY_PATH="$MEMCACHE_INSTALL_PATH/memcache_hybrid/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}:/usr/local/lib/"


vllm serve "$MODEL_PATH" \
    --host 0.0.0.0 \
    --port $2 \
    --data-parallel-size $3 \
    --data-parallel-rank $4 \
    --data-parallel-address $5 \
    --data-parallel-rpc-port $6 \
    --tensor-parallel-size $7 \
    --enable-expert-parallel \
    --seed 1024 \
    --served-model-name dsv41 \
    --max-model-len 262144 \
    --max-num-batched-tokens 400 \
    --max-num-seqs 64 \
    --async-scheduling \
    --block-size 128 \
    --no-enable-prefix-caching \
    --trust-remote-code \
    --tokenizer-mode deepseek_v41 \
    --reasoning-parser deepseek_v41 \
    --tool-call-parser deepseek_v41 \
    --enable-auto-tool-choice \
    --safetensors-load-strategy lazy \
    --gpu-memory-utilization 0.9 \
    --quantization ascend \
    --speculative-config '{"num_speculative_tokens":5,"method":"dspark","enforce_eager":true}' \
    --compilation-config '{"cudagraph_mode":"FULL_DECODE_ONLY"}' \
    --kv-transfer-config '{
        "kv_connector":"MultiConnector",
        "kv_role":"kv_consumer",
        "kv_port":"30100",
        "kv_connector_extra_config":{
            "connectors":[
                {
                    "kv_connector":"MooncakeHybridConnector",
                    "kv_role":"kv_consumer",
                    "kv_port":"30100",
                    "kv_connector_extra_config":{
                        "prefill":{"dp_size":2,"tp_size":8},
                        "decode":{"dp_size":8,"tp_size":2}
                    }
                },
                {
                    "kv_connector":"AscendStoreConnector",
                    "kv_role":"kv_consumer",
                    "kv_connector_extra_config":{
                        "backend":"memcache",
                        "lookup_rpc_port":"0",
                        "use_layerwise":false
                    }
                }
            ]
        }
    }'  \
    --engram-config '{"cpu_offload":true,"dp_shared_memory":true}' \
    --additional-config '{
        "ascend_compilation_config":{
            "enable_npugraph_ex":true,
            "enable_static_kernel":false
        },
        "enable_cpu_binding":true,
        "multistream_overlap_shared_expert":true,
        "recompute_scheduler_enable":true
    }' \
    --profiler-config \
    '{
        "profiler": "torch", 
        "torch_profiler_dir": "/data01/dsv41_flash_test_p2d2-v0/prof/", 
        "torch_profiler_with_stack": false
    }'
