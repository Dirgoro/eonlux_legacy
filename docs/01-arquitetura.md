# 01 — Arquitetura

Este documento registra as decisões técnicas do Eonlux OS. As propostas foram **aprovadas na Fase 0 em 18/12/2026**; ajustes posteriores devem ser registrados aqui e comunicados antes de mudar uma fase já validada.

---

## 1. Decisões de arquitetura (ADRs)

| ID | Decisão | Justificativa | Status |
|---|---|---|---|
| ADR-001 | Base **Debian 13 (Trixie)**, arquitetura **amd64**, perfil XFCE, sessão **X11 (Xorg)** | Base estável, suporte a hardware do D260 (Atom 64 bits), XFCE leve; X11 evita as limitações do Wayland experimental do XFCE 4.20 e do GMA 3150 | Aprovada (Fase 0) |
| ADR-002 | Manter os componentes do XFCE (`xfwm4`, `xfce4-session`, `xfdesktop`, `xfconf`, `xfce4-settings`, `Thunar`) e substituir os painéis por um **Eonlux Shell** próprio | O XFCE continua sendo o núcleo confiável; o shell próprio entrega barra, dockbar, Launchpad e busca com o visual e o comportamento pedidos | Aprovada (Fase 0) |
| ADR-003 | Shell e aplicativos Eonlux em **Python 3 + GTK 3 (PyGObject)**, com bibliotecas do sistema | Iteração rápida, visual nativo GTK consistente com o XFCE; partes críticas podem ser otimizadas em C/Vala se falharem nas metas de desempenho | Aprovada (Fase 0) |
| ADR-004 | Transparência por **alpha + compositor do xfwm4**, sem blur em tempo real; **perfis de desempenho** Leve / Equilibrado / Completo | Visual translúcido fosco sem custo de GPU pesado; fallback opaco quando o compositor estiver desligado | Aprovada (Fase 0) |
| ADR-005 | Um único processo `eonlux-shell` para barra superior, dockbar, Launchpad e busca | Economiza RAM em comparação com vários processos e mantém o design coeso; usa `libwnck`/X11 para listar janelas e `_NET_WM_STRUT_PARTIAL` para reservar a área de trabalho | Aprovada (Fase 0) |
| ADR-006 | **Eonlux Care** como serviço `systemd` privilegiado com API D-Bus e armazenamento em **SQLite**; aplicativos consomem essa API | Coleta dados que exigem root (SMART etc.) uma única vez, de forma controlada; evita coletas duplicadas e mantém o desktop leve | Aprovada (Fase 0) |
| ADR-007 | Build em duas trilhas com os mesmos pacotes: **VM de desenvolvimento** (Debian 13 instalado + scripts idempotentes) e **ISO híbrida via `live-build` + instalador Calamares** | Permite iterar rápido nas fases visuais e, ao mesmo tempo, gerar uma distro instalável e reproduzível | Aprovada (Fase 0) |
| ADR-008 | Empacotamento nativo em `.deb` para todos os componentes Eonlux | Integra com APT, `live-build` e permite atualizações independentes | Aprovada (Fase 0) |
| ADR-009 | Comunicação entre componentes por **D-Bus** (`org.eonlux.*`) e configurações via **xfconf** | Padrão do ecossistema Linux/XFCE, testável com `busctl`/`gdbus` e com baixo consumo | Aprovada (Fase 0) |
| ADR-010 | Memória: **zram com 75% da RAM** (prioridade 100) + **swap em disco de 4 GB** (prioridade 10), com parâmetros de memória calibráveis | Dá fôlego a máquinas de 1–2 GB usando compressão rápida na RAM e só recorre ao disco lento quando a zram não basta | Aprovada (Fase 0); calibrada na Fase 1 (19/12/2026): **lz4** confirmado (D-21) |
| ADR-011 | VM de desenvolvimento com controlador gráfico **VBoxSVGA** (3D desligado, 128 MB VRAM, 1024×600) e **sem Guest Additions** | `VMSVGA` travou em tela preta 720×400 no Xorg do Debian 13; Guest Additions 7.2.24 provocaram deadlock do `vboxguest` no kernel 6.12. O SSH e a coleta usam a rede NAT e o OpenSSH nativos, e o `vboxvideo` in-tree atende o vídeo | Registrada na Fase 1 (19/12/2026) |

