#!/usr/bin/env bash
#
# Eonlux OS - collect base evidence inside the Debian 13 guest.
#
# Usage:
#   sudo ./collect-metrics.sh [OUTPUT_DIR]
#
# The output is plain text so it can be reviewed and stored under
# tests/evidence/fase-01/ in the repository.

set -uo pipefail

OUT="${1:-/tmp/eonlux-metrics}"
mkdir -p "${OUT}"

section() { printf '\n===== %s =====\n' "$1"; }

{
    section "date"
    date -Is

    section "os-release"
    cat /etc/os-release

    section "kernel"
    uname -a

    section "kernel-cmdline"
    cat /proc/cmdline

    section "hardware"
    lscpu

    section "memory"
    free -m

    section "zram"
    zramctl || true

    section "swap"
    swapon --show --bytes || true

    section "sysctl"
    sysctl vm.swappiness vm.page-cluster 2>&1 || true

    section "zswap"
    if [[ -r /sys/module/zswap/parameters/enabled ]]; then
        cat /sys/module/zswap/parameters/enabled
    else
        echo "zswap parameter not present"
    fi

    section "fstab"
    cat /etc/fstab

    section "failed-units"
    systemctl --failed --no-pager || true

    section "boot-time"
    systemd-analyze || true

    section "boot-blame-top20"
    systemd-analyze blame 2>/dev/null | head -20 || true

    section "services"
    systemctl is-enabled lightdm ssh zramswap 2>&1 || true
    systemctl is-active lightdm ssh zramswap 2>&1 || true

    section "versions"
    dpkg-query -W -f='${Package}\t${Version}\t${Status}\n' \
        linux-image-amd64 xfce4 xfce4-session lightdm zram-tools \
        virtualbox-guest-utils virtualbox-guest-x11 openssh-server \
        network-manager thunar firefox-esr 2>&1 || true

    section "idle-cpu-sample"
    vmstat 1 4 || true

    section "top-processes"
    ps -eo pid,comm,rss,%cpu --sort=-rss | head -15

    section "disk"
    df -hT /
    lsblk -o NAME,SIZE,FSTYPE,MOUNTPOINTS

    section "network"
    ip -brief address 2>&1 || true
    ip route 2>&1 || true

    section "xrandr"
    DISPLAY=:0 XAUTHORITY="/home/eonlux/.Xauthority" xrandr 2>&1 || true

    section "journal-errors-this-boot"
    journalctl -p 3 -b --no-pager 2>&1 | tail -80 || true
} > "${OUT}/metrics.txt" 2>&1

echo "Wrote ${OUT}/metrics.txt"
