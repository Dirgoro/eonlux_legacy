# 06 — Testes e qualidade

Qualidade no Eonlux não é uma etapa final: cada fase só é aprovada depois de passar pelo ciclo **Criação → Testes (T1) → Ajustes → Validação e regressão (T2)**.

---

## 1. Estratégia

1. **Testar cedo na VM real de desenvolvimento**, no perfil Legado (1024×600), e também em 1920×1080 para toda interface.
2. **Evidência para cada portão:** checklist preenchido, capturas de tela, logs e medições salvos em `tests/evidence/fase-XX/`.
3. **Regressão obrigatória:** ao validar uma fase, os testes das fases anteriores são repetidos (no mínimo o "smoke test" completo do boot até o desktop e os testes específicos das fases anteriores).
4. **Sem "quase pronto":** critério não atendido = fase volta para Ajustes.
5. **Nada de valor inventado:** sensores ausentes devem ser exibidos como indisponíveis nos testes também.

---

## 2. Perfis de máquina virtual (VirtualBox 7.2)

| Perfil | vCPU | RAM | Disco | Tela | Vídeo | Uso |
|---|---|---|---|---|---|---|
| **Legado** (`eonlux-dev-legacy`) | 2 (também testar com 1 quando possível) | 2 GB | 24 GB (4 GB de swap) | **1024×600** | 3D desligado, 2D ligado, **VBoxSVGA** (128 MB VRAM) | Desenvolvimento e todos os portões |
| **Legado 1 GB** (`eonlux-test-1gb`) | 1–2 (testado com 1) | 1 GB | 24 GB (4 GB de swap) | **1024×600** | Igual ao Legado | Testes de pressão de memória (zram + swap) e cenário mínimo |
| **Médio** (`eonlux-test-mid`) | 2 | 4 GB | 24 GB (4 GB de swap) | 1366×768 | 3D desligado | Testes de adaptação (Fases 5–13) |
| **Full HD** (`eonlux-test-fhd`) | 4 | 8 GB | 24 GB (4 GB de swap) | 1920×1080 | 3D desligado (perfil Leve) e ligado (perfil Completo) | Testes de adaptação e desempenho |
| **D260 real** | Atom do equipamento | RAM real do equipamento | Disco real | 1024×600 | GMA 3150 | Validação física em marcos e na Fase 13 |

Notas:

- A VM Legado é a principal. Os perfis Médio e Full HD podem ser derivados por clonagem da VM base para economizar tempo.
- **Snapshots:** criar `fase-XX-inicio` antes de cada fase e `fase-XX-ok` ao aprovar o portão. Testes de boot devem partir de um snapshot limpo ou de um boot completo real, não de uma sessão "já aquecida".
- O SSH e a coleta de arquivos usam a rede NAT e o OpenSSH nativo; **Guest Additions não são necessárias e não fazem parte da distro**. Na VM de desenvolvimento, o módulo `vboxguest` do Guest Additions 7.2.24 foi removido/blacklistado por travar o boot de forma intermitente no kernel 6.12 do Debian 13; o driver `vboxvideo` do kernel continua atendendo o vídeo (VBoxSVGA). `VMSVGA` foi testado e descartado por travar em tela preta 720×400 no Xorg.
- A resolução fixa da VM simula a tela do D260; não usar recurso de redimensionamento automático da janela do VirtualBox que mude a resolução durante os testes de layout.
- **Linha de base medida na Fase 1 (19/12/2026):** boot 25,9 s em 2 GB/2 vCPU (meta ≤ 35 s) e 51,9 s em 1 GB/1 vCPU; CPU ociosa ~100% idle; RAM ociosa 516–576 MB no XFCE puro (meta ≤ 450 MB não atingida; exceção aprovada no portão de 19/12/2026, com revisão prevista nas Fases 4–5). Detalhes em `tests/evidence/fase-01/metrics.md`.

---

## 3. Matriz de resoluções

| Resolução | Classe | Onde testar |
|---|---|---|
| **1024×600** | Compacto | Obrigatória em todas as fases |
| 1280×720 | Compacto | Fases 5–13 |
| 1366×768 | Médio | Fases 5–13 |
| 1600×900 | Médio | Fases 5–13 (ou no mínimo 1366×768 e 1920×1080) |
| **1920×1080** | Amplo | Obrigatória em todas as fases com interface |