---

## 2. Visão de componentes

```text
┌──────────────────────────── Sessão gráfica Eonlux (X11) ─────────────────────────────┐
│                                                                                       │
│  Núcleo XFCE:  xfwm4 · xfce4-session · xfdesktop · xfconfd · xfce4-settings-daemon   │
│                xfce4-notifyd · xfce4-power-manager · Thunar · xfce-polkit ...         │
│                                                                                       │
│  Eonlux Shell (eonlux-shell):                                                        │
│    barra superior  +  dockbar  +  Launchpad  +  busca do sistema                      │
│                                                                                       │
│  Aplicativos Eonlux:                                                                  │
│    Eonlux Desktop  ·  Eonlux Care Center  ·  Safe Guardian                            │
└───────────────────────────────────────────────────────────────────────────────────────┘
        │ D-Bus (system bus)                 │ xfconf · Gio · libwnck · arquivos .desktop
        ▼                                    ▼
┌──────────────────────────────┐     Configurações do XFCE · aplicativos instalados
│ eonlux-care.service          │
│ coleta → normaliza → SQLite  │◄──── eonlux-guardian.timer / Safe Guardian
│ API org.eonlux.Care          │      (verificações preventivas agendadas e manuais)
└──────────────────────────────┘
```

### Responsabilidades de cada peça

- **Eonlux Shell** — desenha e gerencia a barra superior, a dockbar, o Launchpad e a busca. Não é um gerenciador de janelas: isso continua com o `xfwm4`. Também não desenha o papel de parede: isso continua com o `xfdesktop`.
- **Eonlux Care (serviço)** — coleta dados de hardware/software, guarda o histórico e responde a pedidos de atualização. Não tem interface gráfica própria.
- **Eonlux Care Center** — interface do Care; pede atualização completa ao abrir e mostra os dados.
- **Safe Guardian** — motor de verificações + interface; usa os dados do Care e executa checagens próprias de software.
- **Eonlux Desktop** — central de configurações que conversa com `xfconf`, com o tema e com o bloqueio da área de trabalho.
- **Tema Eonlux** — temas GTK 3 (claro/escuro), tema do `xfwm4`, ícones (incluindo os botões de janela), sons e assets de marca.

---

## 3. Fluxo de inicialização

```text
Firmware (BIOS legado no D260; UEFI sem Secure Boot em máquinas compatíveis)
        │
        ▼
Bootloader (GRUB2 com tema Eonlux; na mídia live, menu equivalente)
        │
        ▼
Kernel + initramfs
        │
        ▼
LOADING 1 — Plymouth (tema Eonlux)
  logo no terço superior · barra de progresso · mensagens humanizadas e reais
        │
        ▼
LightDM inicia o Xorg e faz autologin na sessão "eonlux" (sem mostrar o greeter)
        │
        ▼
LOADING 2 — eonlux-splash2 em tela cheia
  logo + frases sobre reutilizar hardware legado
  (enquanto o xfce4-session sobe por trás)
        │
        ▼
Desktop pronto: xfwm4 + xfdesktop (wallpaper) + xfconf + Eonlux Shell + serviços
        │
        ▼
Loading 2 fecha e revela o desktop
```

### Pontos importantes do fluxo

1. **Loading 1 (Plymouth)** termina quando o servidor gráfico sobe. Cada mensagem exibida deve corresponder a um evento real de inicialização (ver [03 — Experiência e interface](03-experiencia-e-interface.md)).
2. **Loading 2** é uma janela GTK em tela cheia, sem bordas, iniciada por um wrapper de sessão (`eonlux-session`). O `xfce4-session` sobe atrás dela. A janela só fecha quando os componentes essenciais sinalizam prontidão e depois de um tempo mínimo de leitura; há um tempo máximo de segurança para nunca prender o usuário numa tela de carregamento.
3. **Sem "flash" do XFCE padrão.** Os painéis padrão do XFCE não são exibidos; a configuração inicial já nasce com o Eonlux Shell, wallpaper e tema aplicados.
4. **Logout / troca de sessão:** o LightDM exibe um greeter com a identidade do Eonlux (visual definido junto com as imagens). O autologin vale para a inicialização.
5. **Instalador:** a ISO live usa Calamares com marca Eonlux; ao instalar, o sistema no disco recebe GRUB temático, Plymouth, sessão e pacotes Eonlux.

