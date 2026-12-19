# Eonlux OS

Distribuição Linux baseada em **Debian 13 (Trixie)** com **XFCE**, pensada para dar vida nova a hardware legado e, ao mesmo tempo, se adaptar a máquinas mais potentes e a telas de **1024×600 até 1920×1080 (Full HD)**.

> **Referência de hardware legado:** Acer Aspire One D260 (tela 10,1" 1024×600, Intel Atom, gráfico Intel GMA 3150).
> **Status atual:** Fase 0 aprovada em 18/12/2026. **Fase 1 aprovada em 19/12/2026** — base Debian 13 + XFCE funcional nas VMs de 2 GB e 1 GB (1024×600), com zram (75% da RAM, lz4) + swap em disco (4 GB). Evidências em `tests/evidence/fase-01/`. Próxima fase: **Fase 2 — Bootloader (GRUB)**. Ainda não há código de sistema nem ISO.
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
├─ build/                    # live-build, scripts de provisionamento e geração de ISO
├─ scripts/                  # utilitários de desenvolvimento e assets
└─ tests/                    # testes automatizados, matrizes e evidências
```

As pastas de código de sistema (`src/`, `packages/`, `system/`, `theme/`) serão criadas nas fases correspondentes. Na Fase 1 existem `build/scripts/` (provisionamento idempotente, benchmark de memória, teste de pressão e coleta de métricas) e `tests/evidence/fase-01/` (checklist, métricas, logs e capturas).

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

## Próximos passos imediatos

1. **Fase 2 — Bootloader (GRUB):** aplicar a identidade do Eonlux ao bootloader (fundo, logo centralizado acima da caixa de menu, caixa temática e textos em pt-BR) para 1024×600 e 1920×1080.
2. **Decisões confirmadas:** D-01 a D-05 (licença; imagens com todos os direitos reservados), D-09 (barra com volume, Wi-Fi e bateria), **D-21 (lz4 como algoritmo da zram)**, D-22 (botões de janela à esquerda com formas próprias), D-23 (abas mistas do Launchpad) e D-25 (ISO com modo live para testes). Detalhes em [07 — Decisões e pendências](docs/07-decisoes-e-pendencias.md).
3. **Pendência de envio:** autenticar o GitHub (`gh auth login` ou `git push` com login) para publicar os commits locais.
