# 客户 12/26 日志还原文件总核对清单

本目录将 4 份客户 UTF-16 Xshell 日志（`dx_file_{p0,p1,d0,d1}_1226.log`）中 `cat` 出的全部 **29 个文件** 逐一原样还原为 UTF-8 文本，并在每个文件**最开头（第 1~7 行）**写明了：
- 客户原始日志名、精确行号、采集机器与目录位置；
- 蓝区 `motor02` 上对应的实际落盘路径（`/mnt/share/dsv41_repro_1226/<role>/<file>` 及容器内 `/data01/<role>/<file>`）；
- 对应蓝区机器别名、管理 IP、数据面 IP 及该文件的最小适配说明。

> **说明**：还原文件正文 **100% 保留客户原始内容（未改 IP/网卡/权重路径）**，专供逐文件核对；蓝区 `motor02` 上可直接运行的复现脚本位于 `/mnt/share/dsv41_repro_1226/`。

## 一、蓝区 4 台机器角色与目录映射

| 角色 | 还原目录 | 客户采集机器 & 目录 | 蓝区 `motor02` 目标机器 | 管理 IP (`enp189s0f0`) | 数据面 IP (`data0.173`) | 蓝区 NFS 路径（容器内 `/data01/<role>`） |
| --- | --- | --- | --- | --- | --- | --- |
| **P0** (+Meta+Proxy) | `restored/p0/` | `root@pm-260f0005` / `dsv41_flash_1017_zz` | `m2-01` (`node-02`) | `179.170.2.2` | `178.27.3.199` | `/mnt/share/dsv41_repro_1226/p0/` |
| **P1** | `restored/p1/` | `root@pm-260f0006` / `dsv41_flash_test_p2d2-v1` | `m2-02` (`node-01`) | `179.170.2.3` | `178.27.3.202` | `/mnt/share/dsv41_repro_1226/p1/` |
| **D0** | `restored/d0/` | `root@pm-260f0007` / `dsv41_flash_test_p2d2-v1` | `m2-03` (`node-04`) | `179.171.2.2` | `178.27.3.208` | `/mnt/share/dsv41_repro_1226/d0/` |
| **D1** | `restored/d1/` | `huawei_user@pm-260f0008` / `dsv41_flash_test_p2d2-v1` | `m2-04` (`node-03`) | `179.171.2.3` | `178.27.3.209` | `/mnt/share/dsv41_repro_1226/d1/` |

## 二、全部 29 个还原文件核对表（含日志中不存在的文件记录）