---

## 4. Sessão gráfica e área de trabalho

- **Gerenciador de janelas:** `xfwm4` com tema próprio, compositor habilitado no perfil Equilibrado/Completo e configuração leve no perfil Legado.
- **Área de trabalho:** `xfdesktop` cuidando do papel de parede (e, se aprovado, de ícones no desktop; o padrão proposto é desktop limpo).
- **Área útil (workarea):** a barra superior reserva o topo e a dockbar reserva a base via `_NET_WM_STRUT_PARTIAL`. Janelas maximizadas ocupam exatamente o espaço entre os dois, nunca por baixo deles. Em tela cheia legítima (vídeo, jogo), o shell se recolhe.
- **Notificações:** `xfce4-notifyd` com tema Eonlux (usado, por exemplo, pelos avisos do Safe Guardian).
- **Energia e rede:** `xfce4-power-manager` e NetworkManager (padrão do XFCE no Debian), com o Care apenas lendo os dados quando solicitado.
- **Autostart:** apenas serviços essenciais do XFCE e o Eonlux Shell; nada de aplicativos abrindo sozinhos no login.

---

## 5. Perfis de desempenho e transparência

O sistema detecta a capacidade da máquina e escolhe um perfil; o usuário pode sobrescrever no Eonlux Desktop.

| Perfil | Quando é sugerido | Comportamento visual |
|---|---|---|
| **Leve** | CPU Atom / ≤ 2 GB de RAM / GPU sem aceleração / compositor desligado | Sem blur; superfícies translúcidas com alpha fixo e cor sólida; sem sombras de janela; transições curtas ou ausentes; shell e Launchpad sem animações contínuas; fallback opaco se não houver compositor |
| **Equilibrado** | Máquinas intermediárias (4 GB, GPU integrada comum) | Transparência alpha, sombras leves, transições curtas |
| **Completo** | Máquinas mais potentes | Transparência e transições mais suaves, mantendo a mesma linguagem visual e sem dependência de WebGL/Electron |

Regras de transparência:

- A transparência é feita com **alpha** (canal RGBA) sobre superfícies de cor sólida — sem desfoque em tempo real, que é o efeito mais caro em GPUs legadas.
- O visual "fosco" vem do acabamento das superfícies (cor levemente dessaturada, borda sutil, opacidade ~80–90%), não de filtros de blur.
- O compositor é o do `xfwm4`, com sombras desligadas no perfil Leve.
- Se o compositor estiver desligado, o shell detecta e usa cores opacas equivalentes.

### Metas iniciais de desempenho (a calibrar nas primeiras medições)

| Métrica | Meta inicial (perfil Leve, 1024×600) |
|---|---|
| RAM ociosa com desktop pronto | ≤ 450 MB (ideal ≤ 400 MB) |
| CPU ociosa após 2 minutos | < 2% |
| RAM do `eonlux-shell` | ≤ 60 MB |
| RAM do `eonlux-care` em repouso | ≤ 25 MB; 0% de CPU |
| Boot em VM com SSD | ≤ 35 s até o desktop revelado |
| Boot no D260 (HDD, meta a calibrar) | ≤ 90 s até o desktop revelado |

As metas são referências de engenharia, não promessas: serão medidas e revisadas com dados reais da VM e do D260.

> **Nota do portão da Fase 1 (19/12/2026):** na base XFCE pura, a RAM ociosa medida foi 516–576 MB (perfis de 2 GB e 1 GB), acima da meta de ≤ 450 MB; a exceção foi aprovada pelo responsável e a meta será reavaliada nas Fases 4–5, com o Eonlux Shell e a revisão de serviços/autostart.

