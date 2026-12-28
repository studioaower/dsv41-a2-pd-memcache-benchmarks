# ==============================================================================
# [客户 12/26 日志原样还原] 角色: P1 | 文件: run_local_standalone.sh
# 客户原始位置 : dx_file_p1_1226.log (L1480-L1483) | 机器: root@pm-260f0006 | 目录: dsv41_flash_test_p2d2-v1/run_local_standalone.sh
# 蓝区复现位置 : /mnt/share/dsv41_repro_1226/p1/run_local_standalone.sh  (容器内: /data01/p1/run_local_standalone.sh)
# 蓝区对应机器 : m2-02 (node-01) | 管理 IP: 179.170.2.3 | 数据面 IP: 178.27.3.202
# 蓝区适配说明 : 与蓝区 /mnt/share/dsv41_repro_1226 实跑文件 100% 逐字节一致（未修改）
# ==============================================================================
export MMC_LOCAL_CONFIG_PATH="./mmc-local-standalone.conf"
nohup python3 memcache_standalone.py    > local_standalone.log 2>&1 &
