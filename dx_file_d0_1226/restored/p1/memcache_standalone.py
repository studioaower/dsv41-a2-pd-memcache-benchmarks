# ==============================================================================
# [客户 12/26 日志原样还原] 角色: P1 | 文件: memcache_standalone.py
# 客户原始位置 : dx_file_p1_1226.log (L1466-L1479) | 机器: root@pm-260f0006 | 目录: dsv41_flash_test_p2d2-v1/memcache_standalone.py
# 蓝区复现位置 : /mnt/share/dsv41_repro_1226/p1/memcache_standalone.py  (容器内: /data01/p1/memcache_standalone.py)
# 蓝区对应机器 : m2-02 (node-01) | 管理 IP: 179.170.2.3 | 数据面 IP: 178.27.3.202
# 蓝区适配说明 : 与蓝区 /mnt/share/dsv41_repro_1226 实跑文件 100% 逐字节一致（未修改）
# ==============================================================================
import time

from memcache_hybrid import DistributedObjectStore


store = DistributedObjectStore()
result = store.init(0)
if result != 0:
    raise RuntimeError(f"Failed to initialize Memcache: {result}")
print("Successfully initialized Memcache")

while True:
    time.sleep(1)
