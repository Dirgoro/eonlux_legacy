# 04 — Aplicativos Eonlux

Especificação funcional dos quatro aplicativos exclusivos. A ordem de construção (Care → Care Center → Safe Guardian; Eonlux Desktop antes deles) está em [02 — Roadmap e fases](02-roadmap-fases.md).

---

## 1. Fundamentos comuns

- **Tecnologia:** Python 3 + GTK 3 (PyGObject), com biblioteca compartilhada `eonlux_common` (tema, widgets responsivos, formatação pt-BR, cliente D-Bus, detecção de perfil).
- **Janelas:** os aplicativos Eonlux usam a decoração do `xfwm4` (lado do servidor) para herdarem exatamente os botões de janela do tema (Fechar, Maximizar, Minimizar à esquerda). Layout responsivo pelas classes Compacto/Médio/Amplo.
- **Execução:** aplicativos gráficos rodam como usuário comum; apenas serviços que precisam de privilégio rodam como sistema (com superfície mínima e política D-Bus/Polkit).
- **Sem internet obrigatória:** todos os aplicativos funcionam offline, exceto recursos que dependem de rede (ex.: contagem de atualizações usa apenas o cache local do APT; nunca baixa nada sozinho).
- **Privacidade:** dados ficam na máquina; nada é enviado para servidores.
- **Acessibilidade:** navegação completa por teclado, foco visível, textos com contraste adequado e estados nunca comunicados só por cor.
- **Instalação:** `/usr/bin/eonlux-*`, dados em `/usr/share/eonlux/`, configurações em `/etc/eonlux/` e `~/.config/eonlux/`.
- **Referências visuais:** as imagens recebidas estão catalogadas em [05 — Identidade visual e assets](05-identidade-visual-e-assets.md). Vários mockups ainda exibem a marca provisória "LegacyOS"; os textos finais usam o nome oficial do produto (D-04) e os ícones recebidos em `assets/incoming/Ícones/`.

Fluxo de dados entre os aplicativos:

```text
                       ┌──────────────────────────────┐
                       │        eonlux-care           │
                       │  coleta sob demanda → SQLite │
                       └──────────┬───────────────────┘
             D-Bus org.eonlux.Care│
              ┌───────────────────┴───────────────────┐
              ▼                                       ▼
   ┌──────────────────────┐               ┌────────────────────────┐
   │ Eonlux Care Center   │               │     Safe Guardian      │
   │ abre → RefreshAll()  │               │ timer/manual → checa   │
   │ mostra snapshot      │               │ hardware + software    │
   └──────────────────────┘               └────────────────────────┘

   ┌──────────────────────┐
   │   Eonlux Desktop     │──► xfconf / tema / shell / helper Polkit (bloqueio)
   └──────────────────────┘
```

---

## 2. Eonlux Care

**Papel:** centro de dados dos sensores e informações do computador. Roda como serviço em segundo plano, coleta tudo na inicialização, armazena e atualiza os dados quando solicitado.

### 2.1 Ciclo de vida e política de atualização

1. **No boot:** `eonlux-care.service` inicia junto com o sistema e faz uma **coleta inicial completa** em segundo plano (não atrasa o carregamento da área de trabalho). O resultado vira o snapshot atual e é gravado no histórico.
2. **Em repouso:** nenhuma coleta periódica e nenhum timer de sensores. CPU ~0%, sem desgaste desnecessário de disco ou bateria.
3. **Sob demanda (`RefreshAll`):** disparado quando o Care Center é aberto, quando o Safe Guardian executa uma verificação ou por comando manual. Faz uma coleta completa nova, atualiza o snapshot e grava no histórico.
4. **Leitura (`GetSnapshot`):** devolve sempre o último snapshot coletado, com data/hora e origem da coleta. Não dispara coleta.

> **Interpretação registrada:** "os valores são atualizados somente quando o Care Center é aberto" significa que não há atualização contínua em segundo plano; ao abrir o Care Center, ele pede ao Care uma atualização completa. Atualização automática enquanto a janela estiver aberta é opcional e será confirmada em [07 — Decisões e pendências](07-decisoes-e-pendencias.md).

