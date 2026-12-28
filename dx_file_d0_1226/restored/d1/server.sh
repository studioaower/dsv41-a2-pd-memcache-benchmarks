# ==============================================================================
# [客户 12/26 日志原样还原] 角色: D1 | 文件: server.sh
# 客户原始位置 : dx_file_d1_1226.log (L3-L4) | 机器: huawei_user@pm-260f0008 | 目录: dsv41_flash_test_p2d2-v1/server.sh
# 蓝区复现位置 : /mnt/share/dsv41_repro_1226/d1/server.sh  (容器内: /data01/d1/server.sh)
# 蓝区对应机器 : m2-04 (node-03) | 管理 IP: 179.171.2.3 | 数据面 IP: 178.27.3.209
# 蓝区适配说明 : 仅将 --dp-address 映射为蓝区 D0 数据面 IP 178.27.3.208；其余 1:1 原样保留
# ==============================================================================
python launch_online_dp.py --dp-size 8 --tp-size 2 --dp-size-local 4 --dp-rank-start 4 --dp-address 10.30.153.6 --dp-rpc-port 12321 --vllm-start-port 7100 >output.log 2>&1 &
