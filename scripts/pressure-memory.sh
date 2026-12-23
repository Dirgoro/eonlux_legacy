#!/usr/bin/env bash
#
# Eonlux OS - synthetic memory pressure test (zram + disk swap) in the guest.
#
# Runs one stress-ng vm worker pinned to CPU 0 while sampling zram, swap and
# memory usage, then checks for OOM kills. Used to validate that zram is used
# first, disk swap only receives pages when zram fills, and the system stays
# alive without sustained thrashing.
#
# Usage:
#   sudo ./pressure-memory.sh [--duration SECONDS] [--vm-bytes VALUE] [--label NAME]
#
# Defaults: --duration 45 --vm-bytes 150% --label pressure
# Results are stored under /var/log/eonlux/pressure-<timestamp>-<label>.

set -euo pipefail

DURATION=45
VM_BYTES="150%"
LABEL="pressure"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --duration) DURATION="$2"; shift 2 ;;
        --vm-bytes) VM_BYTES="$2"; shift 2 ;;
        --label) LABEL="$2"; shift 2 ;;
        -h|--help)
            sed -n '2,18p' "$0"
            exit 0
            ;;
        *) echo "unknown option: $1" >&2; exit 1 ;;
    esac
done

[[ ${EUID} -eq 0 ]] || { echo "run as root (sudo)." >&2; exit 1; }
command -v stress-ng >/dev/null || { echo "stress-ng is not installed" >&2; exit 1; }
command -v zramctl >/dev/null || { echo "zramctl is not installed" >&2; exit 1; }
[[ -r /sys/block/zram0/mm_stat ]] || { echo "zram0 is not active" >&2; exit 1; }

OUTDIR="/var/log/eonlux/pressure-$(date +%Y%m%d-%H%M%S)-${LABEL}"
mkdir -p "${OUTDIR}"

read -r SWAP_TOTAL_KIB SWAP_FREE_KIB ZRAM_TOTAL_KIB ZRAM_USED_KIB <<<"$(awk '
    $1 == "/proc/swaps" { next }
    $1 == "/swapfile" { sf = $4 }
    $1 == "/dev/zram0" { zt = $3; zu = $4 }
    END { printf "%d %d %d %d\n", sf + 0, 4194304 - (sf + 0), zt + 0, zu + 0 }
' /proc/swaps)"

echo "Output directory: ${OUTDIR}"
echo "Duration: ${DURATION}s | Worker memory: ${VM_BYTES} | Pinned to CPU 0"
echo "Label: ${LABEL}"
echo "Swap baseline: zram0=${ZRAM_USED_KIB} KiB used of ${ZRAM_TOTAL_KIB} KiB; /swapfile=${SWAP_TOTAL_KIB} KiB used"

{
    echo "===== date ====="; date -Is
    echo "===== cmdline ====="; cat /proc/cmdline
    echo "===== free-before ====="; free -m
    echo "===== zramctl-before ====="; LANG=C zramctl
    echo "===== swapon-before ====="; LANG=C swapon --show
    echo "===== sysctl ====="; sysctl vm.swappiness vm.page-cluster 2>&1 || true
} > "${OUTDIR}/before.txt"

stop_file="${OUTDIR}/.monitor-stop"
: > "${stop_file}"

sample() {
    local ts zram_data zram_compr zram_mem sf_used zram_used mem_avail
    ts=$(date +%H:%M:%S)
    read -r zram_data zram_compr zram_mem <<<"$(awk '{print $1, $2, $3}' /sys/block/zram0/mm_stat)"
    read -r sf_used zram_used <<<"$(awk '
        $1 == "/proc/swaps" { next }
        $1 == "/swapfile" { sf = $4 }
        $1 == "/dev/zram0" { zu = $4 }
        END { printf "%d %d\n", sf + 0, zu + 0 }
    ' /proc/swaps)"
    mem_avail=$(awk '/^MemAvailable:/{print int($2/1024)}' /proc/meminfo)
    printf '%s swapfile_used_kib=%s zram_used_kib=%s zram_data_bytes=%s zram_compr_bytes=%s zram_mem_used_bytes=%s mem_available_mb=%s\n' \
        "${ts}" "${sf_used}" "${zram_used}" "${zram_data}" "${zram_compr}" "${zram_mem}" "${mem_avail}"
}