---

## 6. Memória: zram + swap em disco

Para dar fôlego a hardware legado sem depender só do disco rígido lento, o Eonlux usa duas camadas de swap com prioridades diferentes:

| Camada | Tamanho | Prioridade | Papel |
|---|---|---|---|
| **zram0** (`/dev/zram0`) | **75% da RAM total** (tamanho lógico; ver observação) | **100** (mais alta) | Swap comprimido na própria RAM; primeira escolha do kernel |
| **Swap em disco** (partição dedicada ou arquivo) | **4 GB** | **10** (mais baixa) | Reserva de segurança quando a zram enche ou em picos extremos de uso |

### Configuração adotada e calibrada (Fase 1, 19/12/2026)

- **zram:** `zram-tools` com `ALGO=lz4`, `PERCENT=75`, `PRIORITY=100` em `/etc/default/zramswap` (gerenciado pelo `build/scripts/provision-base.sh`). O **lz4** foi confirmado como padrão (D-21, 19/12/2026); `zstd` continua disponível trocando `ALGO=zstd` e reiniciando o `zramswap`, com ganho de compressão de ~44–46% em 1 vCPU mas perda expressiva em bogo ops sob a mesma carga.
- **Swap em disco:** 4 GiB. No sistema instalado, o Calamares criará uma **partição de swap de 4 GB** (proposta D-20); na VM de desenvolvimento e em instalações existentes, é usado o swapfile `/swapfile` de 4 GB. A ISO live usa zram por padrão (o swap em disco depende de haver disco/partição disponível).
- **Prioridades:** `swapon --show` mostra zram0 com prioridade 100 e `/swapfile` com prioridade 10, garantindo que o kernel use a zram primeiro.
- **zswap desligado:** `zswap.enabled=0` na linha de comando do kernel (`GRUB_CMDLINE_LINUX_DEFAULT`) para evitar compressão duplicada, já que o swap primário já é comprimido (zram).
- **Parâmetros de memória** em `/etc/sysctl.d/90-eonlux-memory.conf` (mantidos após os testes de pressão):
  - `vm.swappiness=150` — com zram rápida, favorece liberar páginas anônimas para a zram em vez de descartar cache; faixa de calibração: 100–180;
  - `vm.page-cluster=0` — leituras de swap em bloco unitário (adequado à zram); manter monitorado quando o swap em disco for acionado.
- **Ordem no boot:** o `zramswap.service` ativa a zram no início da inicialização e o `systemd`/`fstab` ativa o swap em disco; ambos ficam prontos antes de a área de trabalho abrir. O Loading 1 ganha a etapa real "Preparando memória e swap…".

### Resultados da calibração (Fase 1)

Medições completas em `tests/evidence/fase-01/metrics.md`.

- **Benchmark 60 s (`stress-ng --vm 1 --vm-bytes 120%`, CPU 0):** em 1 vCPU/1 GB, lz4 fez 2.045.748 bogo ops contra 1.292.503 do zstd, com zram TOTAL de 77,3 M contra 43,6 M (zstd comprime ~44% mais, mas é mais lento em CPU fraca); `/swapfile` não foi usado em nenhum run e não houve OOM. Em 2 vCPU/2 GB o lz4 também teve desempenho muito superior (1.807.983 contra 10.249 bogo ops).
- **Pressão de memória:** cargas de 100–150% usaram apenas zram nos dois perfis. No transbordo, o `/swapfile` só entrou com a zram cheia: 2 GB a 250% (zram 1.515.756 KiB cheia, `/swapfile` pico 1.498.376 KiB, 26/26 sondagens SSH rc=0, pior 2.409 ms) e 1 GB a 350% (zram 742.972 KiB cheia, `/swapfile` pico 1.059.528 KiB, 28/28 sondagens SSH rc=0, pior 2.233 ms). Sem OOM ou congelamento.
- **Decisão de algoritmo:** **lz4** confirmado como padrão (D-21, 19/12/2026); zstd configurável via `ALGO=`.

