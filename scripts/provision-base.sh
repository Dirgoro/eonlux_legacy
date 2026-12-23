#!/usr/bin/env bash
#
# Eonlux OS - base provisioning for the legacy development VM.
#
# This script is idempotent. It configures:
#   - APT components (contrib, non-free, non-free-firmware)
#   - zram with 75% of RAM, lz4, priority 100
#   - a 4 GiB /swapfile with priority 10
#   - zswap disabled and the initial Eonlux memory sysctls
#   - LightDM autologin for the development user
#   - fixed 1024x600 display on the VirtualBox development VM (LightDM)
#   - pt-BR / ABNT2 keyboard and locale
#   - SSH service and an optional public key for the development user
#
# Usage:
#   sudo ./provision-base.sh
#   sudo ./provision-base.sh --revert-memory
#
# The script is meant to run inside the Debian 13 guest, as root.
# It does not install the XFCE task; the unattended installer does that.

set -euo pipefail

readonly SCRIPT_NAME="${0##*/}"
readonly EONLUX_USER="${EONLUX_USER:-eonlux}"
readonly SWAPFILE="/swapfile"
readonly SWAP_SIZE_MB=4096
readonly ZRAM_PERCENT=75
readonly ZRAM_ALGO="lz4"
readonly ZRAM_PRIORITY=100
readonly DISK_SWAP_PRIORITY=10
readonly SYSCTL_FILE="/etc/sysctl.d/90-eonlux-memory.conf"
readonly GRUB_FILE="/etc/default/grub"
readonly ZRAM_DEFAULTS="/etc/default/zramswap"
readonly AUTOLOGIN_FILE="/etc/lightdm/lightdm.conf.d/50-eonlux-autologin.conf"
readonly VM_DISPLAY_SCRIPT="/usr/local/sbin/eonlux-vm-display-setup"
readonly VM_DISPLAY_LIGHTDM="/etc/lightdm/lightdm.conf.d/60-eonlux-display.conf"
readonly VM_DISPLAY_AUTOSTART="/etc/xdg/autostart/eonlux-vm-display-session.desktop"
readonly VM_DISPLAY_MODE_NAME="1024x600_60.00"
readonly VM_DISPLAY_MODELINE="49.00 1024 1064 1168 1312 600 603 613 624 -hsync +vsync"
readonly SSH_PUBKEY="/tmp/eonlux-dev-legacy.pub"

log()  { printf '\n==> %s\n' "$*"; }
warn() { printf '\n!!  %s\n' "$*" >&2; }
die()  { printf '\nXX  %s\n' "$*" >&2; exit 1; }

require_root() {
    [[ ${EUID} -eq 0 ]] || die "run this script as root (sudo)."
}

backup_once() {
    local file="$1"
    if [[ -f "${file}" && ! -f "${file}.eonlux-backup" ]]; then
        cp -a "${file}" "${file}.eonlux-backup"
    fi
}

apt_components() {
    log "Enabling Debian components (contrib, non-free, non-free-firmware)"
    local changed=0

    if [[ -f /etc/apt/sources.list.d/debian.sources ]]; then
        local needs_fix=0 line
        while IFS= read -r line; do
            [[ "${line}" == "Components: main contrib non-free non-free-firmware" ]] || needs_fix=1
        done < <(grep '^Components:' /etc/apt/sources.list.d/debian.sources || true)
        if [[ ${needs_fix} -eq 1 ]]; then
            sed -i -E 's/^Components:.*/Components: main contrib non-free non-free-firmware/' \
                /etc/apt/sources.list.d/debian.sources
            changed=1
        fi
    fi

    if [[ -f /etc/apt/sources.list ]]; then
        if grep -qE '^deb ' /etc/apt/sources.list && \
           grep -E '^deb ' /etc/apt/sources.list | grep -vqE '(^|[[:space:]])contrib([[:space:]]|$)'; then
            sed -i -E '/^deb /{/(^|[[:space:]])contrib([[:space:]]|$)/! s/$/ contrib non-free non-free-firmware/}' \
                /etc/apt/sources.list
            changed=1
        fi
    fi

    if [[ ${changed} -eq 1 ]]; then
        apt-get update
    fi
}

install_packages() {
    log "Installing base packages"
    DEBIAN_FRONTEND=noninteractive apt-get install -y \
        zram-tools stress-ng sysstat curl ca-certificates alsa-utils firefox-esr
}

