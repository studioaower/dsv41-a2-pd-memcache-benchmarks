#!/usr/bin/env bash
# Autonomous server-side runner executed directly on m2-03 (inside blue-zone LAN, zero Mac VPN dependency!)
# Requires /root/.kube/config_m209 (copied from m2-09) and deployer dir copied to /mnt/share/dsv41_034rc_1229_bench/deployer
# Runs:
#   1) Wait for currently-deploying dsv41-034rc-1229 (or fresh reset if WAIT_FIRST=0)
#   2) Exp 3/6: r3_c32_cold (c=32, 900s) + full K8s logs + t0/t1 metrics
#   3) Exp 4/6: r4_c32_warm (c=32, 900s, NO pod restart) + full K8s logs + t0/t1 metrics
#   4) Clean Cold Reset (delete & recreate dsv41-034rc-1229)
#   5) Exp 5/6: r5_c64_cold (c=64, 900s) + full K8s logs + t0/t1 metrics
#   6) Exp 6/6: r6_c64_warm (c=64, 900s, NO pod restart) + full K8s logs + t0/t1 metrics
set -euo pipefail

export KUBECONFIG="${KUBECONFIG:-/root/.kube_m209_tmp}"
NS="dsv41-034rc-1229"
TARGET_URL="http://179.170.2.2:31315"
OBS_URL="http://179.170.2.2:31317"
MODEL_NAME="dsv41"
WEIGHT_PATH="/mnt/weight/DeepSeek-V4.1-Flash-1017-w4a8"
WORK_ROOT="/mnt/share/dsv41_034rc_1229_bench"
DEPLOYER_DIR="${WORK_ROOT}/deployer"
WAIT_FIRST="${WAIT_FIRST:-1}"

log() { echo "[$(date -u '+%Y-%m-%dT%H:%M:%SZ')] $*"; }

wait_cluster_ready() {
  local run_smoke="${1:-1}"
  log "Waiting for ${NS} cluster ready (P=3/3, D=9/9, /v1/models P=1,D=1)..."
  for i in $(seq 1 90); do
    local models p_ready d_ready kvs_ip dram ctrl_patch ctrl_abort
    models=$(curl -fsS --max-time 3 --noproxy '*' "${TARGET_URL}/v1/models" 2>/dev/null || true)
    p_ready=$(kubectl -n "$NS" logs deploy/vllm-p0 2>/dev/null | grep -c "Application startup complete" || true)
    d_ready=$(kubectl -n "$NS" logs deploy/vllm-d0 2>/dev/null | grep -c "Application startup complete" || true)
    kvs_ip=$(kubectl -n "$NS" get pod -o wide 2>/dev/null | awk '/^mindie-motor-kv-store-/{print $6; exit}')
    dram=$(curl -fsS --max-time 3 --noproxy '*' "http://${kvs_ip}:50090/metrics" 2>/dev/null | awk '/^memcache_total_capacity_bytes\{medium="dram"\}/{print $2}' || echo "0")
    ctrl_patch=$(kubectl -n "$NS" logs deploy/mindie-motor-controller 2>/dev/null | grep -c "Patched NodeManagerApiClient" || true)
    ctrl_abort=$(kubectl -n "$NS" logs deploy/mindie-motor-controller 2>/dev/null | grep -c "abort it" || true)
    log "[wait iter=$i] P=${p_ready}/3 D=${d_ready}/9 DRAM=${dram} PATCH=${ctrl_patch} ABORT=${ctrl_abort} MODELS=${models}"
    if [ "$p_ready" -ge 3 ] && [ "$d_ready" -ge 9 ] && echo "$models" | grep -q '"p_instances_num":1' && echo "$models" | grep -q '"d_instances_num":1'; then
      log "CLUSTER READY! Sleeping 10s..."
      sleep 10
      if [ "$run_smoke" = "1" ]; then
        log "Sending 1-shot tiny E2E smoke test (timeout=300s for cold Triton compile)..."
        curl -fsS --max-time 300 --noproxy '*' -X POST "${TARGET_URL}/v1/chat/completions" \
          -H "Content-Type: application/json" \
          -d '{"model":"dsv41","messages":[{"role":"user","content":"Reply with exactly one word: READY"}],"max_tokens":16,"temperature":0}'
        echo ""
      fi
      return 0
    fi
    # Fallback recovery: if P=3 and D=9 are BOTH up, but controller somehow aborted them, bounce controller cleanly
    if [ "$p_ready" -ge 3 ] && [ "$d_ready" -ge 9 ] && [ "$ctrl_abort" -ge 1 ]; then
      log "WARN: P=3 & D=9 ready but controller aborted! Restarting controller pod to trigger reregister..."
      kubectl -n "$NS" delete pod -l app=mindie-motor-controller --grace-period=0 --force 2>/dev/null || true
      sleep 25
    fi
    sleep 20
  done
  log "ERROR: Cluster failed to become ready in 30 minutes!"
  return 1
}