Em cada resolução, verificar:

- barra superior inteira e sem sobreposição, incluindo logo, data completa, indicadores de volume/Wi-Fi/bateria (D-09) e relógio;
- dockbar inteira, com ícones fixos visíveis e sem corte mesmo com muitas janelas;
- Launchpad com grade utilizável, abas acessíveis e nomes conforme D-23;
- todas as janelas dos aplicativos Eonlux e da amostra do XFCE dentro da área útil;
- botões de janela à esquerda, na ordem e formas corretas;
- textos legíveis e sem truncamentos indevidos.

---

## 4. Tipos de teste

### 4.1 Testes automatizados (rodam em CI e/ou na VM)

- **Unitários (pytest):** biblioteca do Care (coletores com fixtures de `sysfs`/`proc`/saídas simuladas), regras do Safe Guardian, backend do Eonlux Desktop (validação/lógica), utilidades do shell (ordenação alfabética pt-BR, mapeamento de categorias, agrupamento de janelas com dados simulados).
- **Lint:** Ruff (Python), ShellCheck (scripts), validação de arquivos `.desktop` (`desktop-file-validate`), XML D-Bus.
- **D-Bus:** chamadas reais com `busctl`/`gdbus` na VM para `org.eonlux.Care` e `org.eonlux.Guardian` (métodos, sinais, erros).
- **Geometria de janelas:** script com `wmctrl`/`xdotool`/`xwininfo` que abre cada app Eonlux e uma amostra do XFCE em cada resolução e falha se alguma janela ultrapassar a área útil.
- **Smoke test de sessão:** script na VM que verifica processos essenciais (`xfwm4`, `xfdesktop`, `xfconfd`, `eonlux-shell`, `eonlux-care`), ausência de painéis padrão do XFCE e `systemctl --failed` limpo.
- **Pacotes:** `lintian` nos `.deb` da Fase 13.

Testes de interface que dependem de compositor/GPU (transparência real, sensação de fluidez) são complementados por verificação visual manual; testes com Xvfb no CI cobrem lógica e layout básico, não substituem a VM.

### 4.2 Testes manuais guiados (checklist por fase)

Cada fase tem sua lista no [roadmap](02-roadmap-fases.md). Os checklists ficam em `tests/evidence/fase-XX/checklist.md`, com resultado `OK / FALHOU / N/A` e observações.

### 4.3 Testes visuais

- Capturas de tela em 1024×600 e 1920×1080 (e demais resoluções da matriz) para cada tela alterada.
- Para o boot (Fases 2–4), gravação de vídeo ou sequência de capturas quadro a quadro da VM (`VBoxManage controlvm ... video`/capturas periódicas ou gravação da janela da VM).
- Comparação lado a lado com as imagens de referência recebidas (catalogadas em [05 — Identidade visual e assets](05-identidade-visual-e-assets.md)), usando estes pares:

| Tela / fase | Referência em `assets/incoming/` | Pontos conferidos |
|---|---|---|
| Bootloader (Fase 2) | `Designer Visual/Bootloader.jpg` (composição), `background_bootloader.png`, `menu_frame_bootloader.png`, `eonlux-logo.svg` | Logo centralizado acima da caixa; moldura translúcida com borda ciano; item selecionado; textos em pt-BR; sem cortes em 1024×600 e 1920×1080 |
| Loading 1 (Fase 3) | `Designer Visual/loading_1.png` (fundo) + composição do doc 03 | Logo no terço superior; barra e status legíveis sobre fundo claro; mensagens reais |
| Loading 2 (Fase 4) | `Designer Visual/loading_2.jpeg` (fundo) + composição do doc 03 | Frase legível e centrada sem cobrir a estrela; troca suave; logo no topo |
| Desktop, barra, dock, Launchpad (Fases 4–7) | `aparência_desktop.jpg`, `Designer Menu iniciar.png`, `Eonlux Safe Guardian_notificações.jpg`, `eonlux-wallpaper-1.jpg`, `Wallpaper/eonlux-wallpaper-*.jpg`, `Ícones/eonlux-launchpad.svg` | Wallpaper aplicado; barra e pílula translúcidas conforme D-09 (incluindo volume, Wi-Fi e bateria); logo, apps, Launchpad e Lixeira nas posições corretas; Launchpad translúcido com abas no topo, aba Todos alfabética sem seções e abas mistas de D-23 |
| Tema e janelas (Fase 8) | `Eonlux Desktop.png`, `Safe Guardian.png`, `Eonlux Care Center - Visão Resumida.png`, `LegacyOS - Explorador de arquivos.png`, `LegacyOS - Terminal com navegador.png` | Paleta azul-marinho/acento azul, cantos arredondados, transparência fosca leve, legibilidade; **botões de janela conforme o briefing/D-22** (não os dos mockups) |
| Eonlux Desktop (Fase 9) | `Eonlux Desktop.png`, `Ícones/eonlux-settings.svg` | Layout de Aparência (Claro/Escuro/Automático, modo noturno, transparência, animações, intensidade do vidro) e demais seções; janela cabe em 1024×600 |
| Care Center (Fase 11) | `Eonlux Care Center - Visão Resumida.png`, `Designer (1).png`, `Eonlux Care Centrer.jpg`, `Ícones/eonlux-care-center.svg` | Navegação lateral, cartões, resumo, seção Processador e memória com RAM/zram/swap; dados reais conferidos com `free`, `swapon --show` e `zramctl` |
| Safe Guardian (Fase 12) | `Safe Guardian.png`, `Eonlux Safe Guardian_notificações.jpg`, `Designer (2).png`, `Ícones/eonlux-guardian.svg` | Indicador de estado, alertas com severidade, painel/abas Notificações–Saúde Rápida–Ações e notificações desktop; nada de itens ilustrativos fora do escopo (firewall/antivírus) |

- **Marca:** nenhuma tela final pode exibir "LegacyOS" ou o antigo ícone "L" — os textos e ícones finais usam a marca oficial (Eonlux) e os arquivos de `Ícones/`/`eonlux-logo.svg`.
- **Divergências conhecidas:** os mockups mostram botões de janela à direita (— □ ×) e indicadores de volume/Wi-Fi/bateria na barra. A decisão D-22 mantém os botões à esquerda com formas próprias; a D-09 confirmou os indicadores. Os testes seguem essas decisões, não o que o mockup mostra quando houver conflito.
- As capturas de evidência ficam em `tests/evidence/fase-XX/`.

### 4.4 Testes de desempenho e recursos

Coletar em cada fase relevante (1, 4, 5, 6, 7, 8, 9, 11, 12 e 13):

| Métrica | Como medir | Meta inicial (perfil Leve) |
|---|---|---|
| Tempo de boot até desktop revelado | cronômetro na gravação + `systemd-analyze` | VM/SSD ≤ 35 s; D260 ≤ 90 s (calibrar) |
| Tempo de cada etapa (bootloader, Loading 1, Loading 2) | `systemd-analyze` + observação | Sem regressão grande entre fases |
| RAM ociosa com desktop pronto | `free -m` após 2 min sem uso | ≤ 450 MB (ideal ≤ 400 MB) |
| zram (tamanho, compressão e uso) | `zramctl`, `/sys/block/zram0/*` | 75% da RAM, prioridade 100; sem consumo excessivo de RAM física em repouso |
| Swap em disco | `swapon --show`, `vmstat`, `/proc/swaps` | 4 GB, prioridade 10; pouco ou nenhum uso em repouso e sob carga moderada; sem thrashing sob pressão |
| RAM do shell / Care / apps | RSS via `/proc/<pid>/status` ou `ps_mem` | shell ≤ 60 MB; Care ≤ 25 MB em repouso |
| CPU ociosa | `top`/`pidstat` por 30 s após 2 min | < 2% |
| CPU ao abrir/fechar Launchpad e busca | observação + `pidstat` | Sem picos prolongados; fecha em < 300 ms na VM |
| Disco | `du`/tamanho dos pacotes e da ISO | Orçamento definido na Fase 13 |

Metas não atingidas exigem: (a) otimização, ou (b) registro da exceção com justificativa e aprovação explícita antes de avançar.

