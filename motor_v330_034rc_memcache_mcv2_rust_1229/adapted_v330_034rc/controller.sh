#!/bin/bash
# Copyright (c) Huawei Technologies Co., Ltd. 2025-2026. All rights reserved.
# MindIE is licensed under Mulan PSL v2.
# You can use this software according to the terms and conditions of the Mulan PSL v2.
# You may obtain a copy of the Mulan PSL v2 at:
#         http://license.coscl.org.cn/MulanPSL2
# THIS SOFTWARE IS PROVIDED ON AN "AS IS" BASIS, WITHOUT WARRANTIES OF ANY KIND,
# EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO NON-INFRINGEMENT,
# MERCHANTABILITY OR FIT FOR A PARTICULAR PURPOSE.
# See the Mulan PSL v2 for more details.

if [ "$ROLE" != "controller" ]; then
    echo "Error: This script is for controller role only. Current ROLE=$ROLE"
    exit 1
fi

set_controller_env

NODEPORT_WARN_FILE="${CONFIGMAP_PATH}/nodeport_conflict_controller.txt"
if [ -f "$NODEPORT_WARN_FILE" ] && [ -s "$NODEPORT_WARN_FILE" ]; then
    echo "========== [NodePort] CONFLICT WARNING =========="
    cat "$NODEPORT_WARN_FILE"
    echo "================================================="
fi

# not necessary if no ccae
python3 -m ccae_reporter.run Controller &

# Start the reporter before setting Motor's derived log path so it does not inherit it.
setup_log_paths --role controller || exit 1

# Fix MindIE-Motor v3.3.0 bug: NodeManagerApiClient.send_start_command uses SafeHTTPSClient
# default timeout=5s, which times out while NodeManager spawns DP=8 vllm processes and then
# causes HTTP 500 "already running with a different launch spec" on retries.
python3 -c '
import pathlib, motor.controller.api_client.node_manager_api_client as m
p = pathlib.Path(m.__file__)
s = p.read_text(encoding="utf-8")
old = "client = SafeHTTPSClient(**client_args)\n            client.post(\n                \"/node-manager/start\","
new = "client = SafeHTTPSClient(**client_args, timeout=60)\n            client.post(\n                \"/node-manager/start\","
if old in s:
    p.write_text(s.replace(old, new, 1), encoding="utf-8")
    print("[controller.sh] Patched NodeManagerApiClient.send_start_command timeout=60s")
'

python3 -m motor.controller.main --config "$USER_CONFIG_PATH"
