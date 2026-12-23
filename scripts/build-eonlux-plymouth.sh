#!/usr/bin/env bash
# Monta o pacote eonlux-plymouth (.deb) a partir do tema Plymouth (Loading 1),
# dos assets derivados e do mecanismo de mensagens reais de boot.
#
# Uso (em Debian/Ubuntu com python3+Pillow e dpkg-deb):
#   bash build/scripts/build-eonlux-plymouth.sh [--regen]
#
# Saida: build/out/eonlux-plymouth_<versao>_all.deb
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
PKG_SRC="${ROOT}/packages/eonlux-plymouth"
ASSETS="${ROOT}/assets/loading/loading-1"
OUT_DIR="${ROOT}/build/out"
STAGE="${OUT_DIR}/staging/eonlux-plymouth"
VERSION="0.1.0~alpha1-1"
PKG_FILE="${OUT_DIR}/eonlux-plymouth_${VERSION}_all.deb"
THEME_DIR="usr/share/plymouth/themes/eonlux"

command -v dpkg-deb >/dev/null || { echo "ERRO: dpkg-deb ausente" >&2; exit 1; }
command -v python3 >/dev/null || { echo "ERRO: python3 ausente" >&2; exit 1; }

# Derivados de arte: regenera se faltarem (requer Pillow) ou se --regen
if [[ "${1:-}" == "--regen" ]] || [[ ! -f "${ASSETS}/background-1920x1080.png" ]] || \
   [[ ! -f "${ASSETS}/background-1024x600.png" ]]; then
  echo "==> Gerando assets do Plymouth (Pillow)"
  python3 "${ROOT}/build/scripts/generate-plymouth-assets.py" \
    --assets-dir "${ROOT}/assets/incoming/Designer Visual" \
    --out-dir "${ASSETS}"
fi

rm -rf "${STAGE}"
mkdir -p "${STAGE}/DEBIAN" \
         "${STAGE}/etc/default/grub.d" \
         "${STAGE}/usr/lib/systemd/system" \
         "${STAGE}/usr/libexec/eonlux-plymouth" \
         "${STAGE}/usr/share/initramfs-tools/scripts/init-premount" \
         "${STAGE}/${THEME_DIR}" \
         "${STAGE}/usr/share/doc/eonlux-plymouth"

# Arquivos versionados do pacote (controle fica em DEBIAN/)
cp -a "${PKG_SRC}/etc/default/grub.d/60-eonlux-plymouth.cfg" "${STAGE}/etc/default/grub.d/"
cp -a "${PKG_SRC}/usr/lib/systemd/system/eonlux-plymouth-"*.service "${STAGE}/usr/lib/systemd/system/"
cp -a "${PKG_SRC}/usr/share/doc/eonlux-plymouth/copyright" "${STAGE}/usr/share/doc/eonlux-plymouth/"
cp -a "${PKG_SRC}/usr/share/plymouth/themes/eonlux/eonlux.plymouth" \
      "${PKG_SRC}/usr/share/plymouth/themes/eonlux/eonlux.script" \
      "${STAGE}/${THEME_DIR}/"

# Script de initramfs que carrega o driver de video antes do plymouthd
install -m 0755 "${PKG_SRC}/usr/share/initramfs-tools/scripts/init-premount/eonlux-plymouth-gfx" \
                "${STAGE}/usr/share/initramfs-tools/scripts/init-premount/eonlux-plymouth-gfx"

# Assets derivados (um conjunto por resolucao; o script escolhe em runtime)
cp -a "${ASSETS}/background-"*.png "${ASSETS}/logo-"*.png \
      "${ASSETS}/bar_track-"*.png "${ASSETS}/bar_fill-"*.png \
      "${STAGE}/${THEME_DIR}/"

# Controle e scripts de manutencao
install -m 0644 "${PKG_SRC}/DEBIAN/control" "${STAGE}/DEBIAN/control"
install -m 0755 "${PKG_SRC}/DEBIAN/postinst" "${STAGE}/DEBIAN/postinst"
install -m 0755 "${PKG_SRC}/DEBIAN/postrm" "${STAGE}/DEBIAN/postrm"

# Helper de mensagens reais
install -m 0755 "${PKG_SRC}/usr/libexec/eonlux-plymouth/eonlux-plymouth-message" \
                "${STAGE}/usr/libexec/eonlux-plymouth/eonlux-plymouth-message"

# Permissoes finais
find "${STAGE}" -type d -exec chmod 0755 {} +
find "${STAGE}/etc" "${STAGE}/usr" -type f -exec chmod 0644 {} +
chmod 0755 "${STAGE}/usr/libexec/eonlux-plymouth/eonlux-plymouth-message"

# Tamanho instalado (KiB) para o dpkg
INSTALLED_KB="$(du -sk "${STAGE}" | cut -f1)"
INSTALLED_KB="$((INSTALLED_KB - 2))"
grep -q '^Installed-Size:' "${STAGE}/DEBIAN/control" || \
  sed -i "/^Priority:/a Installed-Size: ${INSTALLED_KB}" "${STAGE}/DEBIAN/control"

mkdir -p "${OUT_DIR}"
dpkg-deb --root-owner-group --build "${STAGE}" "${PKG_FILE}" >/dev/null
echo "OK: ${PKG_FILE}"
dpkg-deb --info "${PKG_FILE}" | sed -n '1,22p'
echo "== assets no pacote =="
dpkg-deb -c "${PKG_FILE}" | awk '{print $6}' | grep -E 'plymouth/themes/eonlux' | sort | head -40