### 2.2 Coleta: fontes e disponibilidade

| Dado | Fonte principal | Disponibilidade |
|---|---|---|
| Identificação da máquina | `/sys/class/dmi/id/*`, `/etc/os-release`, `uname` | Quase sempre; o daemon lê campos que exigem root |
| CPU (modelo, núcleos, frequência, carga) | `/proc/cpuinfo`, `/sys/devices/system/cpu/cpu*/cpufreq/*`, `/proc/loadavg`, `/proc/stat` | Sempre |
| Memória, swap em disco e zram | `/proc/meminfo`, `/proc/swaps`, `/proc/vmstat`, `/sys/block/zram0/*` (tamanho, algoritmo, dados, memória comprimida usada) e `zramctl`/`swapon --show` | Sempre para RAM e swap em disco; zram quando ativa (padrão do Eonlux: 75% da RAM, prioridade 100) |
| Temperaturas (CPU, placa, GPU, disco) | `/sys/class/hwmon/hwmon*` (coretemp, k10temp, acpitz, NVMe etc.); `sensors -j` como complemento | Quando o hardware/driver expõe o sensor |
| Armazenamento (discos, partições, uso) | `lsblk -J`, `/sys/block`, `df` | Sempre |
| Saúde do disco (SMART) | `smartctl -j -a` (atributos, saúde geral, temperatura, horas de uso, setores realocados/pendentes) | Depende do disco/controlador; bridges USB podem não repassar SMART |
| GPU e driver | `lspci -nnk`, `/sys/class/drm`, hwmon da GPU | GPU e driver básicos sempre; temperatura quando exposta |
| Ventoinhas (RPM) | `/sys/class/hwmon/hwmon*/fan*_input` | Depende do EC/driver; muitos notebooks não expõem |
| Bateria do notebook | `/sys/class/power_supply/BAT*` (capacidade, status, tensão, `energy_full`/`energy_design`, ciclos quando disponíveis) | Notebooks com bateria reconhecida |
| Bateria CMOS | `hwmon` com rótulo `VBAT`/`CMOS`/`RTC`, quando a placa expõe tensão | **Geralmente indisponível** (ver 2.3) |
| Rede | `/sys/class/net`, `ip -j addr`; detalhes de Wi-Fi quando acessíveis | Interfaces sempre; detalhes variam |
| Tempo ligado e inicialização | `/proc/uptime`, `systemd-analyze` (opcional) | Sempre |
| Software e saúde do sistema | `systemctl --failed`, `journalctl -p 3 -b`, `dpkg --audit`, cache local do APT | Sempre (algumas consultas podem exigir root) |

Cada coletor tem **timeout curto** (2–5 s; global suave de ~12 s) e roda isolado: se um coletor falhar ou expirar, os demais continuam e o campo problemático aparece como "não disponível" com o motivo, nunca com valor inventado.

### 2.3 Sobre a bateria CMOS

A bateria CMOS (moeda CR2032) **não é uma bateria gerenciada** como a do notebook: o Linux não recebe dela carga percentual, ciclos ou "nível". Algumas placas-mãe expõem a tensão dessa bateria por sensores `hwmon` (por exemplo, leitura `VBAT`); a maioria dos notebooks, incluindo os de linha netbook, não expõe nada.

Comportamento do Eonlux Care:

- Se existir um sensor de tensão identificável como CMOS/RTC/VBAT, o Care registra a tensão (V) e o Safe Guardian pode alertar quando estiver abaixo do limite configurado.
- Caso contrário, o campo aparece como **"Não disponível neste equipamento"**, com uma explicação curta na interface.
- Não serão usadas leituras improvisadas de EC/SMBus sem documentação do equipamento, pelo risco de instabilidade e leituras falsas.

### 2.4 Armazenamento