configure_zram() {
    log "Configuring zram: ${ZRAM_PERCENT}% of RAM, ${ZRAM_ALGO}, priority ${ZRAM_PRIORITY}"
    backup_once "${ZRAM_DEFAULTS}"

    local desired changed=0
    desired="# Eonlux OS memory profile (managed by provision-base.sh)
ALGO=${ZRAM_ALGO}
PERCENT=${ZRAM_PERCENT}
PRIORITY=${ZRAM_PRIORITY}"
    if [[ ! -f "${ZRAM_DEFAULTS}" || "$(cat "${ZRAM_DEFAULTS}")" != "${desired}" ]]; then
        printf '%s\n' "${desired}" > "${ZRAM_DEFAULTS}"
        changed=1
    fi

    systemctl enable zramswap.service >/dev/null
    local active_algo active_prio restart=0
    active_algo=$(sed -n 's/.*\[\([^]]*\)\].*/\1/p' /sys/block/zram0/comp_algorithm 2>/dev/null || true)
    active_prio=$(awk '$1 == "/dev/zram0" { print $5 }' /proc/swaps 2>/dev/null || true)
    if [[ "${active_algo}" != "${ZRAM_ALGO}" || "${active_prio}" != "${ZRAM_PRIORITY}" ]]; then
        restart=1
    fi
    if [[ ${changed} -eq 1 || ${restart} -eq 1 ]] || ! systemctl is-active --quiet zramswap.service; then
        systemctl restart zramswap.service
    fi

    if ! swapon --show=NAME --noheadings | grep -qx '/dev/zram0'; then
        die "zram0 was not activated; check 'systemctl status zramswap.service'."
    fi
}

disable_other_disk_swap() {
    log "Disabling non-zram swap devices (the Eonlux disk swap is ${SWAPFILE})"
    local dev
    while read -r dev; do
        [[ -z "${dev}" ]] && continue
        [[ "${dev}" == /dev/zram* ]] && continue
        swapoff "${dev}" || warn "could not swapoff ${dev}"
    done < <(swapon --show=NAME --noheadings)
}

configure_swapfile() {
    log "Configuring ${SWAP_SIZE_MB} MiB swapfile at ${SWAPFILE} (priority ${DISK_SWAP_PRIORITY})"

    local wanted_bytes=$((SWAP_SIZE_MB * 1024 * 1024))
    local current_bytes=0
    [[ -f "${SWAPFILE}" ]] && current_bytes=$(stat -c%s "${SWAPFILE}")

    if [[ ${current_bytes} -ne ${wanted_bytes} ]]; then
        swapoff "${SWAPFILE}" 2>/dev/null || true
        rm -f "${SWAPFILE}"
        if ! fallocate -l "${SWAP_SIZE_MB}M" "${SWAPFILE}" 2>/dev/null; then
            dd if=/dev/zero of="${SWAPFILE}" bs=1M count="${SWAP_SIZE_MB}" status=progress
        fi
        chmod 600 "${SWAPFILE}"
        mkswap "${SWAPFILE}" >/dev/null
    fi

    chmod 600 "${SWAPFILE}"
    if ! swapon --show=NAME --noheadings | grep -qx "${SWAPFILE}"; then
        swapon --priority "${DISK_SWAP_PRIORITY}" "${SWAPFILE}"
    fi
}

configure_fstab() {
    log "Updating /etc/fstab (keep only the Eonlux swapfile as disk swap)"
    backup_once /etc/fstab

    # Comment out other swap entries once, preserving the original text.
    awk '
        /^[[:space:]]*#/ { print; next }
        NF >= 3 && $3 == "swap" && $1 != "/swapfile" {
            print "# eonlux-disabled: " $0
            next
        }
        { print }
    ' /etc/fstab > /etc/fstab.eonlux-new
    mv /etc/fstab.eonlux-new /etc/fstab

    if ! grep -qE "^${SWAPFILE}[[:space:]]" /etc/fstab; then
        printf '%s none swap sw,pri=%s 0 0\n' "${SWAPFILE}" "${DISK_SWAP_PRIORITY}" >> /etc/fstab
    fi

    chmod 644 /etc/fstab
}

