# ==============================================================================
# [客户 12/26 日志原样还原] 角色: P0 | 文件: run_local_standalone.sh
# 客户原始位置 : dx_file_p0_1226.log (L1518-L1521) | 机器: root@pm-260f0005 | 目录: dsv41_flash_1017_zz/run_local_standalone.sh
# 蓝区复现位置 : /mnt/share/dsv41_repro_1226/p0/run_local_standalone.sh  (容器内: /data01/p0/run_local_standalone.sh)
# 蓝区对应机器 : m2-01 (node-02) | 管理 IP: 179.170.2.2 | 数据面 IP: 178.27.3.199
# 蓝区适配说明 : 与蓝区 /mnt/share/dsv41_repro_1226 实跑文件 100% 逐字节一致（未修改）
# ==============================================================================
export MMC_LOCAL_CONFIG_PATH="./mmc-local-standalone.conf"
nohup python3 memcache_standalone.py    > local_standalone.log 2>&1 &