- Banco **SQLite** em `/var/lib/eonlux-care/care.db` (permissões restritas).
- Estrutura inicial: tabela `snapshots` com `id`, `collected_at`, `trigger` (`boot`, `care-center`, `guardian`, `manual`), `schema_version` e `payload_json`; índice por data.
- Snapshot atual mantido em memória e no banco; histórico com retenção padrão de **30 dias** (configurável em `/etc/eonlux/care.conf`), com limpeza automática para não encher discos antigos.
- Esquema versionado (`schema_version`); mudanças incompatíveis exigem migração simples e documentada.

### 2.5 API D-Bus (system bus)

| Item | Valor |
|---|---|
| Nome | `org.eonlux.Care` |
| Objeto | `/org/eonlux/Care` |
| Serviço | `eonlux-care.service` (systemd, system bus, como root) |

| Método / Sinal | Assinatura (proposta) | Descrição |
|---|---|---|
| `GetSnapshot()` | `() → (s json)` | Retorna o último snapshot em JSON (schema versionado), sem coletar |
| `RefreshAll(trigger)` | `(s) → (s json)` | Executa coleta completa e retorna o novo snapshot; chamadas concorrentes são agrupadas/recusadas com erro claro |
| `GetLastUpdate()` | `() → (t)` | Timestamp Unix da última coleta bem-sucedida |
| `SnapshotUpdated` (sinal) | `(t timestamp, s trigger)` | Emitido ao final de cada coleta |
| `CollectionError` (sinal) | `(s collector, s message)` | Emitido quando um coletor individual falha |

- Política D-Bus: serviço registrado como root; usuários locais podem chamar leitura, atualização e ouvir sinais. Nenhum método altera o sistema.
- CLI de diagnóstico: `eonlux-care --print` (imprime snapshot), `eonlux-care --refresh` (força coleta), útil para testes e suporte.

### 2.6 Requisitos não funcionais

- Serviço em repouso: 0% de CPU e ≤ 25 MB de RAM (meta).
- Coleta inicial no boot não bloqueia `graphical.target`.
- Logs via journald (`journalctl -u eonlux-care`), sem dados sensíveis desnecessários.
- Testes unitários com fixtures de `sysfs`/`proc`/saídas de ferramentas; nenhum teste depende do hardware real da máquina de CI.

---

## 3. Eonlux Care Center

**Papel:** aplicativo que reúne todas as informações do computador em um só lugar e pede ao Care uma atualização completa sempre que é aberto.

### 3.1 Fluxo ao abrir

1. O Care Center abre imediatamente exibindo o último snapshot conhecido (se houver) com o selo **"Atualizando…"**.
2. Chama `RefreshAll("care-center")` no `org.eonlux.Care`.
3. Ao receber o novo snapshot, atualiza todas as seções e mostra **"Atualizado às HH:MM:SS"**.
4. Se o serviço não responder ou a coleta falhar, mantém os últimos dados visíveis com aviso claro ("Não foi possível atualizar agora — mostrando dados de HH:MM") e oferece **"Tentar novamente"**.
5. Botão **"Atualizar agora"** repete a coleta a qualquer momento; fica desabilitado enquanto há coleta em andamento.

### 3.2 Seções

| Seção | O que mostra |
|---|---|
| **Resumo** | Estado geral, nome/modelo da máquina, sistema e versão do Eonlux, última atualização, atalhos para as seções |
| **Processador e memória** | Modelo, núcleos, frequência atual/máxima, carga, uso e disponibilidade de RAM, swap em disco e **zram** (tamanho lógico, dados comprimidos, memória física usada, algoritmo e prioridade), temperatura da CPU |
| **Armazenamento** | Discos e partições, sistema de arquivos, uso, saúde SMART, temperatura, horas ligado, setores realocados/pendentes |
| **Energia e baterias** | Bateria do notebook: carga %, estado (carregando/descarregando/cheia), saúde (full/design), ciclos, tensão, modelo; bateria CMOS: tensão quando disponível ou "não disponível neste equipamento" |
| **Temperatura e ventoinhas** | Lista de todos os sensores térmicos com rótulo e valor; ventoinhas com RPM; mensagem clara quando não há sensores |
| **Rede e sistema** | Interfaces e estado, Wi-Fi quando disponível, endereços IP, versão do kernel e do Eonlux, tempo ligado, unidades systemd com falha, atualizações pendentes |

