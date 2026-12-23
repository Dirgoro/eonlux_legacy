#!/usr/bin/env bash
# Monta o pacote eonlux-boot (.deb) a partir do tema, assets derivados,
# fontes PF2 (grub-mkfont) e catalogo pt-BR proprio.
#
# Uso (em Debian/Ubuntu com grub-mkfont, python3 e dpkg-deb):
#   bash build/scripts/build-eonlux-boot.sh
#
# Saida: build/out/eonlux-boot_<versao>_all.deb
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
PKG_SRC="${ROOT}/packages/eonlux-boot"
ASSETS="${ROOT}/assets/bootloader"
OUT_DIR="${ROOT}/build/out"
STAGE="${OUT_DIR}/staging/eonlux-boot"
VERSION="0.1.0~alpha1-1"
PKG_FILE="${OUT_DIR}/eonlux-boot_${VERSION}_all.deb"
FONT="/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"
FONT_RANGE="0x20-0x7e,0xa0-0x17f,0x2010-0x2026,0x2190-0x2193"

command -v grub-mkfont >/dev/null || { echo "ERRO: grub-mkfont ausente (instale grub-common)" >&2; exit 1; }
command -v dpkg-deb >/dev/null || { echo "ERRO: dpkg-deb ausente" >&2; exit 1; }
command -v python3 >/dev/null || { echo "ERRO: python3 ausente" >&2; exit 1; }
[[ -f "${FONT}" ]] || { echo "ERRO: fonte ausente: ${FONT}" >&2; exit 1; }

# Derivados de arte: regenera se faltarem (requer Pillow) ou se --regen
if [[ "${1:-}" == "--regen" ]] || [[ ! -f "${ASSETS}/background.png" ]] || [[ ! -f "${ASSETS}/theme/frame_nw.png" ]]; then
  echo "==> Gerando assets de boot (Pillow)"
  python3 "${ROOT}/build/scripts/generate-boot-assets.py" \
    --assets-dir "${ROOT}/assets/incoming/Designer Visual" \
    --out-dir "${ASSETS}"
fi

rm -rf "${STAGE}"
mkdir -p "${STAGE}/DEBIAN" \
         "${STAGE}/boot/grub/themes/eonlux" \
         "${STAGE}/etc/default/grub.d" \
         "${STAGE}/usr/share/eonlux-boot/grub" \
         "${STAGE}/usr/share/locale/pt_BR@eonlux/LC_MESSAGES" \
         "${STAGE}/usr/share/doc/eonlux-boot"

# Arquivos versionados do pacote (controle fica em DEBIAN/, locale e .po fonte)
cp -a "${PKG_SRC}/boot/grub/themes/eonlux/theme.txt" "${STAGE}/boot/grub/themes/eonlux/"
cp -a "${PKG_SRC}/etc/default/grub.d/50-eonlux-boot.cfg" "${STAGE}/etc/default/grub.d/"
cp -a "${PKG_SRC}/usr/share/doc/eonlux-boot/copyright" "${STAGE}/usr/share/doc/eonlux-boot/"
cp -a "${PKG_SRC}/usr/share/eonlux-boot/grub/10_eonlux" "${STAGE}/usr/share/eonlux-boot/grub/"
cp -a "${ASSETS}/background.png" "${STAGE}/boot/grub/themes/eonlux/"
cp -a "${ASSETS}/theme/frame_"*.png "${ASSETS}/theme/select_"*.png \
      "${STAGE}/boot/grub/themes/eonlux/"

# Fontes bitmap do GRUB (os nomes internos "DejaVu Sans Mono Regular N"
# sao os referenciados em theme.txt)
echo "==> Gerando fontes PF2"
for size in 21 26 18 14; do
  grub-mkfont -s "${size}" -r "${FONT_RANGE}" -o "${STAGE}/boot/grub/themes/eonlux/eonlux-mono-${size}.pf2" "${FONT}"
done

# Catalogo gettext proprio (pt_BR@eonlux)
echo "==> Compilando catalogo pt-BR"
python3 "${ROOT}/build/scripts/make-grub-mo.py" \
  "${PKG_SRC}/locale/pt_BR@eonlux.po" \
  "${STAGE}/usr/share/locale/pt_BR@eonlux/LC_MESSAGES/grub.mo"

# Controle e scripts de manutencao
install -m 0644 "${PKG_SRC}/DEBIAN/control" "${STAGE}/DEBIAN/control"
install -m 0755 "${PKG_SRC}/DEBIAN/postinst" "${STAGE}/DEBIAN/postinst"
install -m 0755 "${PKG_SRC}/DEBIAN/postrm" "${STAGE}/DEBIAN/postrm"

# Permissoes finais
find "${STAGE}" -type d -exec chmod 0755 {} +
find "${STAGE}/boot" "${STAGE}/etc" "${STAGE}/usr" -type f -exec chmod 0644 {} +
chmod 0755 "${STAGE}/usr/share/eonlux-boot/grub/10_eonlux"

# Tamanho instalado (KiB) para o dpkg
INSTALLED_KB="$(du -sk "${STAGE}" | cut -f1)"
INSTALLED_KB="$((INSTALLED_KB - 2))"
grep -q '^Installed-Size:' "${STAGE}/DEBIAN/control" || \
  sed -i "/^Priority:/a Installed-Size: ${INSTALLED_KB}" "${STAGE}/DEBIAN/control"

mkdir -p "${OUT_DIR}"
dpkg-deb --root-owner-group --build "${STAGE}" "${PKG_FILE}" >/dev/null
echo "OK: ${PKG_FILE}"
dpkg-deb --info "${PKG_FILE}" | sed -n '1,20p'