| 角色 | 还原文件 | 客户原始来源（机器 / 目录 / 日志行号） | 规模 / 状态 | 蓝区适配说明 |
| --- | --- | --- | --- | --- |
| `p0` | [`p0/server.sh`](./p0/server.sh) | `root@pm-260f0005` · `dsv41_flash_1017_zz` · `dx_file_p0_1226.log:L3-L4` | 1 行 | 仅将 --dp-address 映射为蓝区 P0 数据面 IP 178.27.3.199；其余 1:1 原样保留 |
| `p0` | [`p0/launch_online_dp.py`](./p0/launch_online_dp.py) | `root@pm-260f0005` · `dsv41_flash_1017_zz` · `dx_file_p0_1226.log:L5-L102` | 97 行 | 与蓝区 /mnt/share/dsv41_repro_1226 实跑文件 100% 逐字节一致（未修改） |
| `p0` | [`p0/run_dp_template.sh`](./p0/run_dp_template.sh) | `root@pm-260f0005` · `dsv41_flash_1017_zz` · `dx_file_p0_1226.log:L103-L202` | 98 行 | 仅适配 NIC_NAME="data0.173" 与 LOCAL_IP 直写本机数据面 IP（官方 v0.30.0 无 ip 命令）；其余（含 MODEL_PATH/no_proxy/LD_PRELOAD/全部 vllm 参数）1:1 原样保留 |
| `p0` | [`p0/proxy.sh`](./p0/proxy.sh) | `root@pm-260f0005` · `dsv41_flash_1017_zz` · `dx_file_p0_1226.log:L208-L224` | 16 行 | 仅将 4 台集群 IP (10.30.153.8/9/10/11) 映射为蓝区 4 台数据面 IP (178.27.3.199/202/208/209)；其余 1:1 原样保留 |
| `p0` | [`p0/load_balance_proxy_server_example.py`](./p0/load_balance_proxy_server_example.py) | `root@pm-260f0005` · `dsv41_flash_1017_zz` · `dx_file_p0_1226.log:L225-L1475` | 1249 行 | 与蓝区 /mnt/share/dsv41_repro_1226 实跑文件 100% 逐字节一致（未修改） |
| `p0` | [`p0/meta.conf`](./p0/meta.conf) | `root@pm-260f0005` · `dsv41_flash_1017_zz` · `dx_file_p0_1226.log:L1480-L1484` | 4 行 | 仅将 IP (10.30.153.8) 映射为蓝区 P0 数据面 IP 178.27.3.199；其余 1:1 原样保留 |
| `p0` | [`p0/run_metaservice.sh`](./p0/run_metaservice.sh) | `root@pm-260f0005` · `dsv41_flash_1017_zz` · `dx_file_p0_1226.log:L1486-L1489` | 2 行 | 与蓝区 /mnt/share/dsv41_repro_1226 实跑文件 100% 逐字节一致（未修改） |
| `p0` | [`p0/mmc-local-standalone.conf`](./p0/mmc-local-standalone.conf) | `root@pm-260f0005` · `dsv41_flash_1017_zz` · `dx_file_p0_1226.log:L1493-L1501` | 8 行 | 仅将 MetaService/ConfigStore IP 映射为蓝区 P0 数据面 IP 178.27.3.199；dram.size=50GB 等其余配置 1:1 原样保留 |
| `p0` | [`p0/memcache_standalone.py`](./p0/memcache_standalone.py) | `root@pm-260f0005` · `dsv41_flash_1017_zz` · `dx_file_p0_1226.log:L1503-L1516` | 13 行 | 与蓝区 /mnt/share/dsv41_repro_1226 实跑文件 100% 逐字节一致（未修改） |
| `p0` | [`p0/run_local_standalone.sh`](./p0/run_local_standalone.sh) | `root@pm-260f0005` · `dsv41_flash_1017_zz` · `dx_file_p0_1226.log:L1518-L1521` | 2 行 | 与蓝区 /mnt/share/dsv41_repro_1226 实跑文件 100% 逐字节一致（未修改） |
| `p1` | [`p1/server.sh`](./p1/server.sh) | `root@pm-260f0006` · `dsv41_flash_test_p2d2-v1` · `dx_file_p1_1226.log:L4-L5` | 1 行 | 仅将 --dp-address 映射为蓝区 P0 数据面 IP 178.27.3.199；其余 1:1 原样保留 |
| `p1` | [`p1/launch_online_dp.py`](./p1/launch_online_dp.py) | `root@pm-260f0006` · `dsv41_flash_test_p2d2-v1` · `dx_file_p1_1226.log:L6-L103` | 97 行 | 与蓝区 /mnt/share/dsv41_repro_1226 实跑文件 100% 逐字节一致（未修改） |
| `p1` | [`p1/run_dp_template.sh`](./p1/run_dp_template.sh) | `root@pm-260f0006` · `dsv41_flash_test_p2d2-v1` · `dx_file_p1_1226.log:L104-L203` | 98 行 | 仅适配 NIC_NAME="data0.173"、LOCAL_IP 直写本机数据面 IP（官方 v0.30.0 无 ip 命令）及 MODEL_PATH="/data01/DeepSeek-V4.1-Flash-1017-w8a8"；其余（含 no_proxy/LD_PRELOAD/全部 vllm 参数）1:1 原样保留 |
| `p1` | [`p1/load_balance_proxy_server_example.py`](./p1/load_balance_proxy_server_example.py) | `root@pm-260f0006` · `dsv41_flash_test_p2d2-v1` · `dx_file_p1_1226.log:L204-L1454` | 1249 行 | 与蓝区 /mnt/share/dsv41_repro_1226 实跑文件 100% 逐字节一致（未修改） |
| `p1` | `meta.conf` *(日志中无此文件)* | `root@pm-260f0006` · `dsv41_flash_test_p2d2-v1` · `dx_file_p1_1226.log:L1455-L1456` | 缺失 | `cat: meta.conf: No such file or directory` |
| `p1` | [`p1/mmc-local-standalone.conf`](./p1/mmc-local-standalone.conf) | `root@pm-260f0006` · `dsv41_flash_test_p2d2-v1` · `dx_file_p1_1226.log:L1457-L1465` | 8 行 | 仅将 MetaService/ConfigStore IP 映射为蓝区 P0 数据面 IP 178.27.3.199；dram.size=100GB 等其余配置 1:1 原样保留 |
| `p1` | [`p1/memcache_standalone.py`](./p1/memcache_standalone.py) | `root@pm-260f0006` · `dsv41_flash_test_p2d2-v1` · `dx_file_p1_1226.log:L1466-L1479` | 13 行 | 与蓝区 /mnt/share/dsv41_repro_1226 实跑文件 100% 逐字节一致（未修改） |
| `p1` | [`p1/run_local_standalone.sh`](./p1/run_local_standalone.sh) | `root@pm-260f0006` · `dsv41_flash_test_p2d2-v1` · `dx_file_p1_1226.log:L1480-L1483` | 2 行 | 与蓝区 /mnt/share/dsv41_repro_1226 实跑文件 100% 逐字节一致（未修改） |
| `d0` | [`d0/server.sh`](./d0/server.sh) | `root@pm-260f0007` · `dsv41_flash_test_p2d2-v1` · `dx_file_d0_1226.log:L2-L3` | 1 行 | 仅将 --dp-address 映射为蓝区 D0 数据面 IP 178.27.3.208；其余 1:1 原样保留 |
| `d0` | [`d0/launch_online_dp.py`](./d0/launch_online_dp.py) | `root@pm-260f0007` · `dsv41_flash_test_p2d2-v1` · `dx_file_d0_1226.log:L4-L104` | 100 行 | 与蓝区 /mnt/share/dsv41_repro_1226 实跑文件 100% 逐字节一致（未修改） |
| `d0` | [`d0/run_dp_template.sh`](./d0/run_dp_template.sh) | `root@pm-260f0007` · `dsv41_flash_test_p2d2-v1` · `dx_file_d0_1226.log:L105-L207` | 101 行 | 仅适配 NIC_NAME="data0.173"、LOCAL_IP 直写本机数据面 IP（官方 v0.30.0 无 ip 命令）及 MODEL_PATH="/data01/DeepSeek-V4.1-Flash-1017-w8a8"；其余（含 no_proxy/LD_PRELOAD/全部 vllm 参数）1:1 原样保留 |
| `d0` | `proxy.sh` *(日志中无此文件)* | `root@pm-260f0007` · `dsv41_flash_test_p2d2-v1` · `dx_file_d0_1226.log:L208-L209` | 缺失 | `cat: proxy.sh: No such file or directory` |
| `d0` | `load_balance_proxy_server_example.py` *(日志中无此文件)* | `root@pm-260f0007` · `dsv41_flash_test_p2d2-v1` · `dx_file_d0_1226.log:L210-L211` | 缺失 | `cat: load_balance_proxy_server_example.py: No such file or directory` |
| `d0` | `meta.conf` *(日志中无此文件)* | `root@pm-260f0007` · `dsv41_flash_test_p2d2-v1` · `dx_file_d0_1226.log:L212-L213` | 缺失 | `cat: meta.conf: No such file or directory` |
| `d0` | [`d0/mmc-local-standalone.conf`](./d0/mmc-local-standalone.conf) | `root@pm-260f0007` · `dsv41_flash_test_p2d2-v1` · `dx_file_d0_1226.log:L214-L222` | 8 行 | 仅将 MetaService/ConfigStore IP 映射为蓝区 P0 数据面 IP 178.27.3.199；dram.size=100GB 等其余配置 1:1 原样保留 |
| `d0` | [`d0/memcache_standalone.py`](./d0/memcache_standalone.py) | `root@pm-260f0007` · `dsv41_flash_test_p2d2-v1` · `dx_file_d0_1226.log:L223-L236` | 13 行 | 与蓝区 /mnt/share/dsv41_repro_1226 实跑文件 100% 逐字节一致（未修改） |
| `d0` | [`d0/run_local_standalone.sh`](./d0/run_local_standalone.sh) | `root@pm-260f0007` · `dsv41_flash_test_p2d2-v1` · `dx_file_d0_1226.log:L237-L240` | 2 行 | 与蓝区 /mnt/share/dsv41_repro_1226 实跑文件 100% 逐字节一致（未修改） |
| `d1` | [`d1/server.sh`](./d1/server.sh) | `huawei_user@pm-260f0008` · `dsv41_flash_test_p2d2-v1` · `dx_file_d1_1226.log:L3-L4` | 1 行 | 仅将 --dp-address 映射为蓝区 D0 数据面 IP 178.27.3.208；其余 1:1 原样保留 |
| `d1` | [`d1/launch_online_dp.py`](./d1/launch_online_dp.py) | `huawei_user@pm-260f0008` · `dsv41_flash_test_p2d2-v1` · `dx_file_d1_1226.log:L5-L105` | 100 行 | 与蓝区 /mnt/share/dsv41_repro_1226 实跑文件 100% 逐字节一致（未修改） |
| `d1` | [`d1/run_dp_template.sh`](./d1/run_dp_template.sh) | `huawei_user@pm-260f0008` · `dsv41_flash_test_p2d2-v1` · `dx_file_d1_1226.log:L106-L208` | 101 行 | 仅适配 NIC_NAME="data0.173"、LOCAL_IP 直写本机数据面 IP（官方 v0.30.0 无 ip 命令）及 MODEL_PATH="/data01/DeepSeek-V4.1-Flash-1017-w8a8"；其余（含 no_proxy/LD_PRELOAD/全部 vllm 参数）1:1 原样保留 |
| `d1` | `proxy.sh` *(日志中无此文件)* | `huawei_user@pm-260f0008` · `dsv41_flash_test_p2d2-v1` · `dx_file_d1_1226.log:L210-L211` | 缺失 | `cat: proxy.sh: No such file or directory` |
| `d1` | [`d1/mmc-local-standalone.conf`](./d1/mmc-local-standalone.conf) | `huawei_user@pm-260f0008` · `dsv41_flash_test_p2d2-v1` · `dx_file_d1_1226.log:L212-L220` | 8 行 | 仅将 MetaService/ConfigStore IP 映射为蓝区 P0 数据面 IP 178.27.3.199；dram.size=100GB 等其余配置 1:1 原样保留 |
| `d1` | [`d1/memcache_standalone.py`](./d1/memcache_standalone.py) | `huawei_user@pm-260f0008` · `dsv41_flash_test_p2d2-v1` · `dx_file_d1_1226.log:L221-L234` | 13 行 | 与蓝区 /mnt/share/dsv41_repro_1226 实跑文件 100% 逐字节一致（未修改） |
| `d1` | [`d1/run_local_standalone.sh`](./d1/run_local_standalone.sh) | `huawei_user@pm-260f0008` · `dsv41_flash_test_p2d2-v1` · `dx_file_d1_1226.log:L235-L238` | 2 行 | 与蓝区 /mnt/share/dsv41_repro_1226 实跑文件 100% 逐字节一致（未修改） |

## 三、日志未 `cat` 但运行必需的补充文件（仅 1 个）

- **`mmc-local.conf`**（4 节点 `run_dp_template.sh` 均通过 `export MMC_LOCAL_CONFIG_PATH="$MEMCACHE_CONFIG_DIR/mmc-local.conf"` 读取，但 4 份 12/26 日志均漏 `cat`）：已从原 Word 附件原样补齐到蓝区 `/mnt/share/dsv41_repro_1226/{p0,p1,d0,d1}/mmc-local.conf`（`dram.size = 0GB`，IP 映射为 P0 数据面 `178.27.3.199`）。
