# 02 — Roadmap e fases

O projeto avança em fases sequenciais. **Nenhuma fase começa antes de o portão da fase anterior ser aprovado.** Cada fase segue o mesmo ciclo:

```text
Criação (C)  →  Testes (T1)  →  Ajustes (A)  →  Validação e regressão (T2)  →  Aprovação / tag
```

- **Criação (C):** implementar os entregáveis da fase em branch própria.
- **Testes (T1):** executar os testes funcionais e de tela previstos, coletando evidências (checklists, logs, capturas).
- **Ajustes (A):** corrigir tudo que falhou ou ficou abaixo do padrão.
- **Validação (T2):** repetir os testes da fase, rodar a regressão das fases anteriores e medir desempenho.
- **Aprovação:** revisão do portão, merge na `main`, tag e snapshot da VM. Só então começa a próxima fase.

A definição completa de "pronto" e a matriz de testes estão em [06 — Testes e qualidade](06-testes-e-qualidade.md).

---

## Visão geral

| Fase | Nome | Status |
|---|---|---|
| 0 | Fundação e organização | **Aprovada em 18/12/2026** |
| 1 | Base Debian 13 + XFCE funcional na VM | **Aprovada em 19/12/2026** |
| 2 | Bootloader (GRUB) | Pendente |
| 3 | Loading 1 (Plymouth) | Pendente |
| 4 | Loading 2, sessão Eonlux e desktop base | Pendente |
| 5 | Barra superior e busca do sistema | Pendente |
| 6 | Dockbar | Pendente |
| 7 | Launchpad | Pendente |
| 8 | Tema visual e janelas do sistema | Pendente |
| 9 | Eonlux Desktop | Pendente |
| 10 | Eonlux Care (serviço) | Pendente |
| 11 | Eonlux Care Center | Pendente |
| 12 | Safe Guardian | Pendente |
| 13 | Empacotamento, ISO, regressão final e alpha | Pendente |

> **Ordem dos aplicativos:** o Eonlux Care vem antes do Care Center e do Safe Guardian porque é a fonte de dados dos dois. O Eonlux Desktop vem antes para que tema, wallpaper, sons e zoom já estejam operacionais quando os demais apps forem construídos.

---

## Fase 0 — Fundação e organização

**Objetivo:** alinhar escopo, arquitetura, fases, critérios de aceite e assets antes de escrever código de sistema.

**Entregáveis**
- Documentação do projeto (este conjunto em `docs/`).
- Estrutura inicial do repositório e `.gitignore`.
- Manifesto de assets em [05 — Identidade visual e assets](05-identidade-visual-e-assets.md): **31 imagens recebidas em 17/12/2026**, preservadas em `assets/incoming/` e catalogadas por slot, com pendências marcadas.
- Lista de decisões em [07 — Decisões e pendências](07-decisoes-e-pendencias.md) (D-05 resolvida: repositório público, código GPL-3.0).
- Repositório GitHub configurado: remoto `origin` para `https://github.com/Dirgoro/eonlux_legacy`, branch `main` rastreando `origin/main`, `LICENSE` (GPL-3.0) preservado. Issues/milestones e proteção de branch ficam para quando o GitHub CLI estiver autenticado.
- Imagens recebidas e catalogadas em `assets/incoming/`.

**Portão de aprovação**
- [x] Documentação revisada e aprovada.
- [x] Decisões que bloqueiam a Fase 1 respondidas (D-01 a D-04) e decisões visuais D-09, D-22 e D-23 confirmadas.
- [x] Imagens recebidas e conferidas contra o manifesto (as que faltarem ficam marcadas como pendentes para a fase que as usa).
- [x] Link do repositório GitHub recebido e remoto configurado.
- [x] Aprovação explícita para iniciar a Fase 1 (18/12/2026).

---

## Fase 1 — Base Debian 13 + XFCE funcional na VM

**Início:** 18/12/2026.
**Objetivo:** ter o Debian 13 com XFCE abrindo funcional em uma VM com perfil de hardware legado, de forma reproduzível.
**Situação em 19/12/2026:** entregáveis concluídos, testes executados nos perfis de 2 GB e 1 GB e **portão aprovado pelo responsável em 19/12/2026** (exceção de RAM ociosa aceita; D-21 confirmada com lz4). Evidências em `tests/evidence/fase-01/` (`checklist.md`, `metrics.md`, `logs/`, `screenshots/`).

**Entregáveis**
- VM `eonlux-dev-legacy` no VirtualBox 7.2:
  - 2 vCPU (1 também deve funcionar), 2 GB de RAM (perfil principal), disco de 24 GB (sendo 4 GB para o swapfile `/swapfile`), rede NAT, áudio habilitado. Criar também um perfil de teste com **1 GB de RAM** para validar o cenário mais apertado.
  - Tela **1024×600** fixa, aceleração 3D desligada, controlador gráfico **VBoxSVGA** (validado no teste; VMSVGA descartado por travar em tela preta 720×400 no Xorg do Debian 13).