### 3.3 Layout e comportamento

- Janela única com navegação lateral por seções (no modo compacto vira uma trilha de ícones ou abas superiores) e área de conteúdo rolável.
- Tamanho padrão se adapta à área útil; em 1024×600 a janela cabe inteira com margem de segurança. Em 1920×1080 aproveita o espaço com cartões mais largos.
- Cartões de leitura com rótulo, valor e unidade; barras simples de uso (RAM, disco, bateria) sem gráficos pesados em tempo real.
- Campo ausente nunca fica em branco: mostra "Não disponível neste equipamento" ou "Falha ao coletar" com ícone de informação.
- Valores formatados em pt-BR (ex.: `1,8 GHz`, `42 °C`, `1.250 RPM`, `87%`, `12,3 GB`), preservando a unidade original quando necessário.
- Não congela a interface durante a coleta (chamada D-Bus assíncrona).
- **Referências visuais:** `Eonlux Care Center - Visão Resumida.png` orienta a estrutura (barra lateral azul-escura, área de conteúdo clara, cartões de resumo com indicadores em anel); `Designer (1).png` e `Eonlux Care Centrer.jpg` mostram a versão densa com cartões de processador, memória (RAM, zRAM e swap), armazenamento, bateria, temperaturas e saúde do sistema. Elementos desses mockups fora do escopo desta especificação — "Limpeza e Otimização", "Drivers" e "Data e Hora" — não serão implementados no alpha. Textos "LegacyOS" das imagens serão substituídos pelo nome oficial.

### 3.4 Requisitos não funcionais

- Janela fechada: nenhum processo próprio rodando (o Care continua em repouso).
- Janela aberta: RAM e CPU moderadas; nenhuma coleta contínua além da solicitada.
- Funciona com teclado (Tab/Setas/Enter) e exibe atalho para atualizar (`F5` ou `Ctrl+R`, a definir).

---

## 4. Safe Guardian

**Papel:** verificar hardware e software e avisar o usuário sobre problemas **antes** que se tornem graves. É um sistema de indicadores e alertas preventivos — não um oráculo: identifica sinais, tendências e falhas conhecidas, sem prometer prever toda falha futura.

### 4.1 Quando roda

| Gatilho | Descrição |
|---|---|
| **Boot** | Verificação em segundo plano ~2 minutos após a inicialização, com baixa prioridade (`nice`/`ionice`) |
| **Diário** | `eonlux-guardian.timer` diário com atraso aleatório e execução persistente se a máquina estava desligada |
| **Manual** | Botão "Verificar agora" na interface ou CLI `eonlux-guardian check` |

O motor obtém dados de hardware pelo snapshot do Care (`RefreshAll("guardian")` quando necessário) e executa as checagens de software localmente. O relatório é guardado em `/var/lib/eonlux-guardian/` e servido à interface via D-Bus `org.eonlux.Guardian` (`GetReport()`, `RunChecks()`, sinal `ReportUpdated`).

### 4.2 Verificações e severidades (proposta inicial)

Severidades: **OK** (informativo), **ATENÇÃO** (requer acompanhamento), **CRÍTICO** (ação recomendada logo). Limites ficam em `/etc/eonlux/guardian.conf` e serão calibrados com o D260 real.

