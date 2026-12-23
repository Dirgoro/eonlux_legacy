# Eonlux OS

Distribuição Linux baseada em **Debian 13 (Trixie)** com **XFCE**, pensada para dar vida nova a hardware legado e, ao mesmo tempo, se adaptar a máquinas mais potentes e a telas de **1024×600 até 1920×1080 (Full HD)**.

> **Referência de hardware legado:** Acer Aspire One D260 (tela 10,1" 1024×600, Intel Atom, gráfico Intel GMA 3150).
> **Status atual:** Fase 0 aprovada em 18/12/2026. **Fase 1 aprovada em 19/12/2026** — base Debian 13 + XFCE funcional nas VMs de 2 GB e 1 GB (1024×600), com zram (75% da RAM, lz4) + swap em disco (4 GB). **Fase 2 aprovada em 21/12/2026** — pacote `eonlux-boot`, tema escuro com logo e moldura oficiais, pt-BR, menu definitivo com `Executar Eonlux OS modo live`, `Instalar Eonlux`, `Opções Avançadas` e `Utilitários`, validado em 1920×1080, 1024×600 e 1280×720, com recuperação, desligamento real, fallback, regeneração, remoção/reinstalação e sem regressão da memória (snapshot/tag `fase-02-ok`; evidências em `tests/evidence/fase-02/`). **Fase 3 — Loading 1 (Plymouth) em validação** — tema `eonlux` sobre `loading_1.png` (logo 1,5× no terço superior, barra e status em azul-marinho), mecanismo de mensagens reais com 8 unidades `oneshot` validado por journal e boot real, `quiet splash` preservando `zswap.enabled=0`, 5 boots consecutivos sem falha e render via DRM confirmada (evidências em `tests/evidence/fase-03/`). A pasta `github/` contém um instantâneo pronto para publicação e o workflow `.github/workflows/build-iso.yml` gera os `.deb` e uma ISO live de desenvolvimento no GitHub Actions ([08 — GitHub, CI e build da ISO](docs/08-github-build-iso.md)). Ainda não há código de shell/aplicativos; a ISO final com Calamares e o tema GRUB da mídia live continuam na Fase 13, e o portão visual da Fase 3 aguarda a revisão das capturas pelo responsável.
> **Repositório:** <https://github.com/Dirgoro/eonlux_legacy> · **Licença do código:** GPL-3.0 (`LICENSE` no repositório) · **Imagens/artes:** todos os direitos reservados. *Pendência: autenticar o GitHub para enviar os commits locais.*

---

## O que é o Eonlux

O Eonlux não é apenas um tema do XFCE: é uma experiência própria construída **sobre** os componentes do XFCE (gerenciador de janelas `xfwm4`, sessão, área de trabalho, configurações e aplicativos nativos), com identidade visual, shell, aplicativos exclusivos e telas de inicialização próprias.

### Princípios do projeto

1. **Leve primeiro, bonito sempre.** Tudo é desenhado para rodar bem em 1–2 GB de RAM e CPU antiga, sem perder qualidade visual em máquinas modernas.
   - **Memória inteligente:** zram com **75% da RAM** (prioridade alta) + **swap em disco de 4 GB** (prioridade menor), para dar fôlego ao hardware legado usando compressão rápida na RAM antes de recorrer ao disco.
2. **Adaptação real à tela.** Nenhuma janela do sistema ou dos aplicativos Eonlux pode ficar cortada ou fora da área visível, de 1024×600 a 1920×1080.
3. **Transparência sem peso.** Visual translúcido e fosco (sem blur caro por padrão), com perfis automáticos de desempenho.
4. **Dados honestos.** O Eonlux Care mostra o que o hardware realmente informa. Sensores inexistentes aparecem como "não disponível neste equipamento" — nunca valores inventados.
5. **Consciência ecológica.** Reutilizar hardware é o mote do sistema, inclusive nas frases da segunda tela de carregamento.
6. **Fases com portão de qualidade.** Cada fase passa por criação → testes → ajustes → validação antes da próxima.

---

## Aplicativos exclusivos

| Aplicativo | Papel |
|---|---|
| **Eonlux Care** | Serviço que coleta e armazena dados de hardware e software na inicialização e sob demanda, expondo tudo por D-Bus. |
| **Eonlux Care Center** | Aplicativo que reúne todas as informações do computador em um só lugar; ao abrir, pede ao Care uma atualização completa. |
| **Safe Guardian** | Verificação preventiva de hardware e software, com avisos claros antes que pequenos problemas virem grandes problemas. |
| **Eonlux Desktop** | Central de configurações: papel de parede, tema claro/escuro, sons, zoom da tela, bloqueio da área de trabalho e informações do sistema. |

Além deles, o **Eonlux Shell** (nome de trabalho) entrega a barra superior, a dockbar, o Launchpad e a busca do sistema.

---

## Documentação do projeto

| Documento | Conteúdo |
|---|---|
| [01 — Arquitetura](docs/01-arquitetura.md) | Decisões técnicas, componentes, fluxo de inicialização e estrutura do repositório. |
| [02 — Roadmap e fases](docs/02-roadmap-fases.md) | Fases 0 a 13, entregáveis, testes e critérios de aprovação de cada portão. |
| [03 — Experiência e interface](docs/03-experiencia-e-interface.md) | Sequência visual de boot, barra superior, dockbar, Launchpad, janelas e adaptação de tela. |
| [04 — Aplicativos Eonlux](docs/04-aplicativos-eonlux.md) | Especificação funcional do Care, Care Center, Safe Guardian e Eonlux Desktop. |
| [05 — Identidade visual e assets](docs/05-identidade-visual-e-assets.md) | Manifesto das imagens recebidas (mapa de cada arquivo), regras de adaptação, paleta e assets derivados. |
| [06 — Testes e qualidade](docs/06-testes-e-qualidade.md) | Perfis de VM, matriz de resoluções, automação, métricas e definição de "pronto". |
| [07 — Decisões e pendências](docs/07-decisoes-e-pendencias.md) | Pontos em aberto e propostas padrão para confirmação. |
| [08 — GitHub, CI e build da ISO](docs/08-github-build-iso.md) | Pasta `github/`, workflow do GitHub Actions, `live-build` da ISO de desenvolvimento e como reproduzir o build. |

---

## Publicação e build no GitHub

- **`github/`** é um instantâneo limpo do `HEAD` (fora do versionamento, gerado por `bash build/scripts/export-github.sh`) com `LEIA-ME.md` para o upload ao repositório `Dirgoro/eonlux_legacy`.
- **GitHub Actions** (`.github/workflows/build-iso.yml`): em `push` na `main`, tags `v*` e `workflow_dispatch`, valida os scripts, constrói `eonlux-boot` e `eonlux-plymouth` em Debian 13 e gera a ISO live de desenvolvimento `eonlux-0.1.0-alpha1-amd64.iso` (artefato `eonlux-iso-fase-3`; em tags `v*` também vai para a release). Pull requests rodam só validação + pacotes.
- **Escopo da ISO da Fase 3:** Debian 13 + XFCE com autologin, pt-BR/ABNT2, zram lz4 75% + sysctl de memória, Plymouth `eonlux` (Loading 1) e `eonlux-boot` instalado. Calamares, tema GRUB da mídia live e marca final da ISO ficam para a Fase 13.
- **Build local:** `sudo bash build/scripts/build-eonlux-iso.sh` em Debian 13 com as dependências listadas em [08 — GitHub, CI e build da ISO](docs/08-github-build-iso.md). Saída em `build/out/`.

---

## Estrutura planejada do repositório

```text
eonlux/
├─ README.md
├─ docs/                     # especificações, roadmap e decisões
├─ assets/
│  ├─ incoming/              # imagens originais enviadas (preservadas sem alteração)
│  ├─ brand/                 # logos e marca (originais + derivados)
│  ├─ bootloader/            # arte do GRUB
│  ├─ loading/               # artes das telas de carregamento 1 e 2
│  ├─ wallpaper/             # papéis de parede
│  ├─ icons/                 # ícones do sistema e dos aplicativos
│  └─ reference/             # mockups e referências visuais
├─ src/
│  ├─ shell/                 # eonlux-shell (barra, dockbar, launchpad, busca)
│  ├─ splash/                # loading 2
│  ├─ care/                  # daemon + biblioteca + CLI
│  ├─ care-center/           # interface do Care Center
│  ├─ safe-guardian/         # motor de verificações + interface
│  └─ desktop/               # central de configurações
├─ packages/                 # empacotamento .deb de cada componente
├─ theme/                    # temas GTK, xfwm4, ícones e sons
├─ system/                   # units systemd, D-Bus, lightdm, sessão, Plymouth, GRUB
├─ build/                    # live-build (`live-build/`), scripts de provisionamento, validação e geração de ISO
├─ .github/workflows/        # CI: validação, pacotes .deb e ISO no GitHub Actions
├─ github/                   # instantâneo ignorado pelo Git, pronto para upload (gerado por script)
├─ scripts/                  # utilitários de desenvolvimento e assets
└─ tests/                    # testes automatizados, matrizes e evidências
```

Na Fase 1 foram criados `build/scripts/` (provisionamento idempotente, benchmark de memória, teste de pressão e coleta de métricas) e `tests/evidence/fase-01/` (checklist, métricas, logs e capturas). Na Fase 2 foram adicionados o pacote `packages/eonlux-boot/`, os derivados `assets/bootloader/`, os scripts `build/scripts/{generate-boot-assets.py,make-grub-mo.py,build-eonlux-boot.sh}` e as evidências `tests/evidence/fase-02/` (checklist, logs, capturas e scripts de teste). Na Fase 3 foram adicionados o pacote `packages/eonlux-plymouth/`, os derivados `assets/loading/loading-1/`, a base de CI e build (`build/live-build/`, `.github/workflows/build-iso.yml`, `build/scripts/{ci-validate.sh,build-eonlux-iso.sh,export-github.sh}`) e as evidências `tests/evidence/fase-03/`.

---

## Ambiente de desenvolvimento e testes

- **Host:** Windows com Git, GitHub CLI e **VirtualBox 7.2** instalado.
- **VMs de teste:** perfis "Legado" (1024×600), "Médio" (1366×768) e "Full HD" (1920×1080). Na Fase 1 foram usadas `eonlux-dev-legacy` (2 GB, 2 vCPU) e o clone `eonlux-test-1gb` (1 GB, 1 vCPU), ambos com VBoxSVGA (3D desligado), 1024×600 e sem Guest Additions.
- **Hardware físico de referência:** Acer Aspire One D260 (validação final de desempenho e drivers depende do equipamento real).
- **Distribuição-alvo:** Debian 13 (Trixie), arquitetura `amd64`, sessão XFCE em X11.

### Fase 1 — resultados resumidos (19/12/2026)

- Boot limpo: **25,9 s** em 2 GB/2 vCPU e **51,9 s** em 1 GB/1 vCPU; desktop XFCE em 1024×600 com área útil `0,27,1024,573`, 0 unidades falhas, áudio/rede/teclado ABNT2/pt-BR funcionando.
- Memória: zram lz4 com 75% da RAM (prioridade 100) + `/swapfile` de 4 GiB (prioridade 10), `zswap.enabled=0`, `vm.swappiness=150`, `vm.page-cluster=0`.
- Pressão de memória: zram usada primeiro; `/swapfile` só no transbordo (2 GB a 250%: pico ~1,43 GiB; 1 GB a 350%: pico ~1,01 GiB), sem OOM e com SSH responsivo (pior caso ~2,4 s).
- Benchmark lz4 × zstd: **lz4 confirmado** como padrão (D-21, 19/12/2026), com zstd configurável via `ALGO=zstd`.
- Exceção aprovada no portão: RAM ociosa de **516–576 MB** no XFCE puro (meta ≤ 450 MB), com revisão prevista nas Fases 4–5 (Eonlux Shell e limpeza de serviços/autostart).
- Detalhes: [`tests/evidence/fase-01/checklist.md`](tests/evidence/fase-01/checklist.md) e [`tests/evidence/fase-01/metrics.md`](tests/evidence/fase-01/metrics.md).

---

### Fase 2 — resultados resumidos (20–21/12/2026)

- **Tema GRUB2** `Eonlux OS 0.1.0-alpha1` (escuro): fundo oficial com logo centralizado acima da caixa, moldura nine-patch, seleção branca, barra de tempo `Iniciando em 10 s`, rodapé e textos em pt-BR via catálogo gettext `pt_BR@eonlux`; tipografia DejaVu Sans Mono (PF2 14/18/21/26 px).
- **Menu definitivo:** exatamente 4 entradas de topo — `Executar Eonlux OS modo live`, `Instalar Eonlux`, `Opções Avançadas` (kernels instalados e `(recuperação)`) e `Utilitários` (`Reiniciar o computador`, `Desligar o computador` e, só em UEFI, `Configurações de firmware UEFI`) — geradas por `/etc/grub.d/10_eonlux`, que reaproveita o `10_linux` stock via `dpkg-divert` (junto com `20_linux_xen`, `30_os-prober` e `30_uefi-firmware`). No sistema instalado, `Executar Eonlux OS modo live` inicia o kernel instalado e `Instalar Eonlux` exibe mensagem informativa; o instalador e o modo live reais entram na ISO da Fase 13.
- **Pacote `eonlux-boot_0.1.0~alpha1-1_all.deb`** (1.477.344 bytes, sha256 `4e270ad1…da70ed0`), com snippet `/etc/default/grub.d/50-eonlux-boot.cfg`, `postinst`/`postrm` chamando `update-grub` e criando/removendo as diversões.
- **1920×1080 (boot real da VM):** menu com 4 itens, seleção, `Instalar Eonlux` com mensagem e retorno, `Opções Avançadas` (4 kernels + `(recuperação)`), `Utilitários` (2 itens no BIOS), carregamento traduzido, rescue mode e boot padrão até o desktop XFCE em 1024×600.
- **1024×600 e 1280×720 (QEMU/OVMF + ISO de teste):** sequência completa (menu, Instalar, Opções Avançadas, Utilitários com 3 itens em UEFI, submenus, carregamento) nas dimensões corretas; 1366×768 ainda pendente de validação visual.
- **Robustez:** `update-grub` 3× mantém o tema e o menu (`grub-script-check: OK`); `dpkg -r` remove `10_eonlux`, desfaz as diversões, restaura `Debian GNU/Linux` / `Advanced options for Debian GNU/Linux` e o boot continua (SSH_OK em 42,7 s); reinstalação e boot final conferidos; `Utilitários > Desligar o computador` desligou a VM por teclado; fallback sem `background.png` exibe aviso, recorre ao tema padrão mantendo as 4 entradas e conclui o boot (SSH_OK em 30,3 s).
- **Sem regressão da Fase 1:** zram lz4 1,4 GiB (prio 100), `/swapfile` 4 GiB (prio 10), `zswap.enabled=0`, `vm.swappiness=150`, `vm.page-cluster=0`, `0 loaded units listed`, desktop 1024×600 com workarea `0,27,1024,573`.
- **Portão:** **aprovado pelo responsável em 21/12/2026**; snapshot e tag `fase-02-ok` registrados.
- Detalhes: [`tests/evidence/fase-02/checklist.md`](tests/evidence/fase-02/checklist.md).

---

## Próximos passos imediatos

1. **Fase 3 — Loading 1 (Plymouth) em andamento:** implementar o tema Plymouth do Eonlux sobre `loading_1.png`, o mecanismo de mensagens reais de boot (etapas + progresso) e a transição limpa para o servidor gráfico, com fallback seguro; validar 1024×600 e 1920×1080, múltiplos boots e impacto no tempo de boot.
2. **Decisões confirmadas:** D-01 a D-05 (licença; imagens com todos os direitos reservados), D-09 (barra com volume, Wi-Fi e bateria), **D-21 (lz4 como algoritmo da zram)**, D-22 (botões de janela à esquerda com formas próprias), D-23 (abas mistas do Launchpad) e D-25 (ISO com modo live para testes). Detalhes em [07 — Decisões e pendências](docs/07-decisoes-e-pendencias.md).
3. **Pendência de envio:** autenticar o GitHub (`gh auth login` ou `git push` com login) para publicar os commits locais.
