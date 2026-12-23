#!/usr/bin/env bash
#
# Eonlux OS - zram algorithm benchmark (lz4 vs zstd) inside the guest.
#
# Runs a single memory-pressure worker pinned to one CPU and records:
#   - elapsed / user / system time and maximum RSS
#   - zram compression statistics
#   - active swap devices
#   - vmstat samples
#   - kernel messages mentioning OOM kills
#
# Usage:
#   sudo ./benchmark-memory.sh [--timeout SECONDS] [--worker-mem PERCENT]
#
# Defaults: --timeout 60 --worker-mem 120%
# Results are stored under /var/log/eonlux/benchmark-<timestamp>.

set -euo pipefail

TIMEOUT=60
WORKER_MEM="120%"
ZRAM_DEFAULTS="/etc/default/zramswap"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --timeout) TIMEOUT="$2"; shift 2 ;;
        --worker-mem) WORKER_MEM="$2"; shift 2 ;;
        -h|--help)
            sed -n '2,18p' "$0"
            exit 0
            ;;
        *) echo "unknown option: $1" >&2; exit 1 ;;
    esac
done

require_root() {
    [[ ${EUID} -eq 0 ]] || { echo "run as root (sudo)." >&2; exit 1; }
}

require_root
command -v stress-ng >/dev/null || { echo "stress-ng is not installed" >&2; exit 1; }
command -v zramctl >/dev/null || { echo "zramctl is not installed" >&2; exit 1; }

OUTDIR="/var/log/eonlux/benchmark-$(date +%Y%m%d-%H%M%S)"
mkdir -p "${OUTDIR}"
ORIGINAL_ALGO=$(grep -E '^ALGO=' "${ZRAM_DEFAULTS}" 2>/dev/null | cut -d= -f2 || echo lz4)
ORIGINAL_ALGO=${ORIGINAL_ALGO:-lz4}

echo "Output directory: ${OUTDIR}"
echo "Timeout: ${TIMEOUT}s | Worker memory: ${WORKER_MEM} | Pinned to CPU 0"
echo "Original zram algorithm: ${ORIGINAL_ALGO}"

activate_zram() {
    local algo="$1"
    local active

    sed -i "s/^ALGO=.*/ALGO=${algo}/" "${ZRAM_DEFAULTS}"

    # zramswap stop tries to unload the zram module, which can fail while the
    # device still exists (module in use). Always swapoff first, tolerate the
    # stop error, then recreate zram0 so comp_algorithm can be changed cleanly.
    if swapon --show=NAME --noheadings | grep -qx '/dev/zram0'; then
        swapoff /dev/zram0
    fi
    systemctl stop zramswap.service 2>/dev/null || true

    # If zram0 survived the stop, remove it and add a fresh uninitialized
    # device via zram-control so the configured algorithm is accepted.
    if [[ -e /sys/block/zram0 ]]; then
        echo 0 > /sys/class/zram-control/hot_remove
        udevadm settle 2>/dev/null || sleep 1
    fi
    if [[ -e /sys/module/zram && ! -e /sys/block/zram0 ]]; then
        hot_id=$(cat /sys/class/zram-control/hot_add)
        udevadm settle 2>/dev/null || sleep 1
        for _ in 1 2 3 4 5; do
            [[ -e "/dev/zram${hot_id}" ]] && break
            sleep 1
        done
    fi
    systemctl reset-failed zramswap.service 2>/dev/null || true
    systemctl start zramswap.service

    active=$(sed -n 's/.*\[\([^]]*\)\].*/\1/p' /sys/block/zram0/comp_algorithm)
    if [[ "${active}" != "${algo}" ]]; then
        echo "ERROR: zram active algorithm is '${active}', expected '${algo}'" >&2
        return 1
    fi
    if ! swapon --show=NAME --noheadings | grep -qx '/dev/zram0'; then
        echo "ERROR: /dev/zram0 is not active as swap" >&2
        return 1
    fi
}

restore_zram() {
    activate_zram "${ORIGINAL_ALGO}" || true
}
trap restore_zram EXIT

for algo in lz4 zstd; do
    echo
    echo "=== Benchmarking zram with ${algo} ==="

    activate_zram "${algo}"

    # Let the zram device settle, then drop caches so the workload has to
    # fault pages in and out instead of measuring page-cache reuse.
    sleep 2
    sync
    echo 3 > /proc/sys/vm/drop_caches

    zramctl > "${OUTDIR}/zramctl-before-${algo}.txt"
    swapon --show > "${OUTDIR}/swapon-before-${algo}.txt"
    free -m > "${OUTDIR}/free-before-${algo}.txt"

    start_iso=$(date -Iseconds)
    vmstat 5 "$((TIMEOUT / 5 + 2))" > "${OUTDIR}/vmstat-${algo}.txt" &
    vmstat_pid=$!

    /usr/bin/time -v -o "${OUTDIR}/time-${algo}.txt" \
        taskset -c 0 stress-ng --vm 1 --vm-bytes "${WORKER_MEM}" --vm-keep \
        --timeout "${TIMEOUT}s" --metrics-brief \
        > "${OUTDIR}/stress-${algo}.log" 2>&1 || true

    wait "${vmstat_pid}" 2>/dev/null || true

    zramctl > "${OUTDIR}/zramctl-after-${algo}.txt"
    swapon --show > "${OUTDIR}/swapon-after-${algo}.txt"
    free -m > "${OUTDIR}/free-after-${algo}.txt"
    journalctl -k --since "${start_iso}" > "${OUTDIR}/kernel-${algo}.txt" 2>/dev/null || true
    if grep -qiE 'out of memory|oom-kill|killed process' "${OUTDIR}/kernel-${algo}.txt"; then
        echo "OOM KILL DETECTED during ${algo} run" | tee "${OUTDIR}/oom-${algo}.txt"
    else
        echo "no OOM kill detected during ${algo} run" | tee "${OUTDIR}/oom-${algo}.txt"
    fi

    echo "elapsed: $(grep -E 'Elapsed \(wall clock\)' "${OUTDIR}/time-${algo}.txt" || true)"
    echo "zram after:"
    cat "${OUTDIR}/zramctl-after-${algo}.txt"
    echo "swap after:"
    cat "${OUTDIR}/swapon-after-${algo}.txt"
    echo
done

restore_zram
trap - EXIT

echo
echo "Benchmark finished. Results: ${OUTDIR}"
echo "Compare time-*.txt and zramctl-after-*.txt to choose lz4 or zstd."