reset_cluster() {
  log "=== COLD RESET: Deleting and redeploying namespace ${NS} ==="
  kubectl delete ns "$NS" --ignore-not-found --wait=true --timeout=180s || true
  for i in $(seq 1 30); do
    if ! kubectl get ns "$NS" >/dev/null 2>&1; then break; fi
    sleep 2
  done
  kubectl label node node-01 dsv41-034rc-1229=prefill --overwrite
  kubectl label node node-02 dsv41-034rc-1229=decode --overwrite
  (cd "$DEPLOYER_DIR" && python3 deploy.py --user_config_path ./user_config.json --env_config_path ./env.json --skip-check --nostep)
  sleep 10
  kubectl -n "$NS" get pods,svc -o wide
  wait_cluster_ready 1
}

snapshot_metrics() {
  local phase="$1" dst="$2" p0_ip="$3" p_ports="$4" kvs_ip="$5"
  {
    echo "=== SNAPSHOT ${phase} UTC=$(date -u '+%Y-%m-%dT%H:%M:%SZ') ==="
    kubectl -n "$NS" get pods,svc -o wide
    echo "--- MetaService :50090/metrics ---"
    curl -fsS --noproxy '*' "http://${kvs_ip}:50090/metrics" 2>&1 || true
    echo ""
    for p in $(echo "$p_ports" | tr ',' ' '); do
      echo "--- Prefill ${p0_ip}:${p}/metrics (prefix/kv/req) ---"
      curl -fsS --noproxy '*' "http://${p0_ip}:${p}/metrics" 2>/dev/null | grep -E "prefix_cache|external_prefix|kv_cache|num_requests|mooncake|ascend_store|e2e_request|time_to_first" || true
    done
    echo "--- Coordinator Obs ${OBS_URL}/metrics (render/kv/req) ---"
    curl -fsS --noproxy '*' "${OBS_URL}/metrics" 2>/dev/null | grep -iE "render|prefix|kv|request|error|fallback|latency|active" | head -n 120 || true
  } > "$dst"
}

