# ==============================================================================
# [客户 12/26 日志原样还原] 角色: P1 | 文件: server.sh
# 客户原始位置 : dx_file_p1_1226.log (L4-L5) | 机器: root@pm-260f0006 | 目录: dsv41_flash_test_p2d2-v1/server.sh
# 蓝区复现位置 : /mnt/share/dsv41_repro_1226/p1/server.sh  (容器内: /data01/p1/server.sh)
# 蓝区对应机器 : m2-02 (node-01) | 管理 IP: 179.170.2.3 | 数据面 IP: 178.27.3.202
# 蓝区适配说明 : 仅将 --dp-address 映射为蓝区 P0 数据面 IP 178.27.3.199；其余 1:1 原样保留
# ==============================================================================
python launch_online_dp.py --dp-size 2 --tp-size 8 --dp-size-local 1 --dp-rank-start 1 --dp-address 10.30.153.4 --dp-rpc-port 12321 --vllm-start-port 7100 >output.log 2>&1 &