configure_zswap() {
    log "Disabling zswap (kernel parameter and current boot)"
    if [[ -w /sys/module/zswap/parameters/enabled ]]; then
        echo 0 > /sys/module/zswap/parameters/enabled || true
    fi

    if ! grep -q 'zswap.enabled=0' "${GRUB_FILE}"; then
        backup_once "${GRUB_FILE}"
        sed -i -E 's/^(GRUB_CMDLINE_LINUX_DEFAULT=")([^"]*)(")/\1\2 zswap.enabled=0\3/' "${GRUB_FILE}"
        update-grub
    fi
}

configure_sysctl() {
    log "Writing Eonlux memory sysctls"
    cat > "${SYSCTL_FILE}" <<'EOF'
# Eonlux OS initial memory profile.
# swappiness above 100 tells the kernel to prefer zram over the disk swap.
vm.swappiness = 150
vm.page-cluster = 0
EOF
    sysctl --system >/dev/null
}

configure_autologin() {
    log "Configuring LightDM autologin for ${EONLUX_USER}"
    getent group autologin >/dev/null || groupadd autologin
    usermod -aG autologin "${EONLUX_USER}"

    install -d -m 755 /etc/lightdm/lightdm.conf.d
    cat > "${AUTOLOGIN_FILE}" <<EOF
[Seat:*]
autologin-user=${EONLUX_USER}
autologin-user-timeout=0
EOF
}

configure_vm_display() {
    log "Configuring fixed 1024x600 display for the VirtualBox development VM"
    if ! grep -qi 'virtualbox' /sys/class/dmi/id/product_name 2>/dev/null; then
        warn "not running on a VirtualBox VM; skipping fixed 1024x600 display setup."
        return
    fi

    mkdir -p "$(dirname "${VM_DISPLAY_SCRIPT}")"
    cat > "${VM_DISPLAY_SCRIPT}" <<EOF
#!/bin/sh
# Eonlux OS - fixed 1024x600 display for the VirtualBox development VM.
# Without arguments: called by LightDM (display-setup-script) on X startup.
# With --session: called by the XFCE autostart to ensure xfdesktop redraws at
# the custom mode and the VirtualBox framebuffer is awake.
set -eu
MODE_NAME="${VM_DISPLAY_MODE_NAME}"
MODELINE="${VM_DISPLAY_MODELINE}"
SESSION=0
OUTPUT=""
for arg in "\$@"; do
    case "\${arg}" in
        --session) SESSION=1 ;;
        *) OUTPUT="\${arg}" ;;
    esac
done
if [ -z "\${OUTPUT}" ]; then
    OUTPUT=\$(xrandr --query 2>/dev/null | awk '/ connected/{print \$1; exit}')
fi
[ -n "\${OUTPUT}" ] || exit 0
if [ "\${SESSION}" = "1" ]; then
    sleep 3
    xrandr --output "\${OUTPUT}" --mode 1024x768 2>/dev/null || true
    sleep 0.2
    xrandr --output "\${OUTPUT}" --mode "\${MODE_NAME}" 2>/dev/null || true
    xset dpms force on 2>/dev/null || true
    xset s reset 2>/dev/null || true
    exit 0
fi
xrandr --newmode "\${MODE_NAME}" \${MODELINE} 2>/dev/null || true
xrandr --addmode "\${OUTPUT}" "\${MODE_NAME}" 2>/dev/null || true
xrandr --output "\${OUTPUT}" --mode "\${MODE_NAME}"
EOF
    chmod 755 "${VM_DISPLAY_SCRIPT}"

    install -d -m 755 /etc/lightdm/lightdm.conf.d
    cat > "${VM_DISPLAY_LIGHTDM}" <<EOF
[Seat:*]
display-setup-script=${VM_DISPLAY_SCRIPT}
EOF

    install -d -m 755 /etc/xdg/autostart
    cat > "${VM_DISPLAY_AUTOSTART}" <<EOF
[Desktop Entry]
Type=Application
Name=Eonlux VM display mode
Comment=Fixes the 1024x600 display for the VirtualBox development VM
Exec=${VM_DISPLAY_SCRIPT} --session
Terminal=false
NoDisplay=true
OnlyShowIn=XFCE;
EOF
}