| Verificação | Fonte | ATENÇÃO | CRÍTICO |
|---|---|---|---|
| Saúde SMART do disco | Care / `smartctl` | Atributo `Reallocated_Sector_Ct > 0`, `Percentage_Used ≥ 80%` (NVMe), temperatura do disco alta | SMART reprovado (`FAILED`), `Current_Pending_Sector > 0`, `Offline_Uncorrectable > 0`, `Media and Data Integrity Errors > 0` |
| Espaço em disco | `df` | Menos de 10% livre em `/` ou `/home` | Menos de 5% livre ou menos de 1 GiB |
| Temperatura de CPU/GPU | hwmon | ≥ 80 °C (limite configurável; alguns chips exigem limite menor) | ≥ 90 °C ou acima do limite crítico do sensor |
| Temperatura da bateria do notebook | `power_supply` | ≥ 45 °C | ≥ 55 °C |
| Ventoinha | hwmon | Sem rotação com temperatura em atenção | Sem rotação com temperatura crítica |
| Bateria do notebook | `power_supply` | Saúde (full/design) < 70% | Saúde < 50% ou estado de substituição reportado pelo firmware |
| Bateria CMOS | hwmon (se exposta) | Tensão abaixo do limite configurado (ex.: < 2,5 V) | Tensão muito baixa (ex.: < 2,2 V) — calibrar |
| Memória RAM | `/proc/meminfo` | Memória disponível < 10% | Memória disponível < 5% |
| Swap e zram | Care (`zramctl`, `/proc/swaps`, `/proc/vmstat`) + journal | zram com uso lógico acima de ~80–85% ou swap em disco crescendo sob pressão | Evento de OOM killer no boot atual, swap em disco quase cheio ou uso contínuo de swap em disco com travamentos |
| Erros de hardware | `journalctl -k` (MCE, EDAC, erros de I/O, ATA/NVMe) | Erro de I/O ou ATA/NVMe recente | MCE/EDAC ou erros recorrentes de leitura no disco do sistema |
| Unidades systemd | `systemctl --failed` | Qualquer unidade falhando | — (avaliar por serviço essencial em revisão futura) |
| Integridade de pacotes | `dpkg --audit` | Pacotes parcialmente configurados | Dependências quebradas que impedem atualizações |
| Atualizações de segurança | cache local do APT | ≥ 1 atualização de segurança pendente | — (informativo; não baixar nada automaticamente) |
| Inicialização | `journalctl -b -p 3` | Erros recorrentes de inicialização | Falha que impeça serviços essenciais |

> **Limitações explícitas:** ventoinha, temperatura e CMOS só podem ser monitorados quando o hardware expõe sensores. Em máquinas sem esses sensores, o item correspondente não gera alerta falso; a interface informa "não monitorável neste equipamento". Testes destrutivos (memtest, `badblocks`, `fsck` de escrita) não são executados automaticamente.

### 4.3 Interface

- **Cabeçalho de estado:** "Tudo certo" (verde) ou "N problemas encontrados" com contagem por severidade e "Última verificação: HH:MM de DD/MM/AAAA".
- **Lista de achados:** agrupada por severidade; cada cartão mostra título, explicação em linguagem simples, recomendação prática e origem do dado.
- **Botão "Verificar agora":** dispara `RunChecks()` com indicador de progresso; ao terminar atualiza a lista.
- **Seção "Não monitorável":** lista sensores ausentes sem alarmar (ex.: bateria CMOS não exposta).
- **Histórico simples:** últimas verificações e se os problemas foram resolvidos ou permanecem.
- Janela única que cabe em 1024×600 (lista rolável) e se adapta a 1920×1080.
- **Referências visuais:** `Safe Guardian.png` orienta a janela completa ("Central de segurança" com indicador de proteção, pontuação, alertas e botão "Nova varredura"); `Eonlux Safe Guardian_notificações.jpg` e `Designer (2).png` orientam o painel suspenso com abas **Notificações / Saúde Rápida / Ações**, os cartões de alerta com "Ver detalhes"/"Ignorar" e as notificações no desktop. Exemplos ilustrativos dos mockups como "Firewall bloqueou uma conexão" e contagem de "128.402 itens" não fazem parte do escopo (o Safe Guardian não é antivírus nem firewall). A marca "LegacyOS"/"Legacy Guardian" das imagens será substituída pela marca oficial.

### 4.4 Notificações e baixo consumo

- Achados **CRÍTICOS** geram notificação desktop única via `xfce4-notifyd` (`notify-send`/GNotification), com ícone do Safe Guardian.
- Antispam: cada problema tem uma "impressão digital" (tipo + identificador + severidade); notifica uma vez por incidente e só repete após cooldown configurável (padrão 24 h) ou se a severidade piorar.
- Sem sessão gráfica ativa, a notificação é apenas registrada; a interface mostra o achado depois.
- Execução agendada com `nice -n 19` e `ionice -c 3`; duração típica de poucos segundos; não varre arquivos grandes nem a rede.

