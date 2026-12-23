#!/usr/bin/env bash
# Gera a ISO live-hybrid de desenvolvimento do Eonlux OS (Fase 3 / preview):
#   GRUB/UEFI + Syslinux/BIOS, Debian 13 (Trixie) + XFCE, pacotes eonlux-boot
#   e eonlux-plymouth, tema Plymouth Loading 1, zram lz4 + sysctl de memoria.
#
# Uso (como root em Debian 13 com live-build e dependencias instaladas):
#   bash build/scripts/build-eonlux-iso.sh [--skip-packages]
#
# Saida:
#   build/out/eonlux-0.1.0-alpha1-amd64.iso
#   build/out/SHA256SUMS
#   build/out/iso-build.log
#
# Observacao: e uma ISO de desenvolvimento da Fase 3. O instalador Calamares
# e o tema GRUB da midia live entram na Fase 13 (docs/02-roadmap-fases.md).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LIVE_CFG="${ROOT}/build/live-build"
OUT_DIR="${ROOT}/build/out"
WORK="${EONLUX_LB_WORK:-${OUT_DIR}/live-build}"
LOG="${OUT_DIR}/iso-build.log"
VERSION="0.1.0~alpha1-1"
ISO_VERSION="0.1.0-alpha1"
ISO_FILE="eonlux-${ISO_VERSION}-amd64.iso"
BINARY_NAMES=(eonlux-boot eonlux-plymouth)

SKIP_PACKAGES=0
for arg in "$@"; do
  case "${arg}" in
    --skip-packages) SKIP_PACKAGES=1 ;;
    -h|--help)
      sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *) echo "ERRO: argumento desconhecido: ${arg}" >&2; exit 2 ;;
  esac
done

[[ ${EUID} -eq 0 ]] || { echo "ERRO: execute como root (live-build exige root)." >&2; exit 1; }
for tool in lb debootstrap xorriso mksquashfs dpkg-deb python3; do
  command -v "${tool}" >/dev/null 2>&1 || {
    echo "ERRO: ferramenta ausente: ${tool}. Instale live-build, debootstrap, xorriso, squashfs-tools, dpkg-dev e python3." >&2
    exit 1
  }
done
[[ -f "${LIVE_CFG}/auto/config" ]] || { echo "ERRO: ${LIVE_CFG}/auto/config ausente" >&2; exit 1; }

mkdir -p "${OUT_DIR}"

# 1) Pacotes Eonlux (.deb) ------------------------------------------------
if [[ ${SKIP_PACKAGES} -eq 0 ]]; then
  echo "==> Construindo pacotes Eonlux"
  bash "${ROOT}/build/scripts/build-eonlux-boot.sh"
  bash "${ROOT}/build/scripts/build-eonlux-plymouth.sh"
fi
for name in "${BINARY_NAMES[@]}"; do
  deb="${OUT_DIR}/${name}_${VERSION}_all.deb"
  [[ -f "${deb}" ]] || { echo "ERRO: pacote ausente: ${deb}" >&2; exit 1; }
done

# 2) Preparar arvore de build isolada -------------------------------------
echo "==> Preparando arvore do live-build em ${WORK}"
rm -rf "${WORK}"
mkdir -p "${WORK}/config/packages.chroot"
cp -a "${LIVE_CFG}/auto" "${WORK}/auto"
cp -a "${LIVE_CFG}/config/." "${WORK}/config/"
chmod 0755 "${WORK}/auto/config"
find "${WORK}/config/hooks" -type f -name '*.hook.chroot' -exec chmod 0755 {} + 2>/dev/null || true
# Normaliza permissoes dos overlays (copias feitas no Windows podem vir com 0700).
find "${WORK}/config/includes.chroot" -type d -exec chmod 0755 {} +
find "${WORK}/config/includes.chroot" -type f -exec chmod 0644 {} +
for name in "${BINARY_NAMES[@]}"; do
  cp -a "${OUT_DIR}/${name}_${VERSION}_all.deb" "${WORK}/config/packages.chroot/"
done

# 3) Configurar e construir ------------------------------------------------
echo "==> lb config"
(
  cd "${WORK}"
  lb config
) 2>&1 | tee "${LOG}"

echo "==> lb build (pode levar varios minutos)"
set +e
(
  cd "${WORK}"
  lb build
) 2>&1 | tee -a "${LOG}"
lb_rc=${PIPESTATUS[0]}
set -e
if [[ ${lb_rc} -ne 0 ]]; then
  echo "ERRO: lb build falhou (rc=${lb_rc}); veja ${LOG}" >&2
  exit "${lb_rc}"
fi

# 4) Publicar ISO + checksum ----------------------------------------------
iso_src="$(find "${WORK}" -maxdepth 1 -type f -name '*.iso' | sort | head -n 1)"
[[ -n "${iso_src}" && -s "${iso_src}" ]] || { echo "ERRO: ISO nao encontrada em ${WORK}" >&2; exit 1; }

rm -f "${OUT_DIR}/${ISO_FILE}"
mv "${iso_src}" "${OUT_DIR}/${ISO_FILE}"
(
  cd "${OUT_DIR}"
  sha256sum "${ISO_FILE}" > SHA256SUMS
)
echo "==> ISO gerada: ${OUT_DIR}/${ISO_FILE}"
cat "${OUT_DIR}/SHA256SUMS"
ls -lh "${OUT_DIR}/${ISO_FILE}"