**Medições da Fase 1 (19/12/2026):** boot 25,9 s (2 GB) / 51,9 s (1 GB); CPU ociosa 99–100% idle; RAM ociosa 516–576 MB (2 GB) e 560–570 MB (1 GB), acima da meta de 450 MB na base XFCE pura — exceção aprovada no portão de 19/12/2026, com revisão nas Fases 4–5; zram em repouso 0 B usados, sem uso de `/swapfile`. Evidências e leitura completa em `tests/evidence/fase-01/metrics.md`.

### 4.5 Testes de pressão de memória

Executar na Fase 1 (calibração) e repetir nas Fases 4, 10–13 (regressão) nos perfis de 2 GB e 1 GB. Scripts versionados: `build/scripts/benchmark-memory.sh` (lz4 × zstd) e `build/scripts/pressure-memory.sh` (carga + amostragem + responsividade):

1. Confirmar a configuração: `zramctl` (zram0 com 75% da RAM, algoritmo ativo), `swapon --show` (zram0 prioridade 100; swap em disco de 4 GB com prioridade 10), `sysctl vm.swappiness vm.page-cluster` e `zswap.enabled=0` na linha de comando do kernel.
2. Gerar carga de memória crescente (ex.: `stress-ng --vm` com 100%, 125% e 150% da RAM, com timeout) enquanto se observa `zramctl`, `swapon --show`, `vmstat 1` e a responsividade do desktop.
3. Critérios: a zram deve ser usada primeiro; o swap em disco só deve receber páginas quando a zram encher; não pode haver congelamento prolongado, OOM não solicitado nem thrashing sustentado no HDD.
4. Comparar lz4 × zstd em 1 vCPU (taxa de compressão × uso de CPU × responsividade) e registrar a decisão de algoritmo e de `swappiness` em [01 — Arquitetura](01-arquitetura.md).
5. No D260 real, repetir com uso realista (navegador com várias abas) e registrar as métricas no relatório da Fase 13.

Notas de execução:

- `stress-ng --vm-bytes %` calcula o percentual sobre a **memória disponível no início** do teste, não sobre a RAM total; comparar runs sempre pela memória efetiva registrada no log.
- Em cargas altas o `stress-ng` pode estourar o timeout e reportar `bogo ops 0`; isso não caracteriza OOM — conferir `Result: no OOM kill detected` e o journal do kernel.
- Antes de cada run, garantir swap limpo: reiniciar o `/swapfile` com `swapoff`/`swapon -p 10` (para não perder a prioridade 10) e não deixar páginas residuais de testes anteriores na zram; o `benchmark-memory.sh` troca o algoritmo com `hot_remove`/`hot_add` e restaura o algoritmo original ao final.
- Resultado da Fase 1: zram usada primeiro; `/swapfile` acionado só no transbordo (2 GB a 250%: pico 1.498.376 KiB; 1 GB a 350%: pico 1.059.528 KiB); sem OOM; sondagens SSH 26/26 e 28/28 com rc=0 (pior caso ~2,4 s). lz4 confirmado como padrão (D-21, 19/12/2026).

### 4.6 Validação no Acer Aspire One D260 (hardware real)

A VM não reproduz o GMA 3150, o disco rígido lento, o Wi-Fi nem os sensores do D260. Sempre que possível, validar no equipamento real nos marcos:

- **Após a Fase 4:** boot completo e desktop.
- **Após a Fase 6:** barra, dockbar e uso geral.
- **Após a Fase 8:** tema e botões de janela.
- **Fase 13:** validação completa (boot, Wi-Fi, áudio, teclado ABNT2, suspensão, sensores disponíveis, desempenho, limitações).

Itens a registrar no D260: `xrandr` (1024×600), driver de vídeo em uso, firmware de Wi-Fi, tempo de boot real, RAM/CPU ociosos, temperatura/ventoinha/CMOS disponíveis, comportamento do compositor e impressões de fluidez.

---

## 5. Definição de "Pronto" (Definition of Done) por fase

Uma fase só é considerada pronta quando **todos** os itens abaixo forem verdadeiros:

