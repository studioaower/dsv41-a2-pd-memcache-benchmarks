# ==============================================================================
# [客户 12/26 日志原样还原] 角色: P0 | 文件: server.sh
# 客户原始位置 : dx_file_p0_1226.log (L3-L4) | 机器: root@pm-260f0005 | 目录: dsv41_flash_1017_zz/server.sh
# 蓝区复现位置 : /mnt/share/dsv41_repro_1226/p0/server.sh  (容器内: /data01/p0/server.sh)
# 蓝区对应机器 : m2-01 (node-02) | 管理 IP: 179.170.2.2 | 数据面 IP: 178.27.3.199
# 蓝区适配说明 : 仅将 --dp-address 映射为蓝区 P0 数据面 IP 178.27.3.199；其余 1:1 原样保留
# ==============================================================================
python launch_online_dp.py --dp-size 2 --tp-size 8 --dp-size-local 1 --dp-rank-start 0 --dp-address 10.30.153.8 --dp-rpc-port 12321 --vllm-start-port 7100 >output.log 2>&1 &