> **Observação importante:** `PERCENT=75` define o **tamanho lógico** do dispositivo zram como 75% da RAM total (ex.: 1,5 GB em uma máquina de 2 GB; 768 MB em uma de 1 GB). A memória física só é consumida conforme os dados são comprimidos — dados típicos comprimem para uma fração do tamanho lógico. Ainda assim, zram e sistema disputam a mesma RAM: os testes de pressão de memória são obrigatórios para calibrar tamanho, algoritmo e `swappiness`.

### Metas e verificações de memória

- `zramctl` deve reportar `/dev/zram0` com tamanho ≈ 75% da RAM, algoritmo configurado e dados comprimidos;
- `swapon --show` deve listar zram0 (prioridade 100) e o swap em disco de 4 GB (prioridade 10);
- sob pressão de memória, a zram deve encher antes de o swap em disco começar a ser usado de forma significativa;
- o sistema não pode travar nem entrar em thrashing prolongado no D260 (HDD) nem nas VMs de 1–2 GB;
- consumo da zram, swap em disco e eventos de OOM aparecem no Eonlux Care Center e nas verificações do Safe Guardian.

---

## 7. Adaptação a telas e proporções

- **Abordagem:** layout responsivo por largura e altura úteis (não apenas por resolução), com três classes iniciais: **Compacto** (base 1024×600), **Médio** e **Amplo** (até 1920×1080 e além).
- **Regra de ouro:** toda janela Eonlux ou do sistema deve caber inteira na área útil, com margens de segurança, em qualquer resolução suportada.
- **Estratégias:** grades fluidas (`GtkFlowBox`/`GtkGrid`), rolagem interna quando a altura não permite tudo de uma vez, barras laterais que viram abas/trilha de ícones no modo compacto, tamanhos mínimos de janela compatíveis com 1024×600, escala tipográfica e de ícones por classe.
- **Aplicativos de terceiros:** não controlamos o layout interno, mas garantimos que o gerenciador de janelas os mantenha dentro da área útil e que a escala de interface possa ser ajustada. Aplicativos com janela mínima maior que 1024×600 serão documentados como limitação (ex.: telas de vídeo/games em tela cheia).
- Detalhes de breakpoints, barra, dock e Launchpad estão em [03 — Experiência e interface](03-experiencia-e-interface.md).

---

## 8. Aplicativos Eonlux: integração técnica

- **Linguagem:** Python 3 + GTK 3 (PyGObject), compartilhando uma biblioteca interna (`eonlux_common`) para tema, D-Bus, formatação e widgets responsivos.
- **D-Bus (system bus):**
  - `org.eonlux.Care` — `/org/eonlux/Care`: `GetSnapshot()`, `RefreshAll()`, `GetLastUpdate()`, sinais `SnapshotUpdated` e `CollectionError`.
  - `org.eonlux.Guardian` — `/org/eonlux/Guardian`: `GetReport()`, `RunChecks()`, sinais de novo relatório.
  - `org.eonlux.Desktop` — `/org/eonlux/Desktop`: operações que exigem privilégio, como bloquear/desbloquear a área de trabalho via Polkit.
- **Armazenamento do Care:** SQLite em `/var/lib/eonlux-care/` (snapshot atual + histórico com retenção limitada, por exemplo 30 dias, para não crescer indefinidamente em discos antigos).
- **Configuração:** xfconf para o XFCE; arquivos próprios em `/etc/eonlux/` e `~/.config/eonlux/` quando necessário.
- **Empacotamento:** nomes provisórios de pacotes: `eonlux-shell`, `eonlux-theme`, `eonlux-branding`, `eonlux-boot`, `eonlux-session`, `eonlux-care`, `eonlux-care-center`, `eonlux-safe-guardian`, `eonlux-desktop`.
- A especificação funcional completa está em [04 — Aplicativos Eonlux](04-aplicativos-eonlux.md).

---

## 9. Build, empacotamento e distribuição