### 4.5 CLI e D-Bus

- CLI: `eonlux-guardian check [--json]`, `eonlux-guardian report`.
- D-Bus (system bus): `org.eonlux.Guardian`, objeto `/org/eonlux/Guardian`:
  - `GetReport() → (s json)`
  - `RunChecks() → (s json)` (requer sessão local ativa; autenticação via Polkit se necessário)
  - sinal `ReportUpdated(t timestamp)`.

---

## 5. Eonlux Desktop

**Papel:** central de configurações do Eonlux. Aplica e persiste aparência, sons, zoom da tela e bloqueio da área de trabalho.

### 5.1 Estrutura da janela

- Janela única com navegação lateral (Aparência, Som, Tela, Sistema, Sobre) que vira abas/trilha compacta em 1024×600.
- Cada seção usa cartões com controle à direita ou abaixo; alterações aplicam na hora, sem botão "Aplicar" global.
- Indicador de bloqueio ativo no topo quando a área de trabalho está bloqueada (com botão "Desbloquear").
- **Referência visual (`Eonlux Desktop.png`):** janela escura com barra lateral de navegação, título da seção e cartões; a seção "Aparência" mostra seletor de tema com miniaturas (Claro/Escuro/Automático), interruptores e um controle deslizante de "Intensidade do vidro". O mockup também lista Rede e internet, Notificações, Contas e Privacidade na barra lateral — itens fora do escopo inicial do alpha, salvo decisão contrária em D-24 (podem virar atalhos para os painéis do XFCE em versão futura).

### 5.2 Aparência

| Função | Comportamento | Implementação proposta |
|---|---|---|
| **Papel de parede** | Grade de miniaturas dos wallpapers oficiais + botão "Escolher imagem…" (PNG/JPG/WebP do usuário) + pré-visualização; aplica em todos os workspaces/monitores | Detectar propriedades `last-image` no canal xfconf `xfce4-desktop` e atualizar cada uma; estilo de imagem "zoom" (preencher sem distorcer) |
| **Estilo claro/escuro** | Três cartões com miniatura (Claro / Escuro / Automático) e troca imediata de tema GTK, `xfwm4`, ícones, notificações, shell e apps Eonlux | Atualizar `Net/ThemeName`, `Net/IconThemeName` no xsettings e `/general/theme` no xfwm4; avisar o shell via D-Bus/arquivo de tema; "Automático" segue o horário/local (modo noturno) |
| **Modo noturno automático** | Interruptor (referência: "ativar o tema escuro após o pôr do sol"); quando ligado, o tema Escuro entra no período noturno e o Claro de dia | Calculado localmente por horário de nascer/pôr do sol ou faixa configurada; sem dependência de internet; funciona junto com "Automático" |
| **Efeitos de transparência** | Interruptor que liga/desliga o alpha das superfícies (menus, dock, janelas); desligado força superfícies opacas | Controla o token de opacidade do tema/shell; no perfil Leve fica desligado ou com alpha reduzido |
| **Animações da interface** | Interruptor para transições suaves ao alternar apps, abrir o Launchpad etc.; desligado usa trocas instantâneas | Respeita o perfil de desempenho; no perfil Leve o padrão é desligado |
| **Intensidade do vidro** | Controle deslizante de "Opaco" a "Transparente" que ajusta a transparência das superfícies translúcidas (barra, dock, Launchpad, janelas Eonlux) | Ajusta o alpha dos tokens do shell/tema dentro de uma faixa legível; nunca ativa blur em tempo real; desabilitado quando efeitos de transparência estão desligados |
| **Perfil de desempenho** | Automático (detectado), Leve, Equilibrado ou Completo; mostra o perfil detectado e o motivo | Gravar preferência e sinalizar o shell; o perfil Leve é o padrão em máquinas legadas e limita transparência/animações |

### 5.3 Som