configure_keyboard_locale() {
    log "Configuring ABNT2 keyboard and pt-BR locale"
    backup_once /etc/default/keyboard
    cat > /etc/default/keyboard <<'EOF'
XKBMODEL="pc105"
XKBLAYOUT="br"
XKBVARIANT="abnt2"
XKBOPTIONS=""
BACKSPACE="guess"
EOF

    if command -v localectl >/dev/null 2>&1; then
        localectl set-x11-keymap br abnt2 || warn "localectl could not set the keymap"
    fi
    if command -v dpkg-reconfigure >/dev/null 2>&1; then
        DEBIAN_FRONTEND=noninteractive dpkg-reconfigure keyboard-configuration || true
    fi

    sed -i 's/^# *\(pt_BR.UTF-8 UTF-8\)/\1/' /etc/locale.gen
    locale-gen
    backup_once /etc/default/locale
    cat > /etc/default/locale <<'EOF'
LANG=pt_BR.UTF-8
LANGUAGE=pt_BR:pt:en
LC_TIME=pt_BR.UTF-8
EOF
}

configure_ssh() {
    log "Enabling SSH and installing the development public key (if present)"
    systemctl enable --now ssh

    if [[ -f "${SSH_PUBKEY}" ]]; then
        install -d -m 700 -o "${EONLUX_USER}" -g "${EONLUX_USER}" "/home/${EONLUX_USER}/.ssh"
        touch "/home/${EONLUX_USER}/.ssh/authorized_keys"
        if ! grep -qxF "$(cat "${SSH_PUBKEY}")" "/home/${EONLUX_USER}/.ssh/authorized_keys"; then
            cat "${SSH_PUBKEY}" >> "/home/${EONLUX_USER}/.ssh/authorized_keys"
        fi
        chown "${EONLUX_USER}:${EONLUX_USER}" "/home/${EONLUX_USER}/.ssh/authorized_keys"
        chmod 600 "/home/${EONLUX_USER}/.ssh/authorized_keys"
    else
        warn "no public key at ${SSH_PUBKEY}; password authentication remains available."
    fi
}

show_memory_state() {
    log "Memory state"
    zramctl || true
    echo
    swapon --show
    echo
    sysctl vm.swappiness vm.page-cluster
    echo
    grep -o 'zswap.enabled=[01]' /proc/cmdline || warn "zswap.enabled=0 is not active until the next reboot."
}

revert_memory() {
    log "Reverting Eonlux memory configuration"
    swapoff "${SWAPFILE}" 2>/dev/null || true

    if [[ -f /etc/fstab ]]; then
        sed -i "\|^${SWAPFILE}[[:space:]]|d" /etc/fstab
        sed -i 's/^# eonlux-disabled: //' /etc/fstab
    fi

    systemctl disable --now zramswap.service 2>/dev/null || true
    if [[ -f "${ZRAM_DEFAULTS}.eonlux-backup" ]]; then
        mv -f "${ZRAM_DEFAULTS}.eonlux-backup" "${ZRAM_DEFAULTS}"
    else
        rm -f "${ZRAM_DEFAULTS}"
    fi

    rm -f "${SYSCTL_FILE}"
    sysctl --system >/dev/null || true

    if [[ -f "${GRUB_FILE}" ]] && grep -q 'zswap.enabled=0' "${GRUB_FILE}"; then
        sed -i -E 's/ ?zswap\.enabled=0//g' "${GRUB_FILE}"
        update-grub || true
    fi

    rm -f "${SWAPFILE}"
    swapon -a 2>/dev/null || true

    log "Memory configuration reverted. Reboot to clear the kernel parameter."
    show_memory_state
}

main() {
    require_root

    case "${1:-}" in
        --revert-memory)
            revert_memory
            ;;
        --help|-h)
            sed -n '2,28p' "$0"
            ;;
        "")
            apt_components
            install_packages
            configure_zram
            disable_other_disk_swap
            configure_swapfile
            configure_fstab
            configure_zswap
            configure_sysctl
            configure_autologin
            configure_vm_display
            configure_keyboard_locale
            configure_ssh
            show_memory_state
            if grep -q 'zswap.enabled=0' /proc/cmdline; then
                log "Base provisioning complete. zswap.enabled=0 is active."
            else
                log "Base provisioning complete. Reboot to activate zswap.enabled=0."
            fi
            ;;
        *)
            die "unknown option: $1 (use --help)"
            ;;
    esac
}

main "$@"
