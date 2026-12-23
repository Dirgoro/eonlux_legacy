# Eonlux OS — pasta `github/` (instantâneo pronto para publicação)

Esta pasta contém um instantâneo limpo do repositório na **Fase 3 — Loading 1 (Plymouth)**
(`0.1.0~alpha1-1`), com o workflow do GitHub Actions que valida o projeto, gera os
pacotes `.deb` e constrói uma **ISO live de desenvolvimento** no GitHub.

Ela foi gerada a partir do commit `main` do projeto; o `.git` original **não** é copiado.
Se você regerar a pasta com `bash build/scripts/export-github.sh`, o conteúdo é recriado
a partir do `HEAD` versionado.

## O que está incluído

| Caminho | Conteúdo |
|---|---|
| `README.md`, `LICENSE`, `docs/` | documentação do projeto (pt-BR), incluindo `docs/08-github-build-iso.md` |
| `assets/` | imagens originais recebidas e derivados versionados (bootloader e Loading 1) |
| `packages/eonlux-boot/`, `packages/eonlux-plymouth/` | pacotes Debian da Fase 2 e da Fase 3 |
| `build/scripts/`, `build/live-build/` | geração de assets/pacotes, validação e configuração do `live-build` |
| `tests/evidence/` | evidências das Fases 1, 2 e 3 |
| `.github/workflows/build-iso.yml` | CI: validação + `.deb` + ISO de desenvolvimento + release em tags `v*` |

## Como publicar no GitHub

O repositório de destino é <https://github.com/Dirgoro/eonlux_legacy>. O `main` remoto
atual tem apenas uploads manuais antigos e **não** é ancestral deste código; por isso a
publicação desta versão substitui o conteúdo remoto (ou use uma branch nova).

> **Pasta já preparada:** a cópia entregue em `github/` já vem com repositório Git
> próprio inicializado (`main`, commit inicial e remoto `origin` configurado). Nesse
> caso, basta autenticar no GitHub e executar `git push --force -u origin main` dentro
> de `github/`. Os comandos abaixo funcionam tanto nessa pasta quanto numa pasta
> recém-gerada por `build/scripts/export-github.sh`.

### Opção A — Git (recomendado)

```bash
cd github
git init -b main
git add -A
git diff --cached --quiet || git commit -m "feat: publica Eonlux OS 0.1.0-alpha1 (Fase 3) com CI de pacotes e ISO"
git remote add origin https://github.com/Dirgoro/eonlux_legacy.git 2>/dev/null || git remote set-url origin https://github.com/Dirgoro/eonlux_legacy.git
git push --force -u origin main
```

> Autentique antes com `gh auth login` (GitHub CLI) ou com um Personal Access Token no
> `git push`. O `--force` é necessário apenas porque o histórico remoto é o dos uploads
> manuais antigos; se quiser preservá-lo, envie para outra branch (ex.: `feat/fase-3`).

### Opção B — Upload pelo site do GitHub

Envie **o conteúdo** desta pasta (não a pasta `github` em si) para a raiz do repositório:
`README.md`, `LICENSE`, `.gitignore`, `.github/`, `assets/`, `build/`, `docs/`,
`packages/` e `tests/`. O GitHub aceita arrastar pastas, mas há limite de arquivos/tamanho
por vez no envio pelo navegador; para o conjunto completo (272 arquivos, ~106 MB), a
Opção A é mais confiável, principalmente para preservar `.github/workflows/build-iso.yml`.

## Como gerar a ISO no GitHub

1. Faça o push (ou rode **Actions → Eonlux OS - pacotes e ISO → Run workflow**).
2. O job **Validação e pacotes .deb (Debian 13)** roda ShellCheck/sintaxe e gera
   `eonlux-boot_0.1.0~alpha1-1_all.deb` e `eonlux-plymouth_0.1.0~alpha1-1_all.deb`.
3. O job **Gerar ISO de desenvolvimento** roda o `live-build` em um container Debian 13
   privilegiado e produz `eonlux-0.1.0-alpha1-amd64.iso` + `SHA256SUMS`.
4. Baixe em **Actions → execução → Artifacts → `eonlux-iso-fase-3`** (retenção de 14 dias).
5. Em tags `v*` (ex.: `v0.1.0-alpha1`), a ISO e o `SHA256SUMS` também são anexados à
   release correspondente (usa o `GITHUB_TOKEN` automático; não precisa configurar segredo).

Detalhes técnicos, build local e limitações: [`docs/08-github-build-iso.md`](docs/08-github-build-iso.md).

## Escopo desta ISO (Fase 3)

A ISO gerada é uma **prévia de desenvolvimento**: Debian 13 (Trixie) + XFCE com autologin,
pt-BR/ABNT2, zram lz4 (75%, prioridade 100), sysctl de memória, tema Plymouth `eonlux`
(Loading 1, logo 1,5×, mensagens reais) e pacote `eonlux-boot` instalado no sistema.

Ainda **não** fazem parte desta prévia (previstos para a Fase 13): instalador Calamares,
tema GRUB da mídia live (`isolinux`/GRUB EFI) com o menu definitivo, marca final da ISO de
lançamento e validação formal nas três VMs/hardware real. O portão visual da Fase 3 segue
aguardando a aprovação do responsável antes de iniciar a Fase 4.