monitor_loop() {
    while [[ -e "${stop_file}" ]]; do
        sample
        sleep 2
    done
}
monitor_loop > "${OUTDIR}/samples.txt" 2>&1 &
monitor_pid=$!

vmstat 2 "$((DURATION / 2 + 4))" > "${OUTDIR}/vmstat.txt" 2>&1 &
vmstat_pid=$!

start_iso=$(date -Iseconds)
/usr/bin/time -v -o "${OUTDIR}/time.txt" \
    taskset -c 0 stress-ng --vm 1 --vm-bytes "${VM_BYTES}" --vm-keep \
    --timeout "${DURATION}s" --metrics-brief \
    > "${OUTDIR}/stress.log" 2>&1 &
stress_pid=$!

# Keep a small foreground heartbeat so the wrapper stays responsive while the
# worker runs, and detect if stress-ng dies early.
while kill -0 "${stress_pid}" 2>/dev/null; do
    sleep 2
done
wait "${stress_pid}" || true

rm -f "${stop_file}"
wait "${monitor_pid}" 2>/dev/null || true
wait "${vmstat_pid}" 2>/dev/null || true

{
    echo "===== date ====="; date -Is
    echo "===== free-after ====="; free -m
    echo "===== zramctl-after ====="; LANG=C zramctl
    echo "===== swapon-after ====="; LANG=C swapon --show
    echo "===== desktop ====="
    pgrep -a -u eonlux xfdesktop || true
    pgrep -a -u eonlux xfwm4 || true
} > "${OUTDIR}/after.txt"

journalctl -k --since "${start_iso}" > "${OUTDIR}/kernel.txt" 2>&1 || true
if grep -qiE 'out of memory|oom-kill|killed process' "${OUTDIR}/kernel.txt"; then
    OOM="OOM KILL DETECTED"
    echo "${OOM}" > "${OUTDIR}/oom.txt"
else
    OOM="no OOM kill detected"
    echo "${OOM}" > "${OUTDIR}/oom.txt"
fi

sample_field() {
    local field="$1"
    awk -F"${field}=" -v field="${field}" '
        NF > 1 && $2 ~ /^[0-9]/ {
            split($2, a, " ")
            v = a[1] + 0
            if (field == "mem_available_mb") {
                if (min == "" || v < min) min = v
            } else if (v > max) {
                max = v
            }
        }
        END {
            if (field == "mem_available_mb") print (min == "" ? 0 : min)
            else print max + 0
        }
    ' "${OUTDIR}/samples.txt"
}

max_swapfile=$(sample_field "swapfile_used_kib")
max_zram_kib=$(sample_field "zram_used_kib")
max_zram_data=$(sample_field "zram_data_bytes")
max_zram_compr=$(sample_field "zram_compr_bytes")
min_avail_mb=$(sample_field "mem_available_mb")

echo "Result: ${OOM}"
echo "Peak /swapfile used: ${max_swapfile} KiB"
echo "Peak zram0 swap used: ${max_zram_kib} KiB (data=${max_zram_data} bytes, compressed=${max_zram_compr} bytes)"
echo "Minimum MemAvailable: ${min_avail_mb} MiB"
echo "Elapsed: $(grep -E 'Elapsed \(wall clock\)' "${OUTDIR}/time.txt" || true)"
grep -E 'stress-ng: (metrc|info).*(vm |passed|failed)' "${OUTDIR}/stress.log" | tail -5 || true
echo "Results: ${OUTDIR}"