- Interruptor "Sons do sistema" (liga/desliga sons de eventos), controle de volume do dispositivo de saída padrão com botão de teste ("Tocar som de teste").
- Implementação: propriedades de sons do xsettings + comando do servidor de áudio disponível (PipeWire/PulseAudio) para volume; o teste usa o tema de sons do Eonlux.
- Se não houver dispositivo de áudio, os controles ficam desabilitados com explicação.

### 5.4 Tela (zoom da escala da interface)

- Presets propostos: **100% (padrão), 110% e 125%**; em telas grandes, 150% se a área útil comportar.
- Aplicação via DPI do XSettings (`Xft/DPI`), escala dos tokens do Eonlux Shell e variáveis de ambiente para aplicativos (GTK/Qt) quando necessário; alguns aplicativos de terceiros podem precisar ser reabertos.
- Ao aumentar a escala em tela compacta, o Eonlux Desktop mostra um aviso se a área útil ficar menor que o mínimo confortável e permite reverter facilmente.
- **Não é uma lupa de acessibilidade** (ampliação de região da tela). Se esse for o significado desejado, será outro recurso — ver [07 — Decisões e pendências](07-decisoes-e-pendencias.md).

### 5.5 Sistema: bloquear a área de trabalho

**Objetivo:** impedir alterações não autorizadas de aparência e layout (papel de parede, tema, posição/comportamento do shell, configurações visuais) enquanto o bloqueio estiver ativo.

- Ativar/desativar exige autenticação administrativa via **Polkit** (`org.eonlux.Desktop.SetDesktopLocked`), pois a política precisa valer para todos os usuários.
- Mecanismo combinado:
  1. **Modo quiosque do XFCE** (`/etc/xdg/xfce4/kiosk/kioskrc`): bloqueia alterações em painéis, área de trabalho, aparência e configurações conforme a política.
  2. **Sinalização para o Eonlux Shell e apps Eonlux:** leem o estado bloqueado e desabilitam edição de layout, troca de wallpaper, tema, perfil etc.
- Com o bloqueio ativo, o Eonlux Desktop mostra os controles desabilitados com cadeado e explica como desbloquear.
- Algumas restrições do XFCE só passam a valer plenamente após reiniciar componentes ou encerrar a sessão; o helper reinicia o shell e sinaliza o necessário, e a interface informa quando for preciso sair e entrar novamente.
- Desbloquear solicita a senha de administrador e reverte a política.

### 5.6 Sobre

- Versão do Eonlux, base Debian 13, versão do XFCE/kernel, links para Care Center e Safe Guardian, créditos e licenças.

### 5.7 Requisitos não funcionais

- Nenhuma operação pode deixar o sistema em estado inconsistente: se aplicar um tema falhar, mantém o anterior e informa o erro.
- Persistência garantida após reboot/logout.
- Operações privilegiadas restritas ao helper Polkit, com validação de entradas e sem execução de comandos arbitrários.
- Janela e diálogos cabem em 1024×600.

---

## 6. Integração e textos

- **Nomes de exibição nos menus/Launchpad:** "Eonlux Care Center", "Safe Guardian", "Eonlux Desktop"; o Eonlux Care é serviço (sem ícone no Launchpad; aparece em "Sobre" e no Care Center).
- **Categorias `.desktop` propostas:**
  - Eonlux Desktop: `Settings;System;`
  - Eonlux Care Center: `System;Monitor;`
  - Safe Guardian: `System;Monitor;Security;`
- **Ícones:** recebidos em `assets/incoming/Ícones/` — `eonlux-care-center.svg`, `eonlux-guardian.svg`, `eonlux-launchpad.svg`, `eonlux-avatar.svg` e `eonlux-settings.svg` (usado provisoriamente pelo Eonlux Desktop); fallback genérico até a Fase 8/9.
- **Textos:** todos revisados em pt-BR; mensagens de erro indicam causa e próximo passo.
- **Testes:** cada app terá testes unitários de lógica/backend e checklist manual de interface em 1024×600 e 1920×1080 (ver [06 — Testes e qualidade](06-testes-e-qualidade.md)).