run_one_bench() {
  local run_label="$1" conc="$2" dur="${3:-900.0}"
  local out_dir="${WORK_ROOT}/out/${run_label}"
  local proof_dir="${WORK_ROOT}/proof_logs/${run_label}"
  local exp_name="exp_034rc_mcv2_mmc_rust_${run_label}"
  rm -rf "$out_dir" "$proof_dir"
  mkdir -p "$out_dir" "$proof_dir"

  local p0_ip d0_ip kvs_ip p_ports p0_port0 p0_port1
  p0_ip=$(kubectl -n "$NS" get pod -o wide | awk '/^vllm-p0-/{print $6; exit}')
  d0_ip=$(kubectl -n "$NS" get pod -o wide | awk '/^vllm-d0-/{print $6; exit}')
  kvs_ip=$(kubectl -n "$NS" get pod -o wide | awk '/^mindie-motor-kv-store-/{print $6; exit}')
  p_ports=$(kubectl -n "$NS" exec deploy/vllm-p0 -- bash -lc "ps aux | grep -oE -- '--port [0-9]+' | awk '{print \$2}' | sort -n | uniq | tr '\n' ',' | sed 's/,$//'" 2>/dev/null || echo "10000,10002")
  p0_port0=$(echo "$p_ports" | cut -d',' -f1)
  p0_port1=$(echo "$p_ports" | cut -d',' -f2)

  log "=== [${run_label}] Starting c=${conc} dur=${dur}s (P0=${p0_ip}:${p_ports}, D0=${d0_ip}, KVS=${kvs_ip}) ==="
  snapshot_metrics "t0" "${proof_dir}/metrics_t0.txt" "$p0_ip" "$p_ports" "$kvs_ip"

  local env_extra=()
  [ -n "$kvs_ip" ] && env_extra+=(-e "METASERVICE_URL=http://${kvs_ip}:50090/metrics")
  [ -n "$p0_ip" ] && [ -n "$p0_port0" ] && env_extra+=(-e "P0_METRICS_URL=http://${p0_ip}:${p0_port0}")
  [ -n "$p0_ip" ] && [ -n "$p0_port1" ] && env_extra+=(-e "P1_METRICS_URL=http://${p0_ip}:${p0_port1}")

  docker run --rm --network host \
    -v "${WEIGHT_PATH}:/model:ro" \
    -v "${out_dir}:/work" \
    -e "EXP_NAME=${exp_name}" \
    -e "TARGET_URL=${TARGET_URL}" \
    -e "MODEL_NAME=${MODEL_NAME}" \
    -e "CONCURRENCY=${conc}" \
    -e "DURATION_SEC=${dur}" \
    "${env_extra[@]}" \
    dsv41-agentx-bench:v1 > "${proof_dir}/docker_stdout.log" 2>&1

  snapshot_metrics "t1" "${proof_dir}/metrics_t1.txt" "$p0_ip" "$p_ports" "$kvs_ip"

  log "[${run_label}] Collecting full K8s component logs..."
  kubectl -n "$NS" get pods,svc,cm,events -o wide > "${proof_dir}/k8s_state.txt" 2>&1 || true
  kubectl -n "$NS" logs deploy/mindie-motor-controller > "${proof_dir}/controller.log" 2>&1 || true
  kubectl -n "$NS" logs deploy/mindie-motor-coordinator -c mindie-motor-coordinator > "${proof_dir}/coordinator.log" 2>&1 || true
  kubectl -n "$NS" logs deploy/mindie-motor-coordinator -c vllm-render > "${proof_dir}/vllm_render_rust.log" 2>&1 || true
  kubectl -n "$NS" logs deploy/mindie-motor-kv-store > "${proof_dir}/kv_store_metaservice.log" 2>&1 || true
  kubectl -n "$NS" logs deploy/vllm-p0 > "${proof_dir}/vllm_p0.log" 2>&1 || true
  kubectl -n "$NS" logs deploy/vllm-d0 > "${proof_dir}/vllm_d0.log" 2>&1 || true
  kubectl -n "$NS" exec deploy/vllm-p0 -- cat /usr/local/Ascend/Motor/conf/mmc-local-inprocess.conf > "${proof_dir}/vllm_p0_mmc_local_inprocess.conf" 2>&1 || true
  kubectl -n "$NS" exec deploy/vllm-d0 -- cat /usr/local/Ascend/Motor/conf/mmc-local-inprocess.conf > "${proof_dir}/vllm_d0_mmc_local_inprocess.conf" 2>&1 || true

  log "[${run_label}] COMPLETE! Key metrics:"
  find "$out_dir" -name "agentx_summary.csv" -exec grep -E "Time to First Token|Inter Token Latency|Request Count|Request Error Rate|Total Token Throughput|Input Token Throughput|Output Token Throughput" {} +
  find "$out_dir" -name "metrics_delta.txt" -exec cat {} +
}

# === MAIN PIPELINE: Pair 2 (c=32 Cold/Warm) + Pair 3 (c=64 Cold/Warm) ===
if [ "$WAIT_FIRST" = "1" ]; then
  wait_cluster_ready 1
else
  reset_cluster
fi

run_one_bench "r3_c32_cold" 32 900.0
run_one_bench "r4_c32_warm" 32 900.0

reset_cluster

run_one_bench "r5_c64_cold" 64 900.0
run_one_bench "r6_c64_warm" 64 900.0

log "========================================================================"
log "ALL 4 REMAINING EXPERIMENTS (R3/R4 c=32 + R5/R6 c=64) COMPLETED!"
log "========================================================================"
touch "${WORK_ROOT}/ALL_DONE.flag"
