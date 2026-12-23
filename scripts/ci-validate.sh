#!/usr/bin/env bash
# Valida sintaxe de scripts, pacotes Debian e configuracao do build.
# Executado no job "packages" do GitHub Actions e utilizavel localmente:
#   bash build/scripts/ci-validate.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "${ROOT}"

echo "==> Sintaxe dos scripts shell"
mapfile -t shell_files < <(
  find build/scripts packages \
    -type f \( -name '*.sh' -o -name 'postinst' -o -name 'postrm' \) \
    ! -path '*/build/out/*' | sort
)
if [[ ${#shell_files[@]} -eq 0 ]]; then
  echo "ERRO: nenhum script shell encontrado" >&2
  exit 1
fi
for f in "${shell_files[@]}"; do
  bash -n "${f}"
done
echo "OK: ${#shell_files[@]} arquivos com sintaxe valida"

if command -v shellcheck >/dev/null 2>&1; then
  echo "==> ShellCheck (somente erros)"
  shellcheck -S error "${shell_files[@]}"
  echo "OK: shellcheck sem erros"
else
  echo "AVISO: shellcheck ausente; etapa ignorada"
fi

echo "==> Sintaxe dos scripts Python"
python3 - "${ROOT}" <<'PY'
import ast
import pathlib
import sys

root = pathlib.Path(sys.argv[1])
files = sorted((root / "build/scripts").glob("*.py"))
if not files:
    raise SystemExit("ERRO: nenhum script Python em build/scripts")
for path in files:
    ast.parse(path.read_text(encoding="utf-8"), filename=str(path))
print(f"OK: {len(files)} scripts Python")
PY

echo "==> Metadados dos pacotes Eonlux"
for pkg in eonlux-boot eonlux-plymouth; do
  control="packages/${pkg}/DEBIAN/control"
  [[ -f "${control}" ]] || { echo "ERRO: ${control} ausente" >&2; exit 1; }
  grep -qx "Package: ${pkg}" "${control}"
  grep -qx 'Version: 0.1.0~alpha1-1' "${control}"
  grep -qx 'Architecture: all' "${control}"
  for maint in postinst postrm; do
    [[ -x "packages/${pkg}/DEBIAN/${maint}" || -f "packages/${pkg}/DEBIAN/${maint}" ]] || {
      echo "ERRO: ${pkg}/DEBIAN/${maint} ausente" >&2
      exit 1
    }
    bash -n "packages/${pkg}/DEBIAN/${maint}"
  done
done
echo "OK: eonlux-boot e eonlux-plymouth 0.1.0~alpha1-1"

echo "==> Configuracao live-build e workflow"
[[ -f build/live-build/auto/config ]] || { echo "ERRO: build/live-build/auto/config ausente" >&2; exit 1; }
[[ -f build/live-build/config/package-lists/eonlux.list.chroot ]] || {
  echo "ERRO: lista de pacotes do live-build ausente" >&2
  exit 1
}
[[ -f .github/workflows/build-iso.yml ]] || { echo "ERRO: workflow build-iso.yml ausente" >&2; exit 1; }
grep -q 'build-eonlux-iso.sh' .github/workflows/build-iso.yml
echo "OK: CI e live-build presentes"

echo "ALL_CHECKS_OK"