- [ ] Entregáveis da fase implementados e versionados na branch da fase.
- [ ] Critérios de aceite específicos da fase (no roadmap) atendidos.
- [ ] Testes T1 executados; falhas corrigidas e retestadas.
- [ ] Regressão das fases anteriores aprovada.
- [ ] Matriz de resolução aplicável à fase aprovada (mínimo 1024×600 e 1920×1080; matriz completa para shell/tema/apps).
- [ ] Métricas de desempenho coletadas e dentro das metas (ou exceção documentada e aprovada).
- [ ] Evidências salvas em `tests/evidence/fase-XX/` (checklist, capturas, métricas, logs).
- [ ] Documentação atualizada (README, arquitetura, decisões, limitações).
- [ ] Script de provisionamento/build reproduz o estado da fase (quando aplicável).
- [ ] Snapshot `fase-XX-ok`, merge na `main` e tag da fase.
- [ ] Aprovação explícita do responsável para iniciar a próxima fase.

---

## 6. Estrutura de evidências

```text
tests/
├─ unit/                         # testes pytest (Python)
├─ integration/                  # scripts de teste D-Bus e geometria de janelas
├─ fixtures/                     # dados simulados de /sys, smartctl, .desktop etc.
└─ evidence/
   └─ fase-XX/
      ├─ checklist.md            # resultados OK / FALHOU / N/A
      ├─ metrics.md              # RAM, CPU, boot, tamanhos
      ├─ logs/                   # saídas relevantes (systemd-analyze, busctl, etc.)
      └─ screenshots/            # capturas 1024x600, 1920x1080, ...
```

---

## 7. Ferramentas previstas

- **Dentro da VM:** `xdotool`, `wmctrl`, `x11-utils` (`xrandr`, `xdpyinfo`, `xwininfo`), `scrot` ou `xfce4-screenshooter`/ImageMagick, `busctl`, `smartmontools`, `lm-sensors`, `stress-ng`, `zramctl`, `util-linux` (`swapon`, `lsblk`), `procps` (`vmstat`, `free`), `pytest`, `ruff`, `shellcheck`, `lintian`, `systemd-analyze`, `pidstat`.
- **No Windows (host):** VirtualBox 7.2 (`VBoxManage` para snapshots, capturas e controle), Git, GitHub CLI, SSH para a VM.
- **No GitHub Actions:** container Debian 13 para lint, testes unitários, build de `.deb` e geração da ISO.

---

## 8. Riscos e limitações dos testes

- **VM ≠ D260:** desempenho gráfico, Wi-Fi, áudio, ventoinha, temperatura e CMOS só são confiáveis no equipamento real.
- **Compositor em VM:** o comportamento de transparência pode variar com o controlador gráfico virtual; testar também com compositor desligado (fallback opaco).
- **Instabilidade de boot:** Plymouth/GRUB podem falhar de forma intermitente; por isso os portões das Fases 2–4 exigem múltiplos boots consecutivos.
- **Aplicativos de terceiros:** nem todo app externo respeita o tema ou cabe em 1024×600; a amostra oficial de teste está definida na Fase 8 e os casos fora do controle do projeto serão documentados.
- **Virtualização gráfica:** o controlador `VMSVGA` travou em tela preta 720×400 no Xorg do Debian 13 e as Guest Additions 7.2.24 travaram o boot pelo `vboxguest` (deadlock no kernel 6.12); os testes usam `VBoxSVGA` sem Guest Additions. Mensagens `vboxvideo` (`vbva_enable`/`hgsmi_get_mode_hints`) e `systemd-ssh-generator` (AF_VSOCK) aparecem no journal sem causar falha de vídeo, rede ou unidade.
- **Perfil de 1 GB:** com 1 vCPU, o boot e o desktop levam mais tempo (boot ~52 s; `xfdesktop` pode demorar a aparecer na primeira checagem logo após o login). Nos testes, aguardar o desktop estabilizar antes de capturar tela ou concluir ausência de processo.
- **Ambiente sem `wmctrl`/`xdotool`/`pactl`:** a validação da Fase 1 usou `xwininfo`, `xprop`, `xdpyinfo`, `xrandr` e `wpctl`/`pw-play`; essas ferramentas serão instaladas quando os testes automatizados de geometria/janela forem implementados.
