#!/usr/bin/env bash
# Regera a pasta `github/` (ignorada pelo Git) com um instantâneo limpo do HEAD
# versionado + LEIA-ME de publicacao. Uso:
#   bash build/scripts/export-github.sh [destino]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DEST="${1:-${ROOT}/github}"
TEMPLATE="${ROOT}/build/github-upload/LEIA-ME-GITHUB.md"

command -v git >/dev/null || { echo "ERRO: git ausente" >&2; exit 1; }
[[ -f "${TEMPLATE}" ]] || { echo "ERRO: ${TEMPLATE} ausente" >&2; exit 1; }
[[ "${DEST}" != "${ROOT}" && "${DEST}" != "/" ]] || { echo "ERRO: destino invalido: ${DEST}" >&2; exit 1; }

if ! git -C "${ROOT}" diff --quiet || ! git -C "${ROOT}" diff --cached --quiet; then
  echo "AVISO: ha alteracoes nao commitadas; apenas o HEAD versionado sera exportado." >&2
fi

rm -rf "${DEST}"
mkdir -p "${DEST}"
git -C "${ROOT}" archive --format=tar HEAD | tar -x -C "${DEST}"
cp "${TEMPLATE}" "${DEST}/LEIA-ME.md"

echo "Snapshot exportado do HEAD ($(git -C "${ROOT}" rev-parse --short HEAD)): ${DEST}"
echo "Arquivos: $(find "${DEST}" -type f | wc -l) | Tamanho: $(du -sh "${DEST}" | cut -f1)"
echo "Proximo passo (se for publicar por Git): cd \"${DEST}\" && git init -b main && git add -A && git commit"