- Debian 13 `amd64` com task XFCE instalado, componente `non-free-firmware` habilitado (firmware de Wi-Fi etc.).
- **Memória (zram + swap):**
  - zram com **75% da RAM** (`PERCENT=75`), algoritmo inicial **lz4**, prioridade **100**;
  - swap em disco de **4 GB** (swapfile `/swapfile` na VM de desenvolvimento), prioridade **10**;
  - `zswap.enabled=0` na linha de comando do kernel e `/etc/sysctl.d/90-eonlux-memory.conf` com a proposta inicial (`vm.swappiness=150`, `vm.page-cluster=0`), conforme [01 — Arquitetura](01-arquitetura.md#6-memória-zram--swap-em-disco);
  - script de configuração idempotente e reversível, com benchmark lz4 × zstd em 1 vCPU para calibrar a escolha.
- Usuário de desenvolvimento configurado, acesso SSH por porta encaminhada e/ou área de transferência.
- Script `build/scripts/provision-base.sh` idempotente, versionado, que documenta e reaplica a configuração base (incluindo a de memória).
- Snapshot limpo da VM: `fase-00-limpo` e, ao final, `fase-01-base`.
- Medições iniciais registradas: tempo de boot (`systemd-analyze`), RAM ociosa (`free -m`), uso de CPU ocioso, uso/compressão da zram, versões dos componentes principais e resultado do teste de pressão de memória.

**Resultados (19/12/2026)**
- Controlador gráfico **VBoxSVGA** (3D desligado, 128 MB VRAM) validado em 1024×600; `VMSVGA` descartado (tela preta 720×400). Guest Additions 7.2.24 removidas (deadlock do `vboxguest` no kernel 6.12); SSH/coleta via NAT + OpenSSH.
- Perfis: `eonlux-dev-legacy` (2 GB, 2 vCPU) e clone `eonlux-test-1gb` (1 GB, 1 vCPU); snapshots `fase-00-limpo` (`bf2a649b-5216-4031-92e4-ddab5236d3ff`) e `fase-01-base` (`c4dac03f-dd8a-4d9b-ae5b-789df40c2c44`).
- Memória: zram lz4 75% (prio 100) + `/swapfile` 4 GiB (prio 10), `zswap.enabled=0`, `vm.swappiness=150`, `vm.page-cluster=0`; benchmark e testes de pressão (100–150% e transbordo 250% em 2 GB / 350% em 1 GB) sem OOM, com zram usada primeiro e `/swapfile` só no transbordo; lz4 recomendado como padrão (D-21).
- Boot limpo: 25,9 s em 2 GB (meta ≤ 35 s) e 51,9 s em 1 GB; CPU ociosa ~100% idle; RAM ociosa 516–576 MB (meta ≤ 450 MB não atingida na base XFCE pura — exceção registrada para decisão no portão).

**Testes (T1)**
- Boot completo até o desktop XFCE em 1024×600, sem tela preta, artefatos ou erro crítico no journal.
- Rede (NAT), áudio (teste de som), terminal, Thunar e navegador abrindo.
- Resolução confirmada com `xrandr` = 1024×600.
- `systemctl --failed` sem unidades falhando por causa da configuração base.
- **Memória:** `zramctl` mostrando `/dev/zram0` com tamanho ≈ 75% da RAM e algoritmo ativo; `swapon --show` listando zram0 (prioridade 100) e o swap em disco de 4 GB (prioridade 10); `sysctl vm.swappiness vm.page-cluster` e linha de comando com `zswap.enabled=0` conferidos.
- **Pressão de memória:** carga sintética (ex.: `stress-ng --vm`) em 2 GB e em 1 GB de RAM; confirmar que a zram é usada primeiro, que o swap em disco só entra quando necessário e que o sistema continua responsivo (sem congelar/thrashing); registrar `zramctl`, `swapon --show`, `vmstat` e `journalctl` (sem OOM).
- Executar o script de provisionamento uma segunda vez sem efeitos colaterais.

**Ajustes (A) / Validação (T2)**
- Corrigir controlador gráfico, teclado ABNT2/pt-BR, fuso horário, áudio ou rede conforme necessário.
- Calibrar zram (lz4 × zstd), `swappiness` e `page-cluster` com base nos testes de pressão; registrar os valores finais em [01 — Arquitetura](01-arquitetura.md).
- Reboot limpo + repetição dos testes + evidências em `tests/evidence/fase-01/`.

**Portão de aprovação — aprovado em 19/12/2026**
- [x] Debian 13 + XFCE funcional na VM em 1024×600.
- [x] zram (75% da RAM) + swap em disco (4 GB) ativos, priorizados corretamente e aprovados nos testes de pressão de memória em 1 GB e 2 GB.
- [x] Provisionamento reproduzível a partir do snapshot limpo.
- [x] Métricas iniciais registradas.
- [x] Snapshot `fase-01-base` criado e documentação atualizada.
- [x] Exceção de RAM ociosa aprovada (revisão nas Fases 4–5) e D-21 confirmada (lz4).

---

## Fase 2 — Bootloader (GRUB)

**Objetivo:** aplicar a identidade do Eonlux ao bootloader: imagem de fundo enviada e logo do sistema centralizado acima da caixa de seleção.

**Entregáveis**
- Tema GRUB2 do Eonlux (pacote `eonlux-boot` ou equivalente) com:
  - imagem de fundo oficial `assets/incoming/Designer Visual/background_bootloader.png` (adaptada por resolução; avaliar a variante clara `bootloader_final_Claro.jpeg`);
  - logo centralizado horizontalmente, acima da caixa de menu (`eonlux-logo.svg` / `logo.png`);
  - caixa de seleção com a moldura `menu_frame_bootloader.png` fatiada (nine-patch) ou redesenhada a partir dela, item selecionado, barra de tempo e tipografia no estilo do sistema;
  - textos em pt-BR (o mockup `Bootloader.jpg` está em inglês) e nome/versão conforme D-04;
  - coordenadas responsivas ou variantes de arte para 1024×600, 1366×768 e 1920×1080.
- `/etc/default/grub` configurado (`GRUB_THEME`, `GRUB_GFXMODE`, timeout, entradas) e regeneração via `grub-mkconfig`/`update-grub`.
- Estratégia para o menu da mídia live no BIOS legado (`isolinux` tematizado equivalente), documentada para a Fase 13.
- Scripts de geração de assets de boot a partir das imagens originais.

**Testes (T1)**
- Boot em 1024×600 e 1920×1080: fundo, logo e menu inteiros, sem cortes ou sobreposição.
- Navegação por teclado, seleção visível, barra de tempo e boot pela entrada padrão.
- Regenerar o GRUB várias vezes mantém o tema; remover o pacote restaura o tema padrão sem quebrar o boot.
- Teste de falha: se a imagem não carregar, o menu continua legível e funcional (fallback).

**Portão de aprovação**
- [ ] Tela de boot fiel às imagens de referência nas duas resoluções.
- [ ] Boot padrão e recuperação funcionando.
- [ ] Sem regressão na Fase 1.

---

## Fase 3 — Loading 1 (Plymouth)

**Objetivo:** primeira tela de carregamento com logo centralizado no terço superior, barra de progresso e mensagens humanizadas sobre o que está sendo carregado.

**Entregáveis**
- Tema Plymouth do Eonlux: fundo claro `assets/incoming/Designer Visual/loading_1.png` adaptado por resolução, logo no terço superior, barra de progresso e linha de status em azul-marinho/azul Eonlux (contraste sobre o fundo claro; a arte não traz logo, barra nem texto embutidos).
- Mecanismo de mensagens reais: unidades `oneshot` ordenadas (ou monitor de jobs) que chamam um helper e informam etapa + progresso ao Plymouth, por exemplo:
  - "Preparando o sistema…"
  - "Carregando configurações de som…"
  - "Verificando bateria e energia…"
  - "Carregando configurações de rede…"
  - "Preparando armazenamento e periféricos…"
  - "Preparando a área de trabalho…"
- Parâmetros de kernel (`quiet splash` etc.), `update-initramfs` e fallback seguro caso o Plymouth falhe.
- Transição limpa para o servidor gráfico (sem piscar texto do console).

**Testes (T1)**
- Cada mensagem aparece apenas quando o evento correspondente realmente acontece.
- Barra avança de forma monotônica até o fim; nunca trava em 100% antes da hora.
- Boot em 1024×600 e 1920×1080 sem cortes; texto legível.
- Múltiplos boots consecutivos (no mínimo 5) sem falha intermitente.
- Impacto no tempo de boot medido e comparado com a Fase 1.

**Portão de aprovação**
- [ ] Tela fiel às imagens, mensagens claras e verdadeiras, transição limpa para a Fase 4.
- [ ] Fallback funcional e sem regressão nas fases anteriores.

---

## Fase 4 — Loading 2, sessão Eonlux e desktop base

**Objetivo:** segunda tela de carregamento com frases sobre reutilizar hardware legado e, em seguida, o desktop com o papel de parede exclusivo do Eonlux já 100% carregado.

**Entregáveis**
- Sessão X11 própria `eonlux` (arquivo `.desktop` em `/usr/share/xsessions/`) com wrapper `eonlux-session`.
- LightDM com autologin na sessão `eonlux` (sem greeter no boot) e fallback de greeter tematizado para logout.
- Aplicativo `eonlux-splash2` (Loading 2):
  - tela cheia, sem bordas, em todos os monitores (primário recebe o conteúdo), usando a arte `assets/incoming/Designer Visual/loading_2.jpeg` (azul-marinho orbital, sem logo nem frase embutidos) adaptada por resolução;
  - logo e frases de incentivo à reutilização de hardware legado em branco/azul-claro, com troca suave;
  - tempo mínimo de exibição, fechamento somente quando o desktop estiver pronto e tempo máximo de segurança.
- Integração com o `xfce4-session`: `xfwm4`, `xfdesktop` com o wallpaper do Eonlux (`assets/incoming/Wallpaper/eonlux-wallpaper-1.jpg`, adaptado por resolução), `xfconfd`, `xfce4-settings-daemon`, `xfce4-notifyd` e `xfce4-power-manager`.
- Configuração padrão do XFCE sem os painéis padrão (o Eonlux Shell entra nas fases 5–7; na prontidão, o wrapper prevê a chegada dele).
- Conjunto de frases do Loading 2 versionado e revisável.

**Testes (T1)**
- Gravação quadro a quadro da sequência: GRUB → Loading 1 → Loading 2 → desktop, sem "flash" do XFCE padrão, do cursor ou de janela sem tema.
- O desktop revelado já está completo: wallpaper aplicado, `xfwm4` ativo, nenhum painel padrão visível.
- Se algum componente atrasar, o Loading 2 permanece até o limite máximo e libera o uso sem travar a sessão.
- Logout encerra a sessão corretamente e o greeter aparece tematizado; novo login funciona.
- Teste em 1024×600 e 1920×1080.

**Portão de aprovação**
- [ ] Sequência de boot completa e fluida nas duas resoluções.
- [ ] Desktop base 100% carregado ao fim do Loading 2.
- [ ] Sessão, logout e login funcionando; sem regressão nas fases anteriores.

---

## Fase 5 — Barra superior e busca do sistema

**Objetivo:** implementar a barra superior do Eonlux Shell e a busca aberta pelo logo.

**Entregáveis (eonlux-shell, parte 1)**
- Processo `eonlux-shell` com a janela da barra superior (tipo dock, sempre no topo), reservando o topo via `_NET_WM_STRUT_PARTIAL`.
- **Esquerda:** logo do sistema; ao clicar, abre a busca do sistema.
- **Centro:** data por extenso com dia da semana, dia do mês e ano, em pt-BR (ex.: "quinta-feira, 17 de dezembro de 2026").
- **Direita:** indicadores de volume, Wi-Fi e bateria (D-09 confirmada) + botão de calendário com popup mensal (navegação de meses, dia atual destacado) + relógio em formato 24h (`HH:MM`). Indicadores usam dados reais (NetworkManager/UPower/áudio) e são ocultados quando o hardware não existe.
- Busca do sistema: campo com foco automático; resultados de aplicativos instalados, painéis de configuração do XFCE/Eonlux e ações (desligar, reiniciar, suspender, bloquear, encerrar sessão); navegação por teclado.
- Classes responsivas (Compacto/Médio/Amplo) e detecção inicial de perfil de desempenho.
- Suporte a compositor ligado/desligado (translúcido vs. opaco).

**Testes (T1)**
- Barra inteira visível em 1024×600, 1280×720, 1366×768, 1600×900 e 1920×1080, sem sobreposição entre logo, data, indicadores e relógio.
- Indicadores de volume, Wi-Fi e bateria refletem o estado real; clicar abre o controle correspondente; sem hardware/sensor, o indicador é ocultado.
- Data correta no fuso/localidade pt-BR e atualização na virada do dia; relógio sempre em 24h e sem atraso perceptível.
- Calendário abre, navega e fecha; clicar fora/Esc fecha.
- Busca encontra e abre apps, configurações e ações; não abre com foco perdido; Esc fecha.
- Janelas maximizadas começam abaixo da barra (workarea correta).
- Medições: RAM e CPU do shell em repouso; CPU ao abrir busca; comportamento com compositor desligado.

**Portão de aprovação**
- [ ] Barra fiel às imagens e 100% funcional em todas as resoluções da matriz.
- [ ] Busca funcional e leve; sem regressão nas fases anteriores.

---

## Fase 6 — Dockbar

**Objetivo:** dockbar inferior flutuante, translúcida e expansível, com todos os aplicativos abertos, lixeira e botão do Launchpad.

**Entregáveis (eonlux-shell, parte 2)**
- Dockbar flutuante centralizada na base, com transparência fosca (alpha) sem blur, borda e acabamento no estilo das imagens de referência.
- Estrutura: logo no canto esquerdo · área de aplicativos/janelas · lixeira · botão estilizado do Launchpad (que abre o overlay da Fase 7).
- Integração com `libwnck`: cada janela/aplicativo aberto aparece na dockbar e sai ao fechar; agrupamento por aplicativo, indicador de ativo/focado, clique para focar/restaurar, clique no ícone focado para minimizar, menu de contexto (fechar, minimizar, etc.).
- Comportamento expansível: a largura cresce/reduz conforme o número de itens; ao atingir o limite da tela, reduz ícones e depois usa rolagem/overflow, sem nunca cortar a dockbar.
- Lixeira: ícone fixo, estado vazio/cheio (consulta ao `gio`), abrir lixeira no Thunar; menu para esvaziar com confirmação.
- Reserva da base via `_NET_WM_STRUT_PARTIAL`; recolhimento em tela cheia legítima.
- Perfil Leve sem animações contínuas; fallback opaco sem compositor.

**Testes (T1)**
- Abrir e fechar aplicativos adiciona/remove ícones corretamente, inclusive múltiplas janelas do mesmo app e diálogos.
- Foco, minimizar, restaurar e fechar funcionam; nenhuma janela "fantasma" permanece depois de fechada.
- Teste de estresse: abrir 15+ janelas em 1024×600 sem cortar a dockbar.
- Lixeira reflete o estado real; abrir/esvaziar funciona.
- Janelas maximizadas ocupam a área útil acima da dockbar; em tela cheia a dockbar se recolhe.
- CPU ociosa e durante hover; RAM do shell dentro da meta.

**Portão de aprovação**
- [ ] Dockbar fiel às imagens e funcional em 1024×600 e 1920×1080, com fallback sem compositor.
- [ ] Comportamento de abrir/fechar/agrupar validado; sem regressão nas fases anteriores.

---

## Fase 7 — Launchpad

**Objetivo:** overlay translúcido com todos os aplicativos instalados em ordem alfabética e abas de categorias no topo.

**Entregáveis (eonlux-shell, parte 3)**
- Painel/overlay translúcido (alpha, sem blur), de cantos arredondados, com o wallpaper visível ao redor, aberto pelo botão da dockbar; layout conforme `assets/incoming/aparência_desktop.jpg` (cabeçalho "Aplicativos", abas em pílulas, grade de ícones + nomes).
- Aba **Todos**: todos os aplicativos gráficos instalados, em ordem alfabética pt-BR, sem classificações, seções ou agrupamentos.
- Abas específicas: Escritório (Produtividade), Internet (Social), Mídia (Multimídia), Gráficos, Jogos, Utilidades, Educação, Sistema, Desenvolvimento e Outros (apps sem categoria), conforme D-23; abas vazias ocultas; "Outros" só aparece quando necessário.
- Grade responsiva com ícone + nome; número de colunas e tamanho dos ícones por classe de tela; rolagem/paginação quando necessário.
- Abertura de aplicativos via `Gio.AppInfo`; se já estiver aberto, foca a janela via `libwnck`.
- Navegação por teclado (setas, Enter, Esc) e fechamento ao clicar fora.
- Estado "sem aplicativos nesta categoria" e fallback de ícone ausente.
- Overlay destruído/oculto sem consumo de CPU quando fechado.

**Testes (T1)**
- Contagem e lista de apps conferem com os `.desktop` instalados (`NoDisplay=true` ocultos; entradas quebradas ignoradas ou registradas).
- Ordem alfabética correta com acentos e maiúsculas (ex.: "Áudio" junto de "A", não depois de "Z").
- Categorização correta; um app pode aparecer em mais de uma aba específica, mas só uma vez em Todos.
- Abrir cada app de teste pela Launchpad; comportamento com app já aberto.
- 1024×600: grade utilizável, sem cortes, com rolagem; 1920×1080: aproveitamento adequado do espaço.
- Tempo de abertura e CPU com o overlay fechado (deve ser ~0%).

**Portão de aprovação**
- [ ] Launchpad fiel às imagens, ordenação/categorias corretas e navegação fluida nas resoluções da matriz.
- [ ] Sem regressão nas fases anteriores.

---

## Fase 8 — Tema visual e janelas do sistema

**Objetivo:** aplicar a identidade visual do Eonlux a todas as janelas do sistema, com tema claro/escuro, transparência fosca leve e os botões de janela na ordem e formas pedidas.

**Entregáveis**
- Tema GTK 3 Eonlux (variantes Claro e Escuro) baseado nas imagens: cores, superfícies translúcidas/foscas, cantos, tipografia, campos, botões, listas, abas e diálogos.
- Tema `xfwm4` (Claro e Escuro): moldura, barra de título, bordas e botões de janela.
- **Botões de janela** exatamente nesta ordem, à esquerda, em janelas normais e maximizadas (D-22 confirmada; os botões à direita dos mockups não serão usados):
  1. **Fechar** — quadrado de bordas arredondadas;
  2. **Maximizar** — triângulo apontando para cima;
  3. **Minimizar** — triângulo apontando para baixo.
- Layout configurado no `xfwm4` (`CMH|`, a confirmar na implementação) e no XSettings/GTK (`close,maximize,minimize:`), com ícones simbólicos próprios para janelas com decoração do cliente (CSD).
- Tema de ícones do Eonlux (ícones de sistema, lixeira, Launchpad, categorias) e fallback para ícones ausentes.
- Tema do `xfce4-notifyd`, fonte de interface e ajustes de DPI para 1024×600.
- Regras de adaptação para que janelas do XFCE (Thunar, Mousepad, Terminal, Configurações, diálogos) caibam em 1024×600.

**Amostra de aplicativos a validar:** Thunar, Mousepad, Terminal XFCE, Gerenciador de Configurações, Editores de Aparência/Janelas, diálogos de confirmação, um app GTK com CSD e o navegador padrão, além do Eonlux Shell.

**Testes (T1)**
- Em todos os apps de amostra: botões à esquerda, na ordem Fechar → Maximizar → Minimizar, com as formas corretas, nos estados ativo, inativo, hover e pressionado.
- Funcionamento dos três botões em janela normal, maximizada e restaurada.
- Alternância Claro/Escuro atualiza janelas abertas do XFCE, shell e notificações.
- Transparência fosca visível sem perda de legibilidade; comportamento com compositor desligado (fallback opaco).
- Diálogos e janelas de configurações cabem em 1024×600 e 1920×1080.
- Contraste e legibilidade mínimos; nenhuma animação cara no perfil Leve.

**Portão de aprovação**
- [ ] Identidade visual aplicada e fiel às referências.
- [ ] Botões de janela validados em todos os aplicativos da amostra, incluindo CSD e maximizados.
- [ ] Sem regressão nas fases anteriores.

---

## Fase 9 — Eonlux Desktop

**Objetivo:** central de configurações do sistema com papel de parede, estilo claro/escuro, sons, zoom da tela, bloqueio da área de trabalho e informações do sistema.

**Entregáveis**
- Aplicativo GTK 3 `eonlux-desktop` com janela adaptativa e seções:
  - **Aparência:** papéis de parede oficiais e importados, tema Claro/Escuro, perfil de desempenho (Leve/Equilibrado/Completo).
  - **Som:** ativar/desativar sons do sistema, volume e teste de som.
  - **Tela:** zoom/escala da interface em presets (ex.: 100%, 110%, 125% — definição final em [07](07-decisoes-e-pendencias.md)).
  - **Sistema:** bloquear/desbloquear a área de trabalho (com autenticação administrativa), informações da versão e atalhos para Care Center/Safe Guardian.
- Backend de configuração com aplicação imediata e persistente (xfconf + arquivos próprios + Polkit para operações privilegiadas).
- Serviço/helper de bloqueio da área de trabalho (modo quiosque leve via `kioskrc`/xfconf + política própria), com desbloqueio autenticado.
- Ícone e entrada `.desktop` (visível no Launchpad em Configurações/Sistema).

**Testes (T1)**
- Cada opção aplica imediatamente e persiste após reboot/logout.
- Papel de parede aplicado em todos os workspaces/monitores suportados; importação de imagem do usuário.
- Claro/Escuro muda tema GTK, xfwm4, shell, notificações e ícones de forma coerente.
- Sons ligam/desligam de fato e tocam no teste.
- Zoom aplicado em presets, sem quebrar o encaixe das janelas nas resoluções suportadas (com aviso quando o preset reduzir espaço útil).
- Bloqueio impede alterações de aparência/layout por usuário comum; desbloqueio exige autenticação e funciona; estado persiste após reboot.
- Janela do Eonlux Desktop cabe inteira em 1024×600 e 1920×1080.

**Portão de aprovação**
- [ ] Todas as funções aplicam, persistem e reversem corretamente.
- [ ] Bloqueio/desbloqueio seguro e testado; sem regressão nas fases anteriores.

---

## Fase 10 — Eonlux Care (serviço)

**Objetivo:** construir o centro de dados dos sensores do computador: coleta na inicialização, armazenamento e atualização sob demanda.

**Entregáveis**
- Pacote Python `eonlux-care` com biblioteca de coleta, daemon e CLI de diagnóstico.
- Unidade `eonlux-care.service` (systemd, system bus) com política D-Bus.
- Coletadores: identificação/DMI, CPU, memória/swap (RAM, swap em disco e **zram**: tamanho, algoritmo, dados comprimidos, memória usada e prioridade), armazenamento (SMART e uso), GPU, temperaturas, ventoinhas, bateria do notebook, bateria CMOS (quando detectável), rede, unidades systemd com falha, erros do kernel, eventos de OOM e atualizações pendentes.
- Armazenamento SQLite com snapshot atual + histórico e retenção configurável.
- API D-Bus `org.eonlux.Care`: `GetSnapshot`, `RefreshAll`, `GetLastUpdate`, sinais.
- Coleta inicial no boot; nenhuma coleta periódica em segundo plano; `RefreshAll` sob demanda (abertura do Care Center, verificação do Safe Guardian ou comando manual).
- Documentação do esquema de dados e de cada fonte de sensor.

**Testes (T1)**
- Testes unitários dos coletores com fixtures (arquivos de `/sys` e `/proc` simulados), incluindo sensores ausentes e leituras inválidas.
- Chamadas D-Bus com `busctl`/`gdbus`: leitura, atualização, erros e tempos.
- Coleta inicial concluída no boot dentro do tempo previsto; daemon em repouso com 0% de CPU e RAM dentro da meta.
- Valores conferidos contra `sensors`, `smartctl`, `/sys/class/power_supply`, `free`, `swapon --show` e `zramctl` na VM.
- Falha de um coletor não derruba os demais nem o serviço; timeout por coletor respeitado.
- Retenção do banco funciona; banco não cresce sem limite.
- Segurança: serviço mínimo, API somente leitura para usuários locais; `RefreshAll` permitido a sessões locais ativas.

**Portão de aprovação**
- [ ] Snapshot completo e confiável na VM; sensores ausentes tratados como "não disponível".
- [ ] D-Bus, boot, repouso e testes unitários aprovados; sem regressão nas fases anteriores.

---

## Fase 11 — Eonlux Care Center

**Objetivo:** aplicativo que reúne todas as informações do computador em um só lugar e atualiza os dados ao ser aberto.

**Entregáveis**
- Aplicativo GTK 3 `eonlux-care-center` com seções:
  - **Resumo:** estado geral, identificação da máquina, hora da última atualização.
  - **Processador e memória:** modelo, núcleos, frequência, carga, uso de RAM, swap em disco e **zram** (tamanho lógico, memória comprimida usada, algoritmo e prioridade), temperatura.
  - **Armazenamento:** discos/partições, uso, saúde SMART, temperatura, horas de uso.
  - **Energia e baterias:** bateria do notebook (carga, estado, saúde, ciclos, tensão) e bateria CMOS (quando disponível).
  - **Temperatura e ventoinhas:** todos os sensores térmicos e rotações disponíveis.
  - **Rede e sistema:** interfaces, sistema operacional, kernel, tempo ligado, unidades com falha, atualizações pendentes.
- Ao abrir, chama `RefreshAll` e atualiza a interface; botão "Atualizar agora"; opção de atualização automática enquanto aberto (a confirmar em [07](07-decisoes-e-pendencias.md)).
- Indicador claro de "Atualizado às HH:MM" e de coleta em andamento.
- Layout adaptativo para 1024×600 (trilha de navegação/abas compactas, cartões roláveis) até 1920×1080; botões de janela do tema Eonlux.
- Estados vazios/erro: "Não disponível neste equipamento", "Serviço indisponível", "Falha ao coletar".
- Ícone e entrada `.desktop`.

**Testes (T1)**
- Abrir o Care Center dispara coleta e os valores mudam quando aplicável (ex.: uso de CPU/RAM, abrir arquivo para variar disco).
- Valores exibidos conferem com o snapshot do Care e com as ferramentas do sistema (`free`, `swapon --show`, `zramctl`).
- Interface não congela durante a coleta; erro de coletor aparece de forma amigável.
- Hardware sem ventoinha/CMOS mostra "Não disponível neste equipamento" sem campos vazios estranhos.
- Janela e todas as seções cabem em 1024×600 e 1920×1080; navegação por teclado.
- RAM/CPU dentro do esperado com a janela aberta e fechada.

**Portão de aprovação**
- [ ] Todas as seções fiéis aos dados reais e adaptadas às resoluções.
- [ ] Atualização ao abrir validada; sem regressão nas fases anteriores.

---

## Fase 12 — Safe Guardian

**Objetivo:** verificação preventiva de hardware e software, avisando o usuário sobre riscos antes que virem problemas.

**Entregáveis**
- Motor de verificações (`eonlux-guardian`) com regras e limites configuráveis:
  - **Armazenamento:** saúde SMART, setores realocados/pendentes, temperatura, pouco espaço livre, erros de I/O no journal.
  - **Térmico e energia:** CPU/GPU acima do limite de atenção/crítico, ventoinha parada quando deveria girar, bateria com saúde baixa ou superaquecendo.
  - **Bateria CMOS:** quando o hardware expõe tensão, alerta de tensão baixa; caso contrário, registra "não monitorável neste equipamento".
  - **Memória e sistema:** pouca memória disponível, zram cheia, uso crescente de swap em disco, eventos de OOM no journal, erros de hardware (MCE) no kernel, unidades systemd falhando.
  - **Software:** atualizações de segurança pendentes, pacotes quebrados (`dpkg --audit`), inicialização com erros recorrentes, disco cheio.
- Verificação na inicialização (com atraso e baixa prioridade) + timer diário (`eonlux-guardian.timer`) + verificação manual.
- Interface: painel "Tudo certo" ou lista de problemas por severidade (atenção/crítico), com explicação em linguagem simples e ação recomendada; botão "Verificar agora"; última verificação.
- Notificação desktop para achados críticos via `xfce4-notifyd`.
- API D-Bus `org.eonlux.Guardian` e CLI (`--json` para testes).
- Documento com todas as regras, limites e limitações (o Safe Guardian identifica sinais e tendências, não prevê falhas com certeza).

**Testes (T1)**
- Simular cada falha (SMART reprovado, pouco espaço, temperatura alta, zram cheia/swap em disco crescendo, OOM no journal, unidade falhando, atualização de segurança pendente, bateria degradada) e conferir severidade, texto e recomendação.
- Sistema saudável resulta em "Tudo certo", sem falsos positivos.
- Verificação agendada roda com `nice`/`ionice` e não pesa no uso do micro.
- Notificação crítica disparada uma única vez por incidente (sem spam).
- Interface cabe em 1024×600 e 1920×1080; textos revisados em pt-BR.
- Integração com Care funcionando mesmo se o Care estiver reiniciando (erro amigável).

**Portão de aprovação**
- [ ] Regras testadas com cenários simulados e sistema saudável.
- [ ] Interface, notificações e agendamento funcionando; sem regressão nas fases anteriores.

---

## Fase 13 — Empacotamento, ISO, regressão final e alpha

**Objetivo:** transformar tudo em uma distribuição instalável, reproduzível e testada de ponta a ponta.

**Entregáveis**
- Pacotes `.deb` de todos os componentes Eonlux (incluindo temas, boot, sessão, shell, apps e assets).
- Configuração `live-build` completa: listas de pacotes, `non-free-firmware`, repositório local, hooks, Calamares com marca Eonlux, GRUB/Plymouth, autologin e sessão.
- Memória na ISO e no sistema instalado: zram (75% da RAM, prioridade 100) ativa também na sessão live; Calamares configurado para criar **partição swap de 4 GB** (prioridade 10) no disco instalado, com aviso se o disco não comportar; `zswap.enabled=0` e `sysctl` de memória incluídos nos pacotes de boot/configuração.
- ISO híbrida `eonlux-0.1.0-alpha1-amd64.iso` (BIOS legado + UEFI sem Secure Boot), com checksums e notas de versão.
- **Modo live ativado para testes** (D-25): a ISO inicia a sessão Eonlux completa sem instalar, com zram/swap, rede, áudio e aplicativos disponíveis para validação; o instalador é uma opção separada.
- Documentação de instalação, limitações conhecidas e matriz de testes final.
- Relatório de testes no hardware real (D260) com métricas e problemas encontrados.
- CI atualizado: lint, testes unitários, build de pacotes e geração da ISO; tag `v0.1.0-alpha1`.

**Testes (T1)**
- Build da ISO a partir de ambiente limpo, sem passos manuais não documentados.
- Boot da ISO nas VMs Legado, Médio e Full HD; sequência completa GRUB → Loading 1 → Loading 2 → desktop.
- **Modo live (D-25):** boot sem instalar, sessão Eonlux funcional, apps abrindo e memória (zram + swap) ativa na live.
- Instalação no disco virtual via Calamares + primeiro boot do sistema instalado (BIOS e, se possível, UEFI).
- Memória no sistema instalado e na live: `zramctl` + `swapon --show` confirmando zram (75% da RAM, prioridade 100) e partição swap de 4 GB (prioridade 10); teste de pressão de memória no sistema instalado.
- Regressão completa de todas as fases: barra, dock, Launchpad, tema, janelas, Eonlux Desktop, Care, Care Center e Safe Guardian.
- Funcionamento offline (exceto recursos que dependem de rede), áudio, rede, teclado ABNT2, fuso/hora e pt-BR.
- Teste no D260 real: boot, Wi-Fi, áudio, tela 1024×600, desempenho (RAM/CPU/boot), sensores disponíveis e limitações.
- Orçamento de ISO e de RAM dentro das metas definidas; `lintian` nos pacotes (sem erros graves).

**Portão de aprovação final**
- [ ] ISO instalável e funcional nas três VMs.
- [ ] Critérios de aceite de todas as fases revalidados.
- [ ] Relatório no D260 real anexado, com limitações conhecidas documentadas.
- [ ] Aprovação do responsável para lançar o alpha.

---

## Depois do alpha (backlog inicial, fora do escopo das fases 0–13)

- Repositório APT próprio e atualizações automáticas do Eonlux.
- Tela de login (greeter) totalmente tematizada e tela de bloqueio.
- Efeitos extras no perfil Completo (não obrigatórios para o perfil Leve).
- Suporte a múltiplos monitores com comportamentos avançados.
- Assistente de boas-vindas e backup/restauração de configurações.
- Canal beta e feedback integrado (coleta opcional e consentida de diagnóstico).