1. **Pacotes `.deb`** — cada componente tem sua pasta `debian/` e é construído com `dpkg-buildpackage` (ou `debuild`).
2. **VM de desenvolvimento** — Debian 13 + XFCE em VirtualBox, provisionada/aplicada por scripts versionados (`build/scripts/`), com snapshots antes de cada fase.
3. **ISO** — `live-build` com Debian 13, repositório local de pacotes Eonlux, Calamares e arte de boot. A ISO final é híbrida (BIOS legado + UEFI sem Secure Boot).
4. **CI no GitHub Actions** — lint (ShellCheck, Ruff), testes unitários (pytest), build dos `.deb`; geração de ISO sob demanda (`workflow_dispatch`) e em tags de release.
5. **Repositório APT do Eonlux** — planejado para uma fase posterior (atualizações dos aplicativos Eonlux além dos pacotes Debian). Não é necessário para as fases iniciais.

> **Observação sobre BIOS legado:** em imagens live do Debian, o BIOS costuma usar `isolinux` e o UEFI usa GRUB. O sistema instalado usa GRUB2 (BIOS e UEFI). O menu da mídia live no BIOS legado será tematizado de forma equivalente; o tema GRUB completo é obrigatório no sistema instalado e no boot UEFI.

---

## 10. Convenções do projeto

- **Idioma:** documentação e interface em português do Brasil (pt-BR); código, nomes de arquivos e APIs em inglês, salvo nomes próprios da marca.
- **Commits:** mensagens curtas no padrão `tipo: descrição` (`feat:`, `fix:`, `docs:`, `test:`, `build:`, `refactor:`).
- **Git:** branch `main` estável; uma branch por fase (`feat/fase-01-base`) e tag ao aprovar cada portão (`fase-01-ok`, depois `v0.1.0-alpha1` etc.).
- **Localização:** todos os textos de interface preparados para tradução (padrão pt-BR), mesmo que apenas pt-BR seja entregue no início.
- **Repositório:** `https://github.com/Dirgoro/eonlux_legacy` (público, branch `main`).
- **Licença:** código sob **GPL-3.0** (`LICENSE` já presente no repositório, commit inicial); imagens/artes com **todos os direitos reservados** (D-05, confirmada em 18/12/2026).

---

## 11. Riscos técnicos conhecidos

| Risco | Impacto | Mitigação |
|---|---|---|
| Sensores indisponíveis (CMOS, ventoinha, temperatura) variam por hardware | Care Center/Safe Guardian mostram menos dados que o ideal | Coleta por múltiplas fontes; estado explícito "não disponível neste equipamento"; nunca inventar valores |
| Drivers do GMA 3150 e desempenho real no D260 | VM não reproduz o hardware; compositor pode ficar lento | Perfil Leve com efeitos reduzidos; testes no D260 real; fallback opaco |
| Pouca RAM (1 GB) no D260 | Risco de engasgos com navegador e apps pesados | zram de 75% + swap de 4 GB com prioridade para a zram; metas de RAM; shell único; serviços sob demanda; conjunto enxuto de apps padrão |
| Thrashing com swap em HDD lento / ajuste agressivo de memória | Travamentos sob pressão extrema | Prioridade maior para zram; `swappiness` e `page-cluster` calibrados com testes de pressão em 1 GB e 2 GB; zswap desligado; Safe Guardian alerta sobre zram cheia, uso de swap em disco e OOM |
| Wi-Fi do D260 (varia entre Broadcom/Atheros) | Sem rede após instalar | Incluir componente `non-free-firmware` e firmware correspondente; validar no hardware real |
| Hardware 32 bits puro | Debian 13 é focado em 64 bits | Escopo inicial amd64 (D260 é 64 bits); confirmar em [07 — Decisões e pendências](07-decisoes-e-pendencias.md) |
| Tematização de boot em resoluções diferentes | Logo/menu cortados em 1024×600 ou 1080p | Tema responsivo ou variantes por resolução; teste obrigatório em 1024×600 e 1920×1080 |
| Segurança de boot | GRUB personalizado não é assinado | Documentar UEFI sem Secure Boot; foco em BIOS legado |
