# 03 — Experiência e interface

Este documento descreve o comportamento visual e funcional do Eonlux, da tela de boot ao desktop. As imagens de referência foram recebidas e catalogadas em [05 — Identidade visual e assets](05-identidade-visual-e-assets.md); medidas em pixels continuam sendo **propostas iniciais**, calibradas com essas imagens e com os testes nas resoluções-alvo. Quando um mockup diverge do briefing, prevalece o briefing até decisão registrada em [07 — Decisões e pendências](07-decisoes-e-pendencias.md).

---

## 1. Adaptação a telas

### Classes de tela

| Classe | Faixa de referência | Barra superior (altura) | Ícones da dockbar | Colunas do Launchpad (mín.–máx.) | Uso típico |
|---|---|---|---|---|---|
| **Compacto** | até 1024×600 (base) e 1280×720 | 30 px | 38 px | 5 | D260, netbooks, telas pequenas |
| **Médio** | 1366×768 a 1600×900 | 34 px | 46 px | 6–7 | Notebooks e monitores comuns |
| **Amplo** | 1920×1080 e maiores | 38 px | 54 px | 8–9 | Full HD e telas maiores |

Regras:

- A classe é escolhida pela **área útil** (largura × altura disponíveis), não pelo nome do monitor.
- Os valores de altura, ícones e colunas podem variar algumas unidades conforme a altura útil; o layout nunca depende de medidas fixas de uma resolução específica.
- Quando a escala de interface do Eonlux Desktop é aumentada, as classes são recalculadas com a área útil resultante.
- A matriz obrigatória de teste está em [06 — Testes e qualidade](06-testes-e-qualidade.md): 1024×600, 1280×720, 1366×768, 1600×900 e 1920×1080.

### Regras de janelas (todas as resoluções)

1. **Área útil = tela − barra superior − dockbar.** A barra reserva o topo e a dockbar reserva a base com `_NET_WM_STRUT_PARTIAL`; janelas maximizadas ocupam exatamente a área útil.
2. **Toda janela do Eonlux e do sistema deve caber inteira na área útil**, com margem de segurança de 8 px em telas compactas.
3. **Tamanhos mínimos:** janelas Eonlux devem funcionar com no mínimo 720×420 px; a janela padrão no modo compacto nunca ultrapassa a área útil e abre maximizada se o tamanho natural não couber.
4. **Conteúdo alto demais** (listas, configurações, gráficos) rola dentro da própria janela; nunca empurra a janela para fora da tela.
5. **Diálogos** abrem centralizados sobre a janela-mãe, com largura máxima limitada à área útil e conteúdo rolável quando necessário.
6. **Tela cheia legítima** (vídeo, jogo, apresentação) cobre a tela inteira; a barra e a dockbar se recolhem enquanto ela estiver ativa e voltam ao sair. Fora desse caso, o shell nunca cobre janelas.
7. **Aplicativos de terceiros** com tamanho mínimo maior que a área útil (raro) são limitação conhecida do app; o gerenciador de janelas não os redimensiona abaixo do mínimo pedido pelo próprio app. Esses casos serão listados na documentação de limitações.

---

## 2. Sequência visual de inicialização

### 2.1 Bootloader

- Imagem de fundo oficial do Eonlux: `background_bootloader.png` (azul-marinho com curvas de luz ciano), conforme o mockup `Bootloader.jpg`.
- **Logo do sistema centralizado horizontalmente, acima da caixa de seleção** (`eonlux-logo.svg` / `logo.png`).
- Caixa de menu com a moldura translúcida `menu_frame_bootloader.png` (interior azul-marinho, borda ciano, linha divisória no topo), entradas legíveis, item selecionado destacado, indicador de tempo e texto de ajuda em português.
- No mockup, o cabeçalho mostra "EonluxOS 1.0 Core" e os itens aparecem em inglês ("Boot EonluxOS (Default)", "Advanced Options", "Utilities"); os textos finais serão localizados para pt-BR e alinhados com o nome/versão oficial (D-04).
- Há uma variante clara de fundo (`bootloader_final_Claro.jpeg`) que pode virar tema alternativo; a decisão fica para a Fase 2.
- Composição com margens de segurança: em 1024×600 e em 1920×1080 o logo e o menu ficam inteiros, sem cortes (o fundo 4:3 será adaptado por resolução).
- Navegação por teclado (setas, Enter, Esc para edição avançada quando habilitada).

### 2.2 Loading 1 (Plymouth)

- **Logo centralizado no terço superior da tela.**
- **Barra de carregamento** abaixo do logo.
- **Linha de status humanizada**, centralizada sob a barra, descrevendo o que está sendo carregado.
- Arte de fundo `loading_1.png`: fundo claro em tons de branco e azul, com circuito nas laterais e área central limpa. Como o fundo é claro, logo, barra e texto usam azul-marinho e azul Eonlux para contraste.
- Sem texto de console do kernel aparecendo por cima ou por baixo.

As mensagens não são decorativas: cada uma corresponde a um evento real. Proposta inicial de etapas e gatilhos:

| Ordem | Mensagem exibida | Gatilho real | Progresso acumulado |
|---|---|---|---|
| 1 | "Iniciando o Eonlux…" | Serviços básicos do sistema (local-fs, udev) | 5% |
| 2 | "Preparando memória e swap…" | zram (75% da RAM) ativada e swap em disco de 4 GB disponível | 20% |
| 3 | "Carregando configurações de som…" | Serviço de áudio pronto | 35% |
| 4 | "Verificando bateria e energia…" | Serviços de energia/UPower prontos | 50% |
| 5 | "Preparando a rede…" | NetworkManager pronto | 62% |
| 6 | "Carregando armazenamento e periféricos…" | Discos e dispositivos essenciais montados/estáveis | 75% |
| 7 | "Preparando a área de trabalho…" | Serviços gráficos e sessão prestes a iniciar | 90% |
| 8 | "Abrindo a área de trabalho…" | Imediatamente antes de o servidor gráfico iniciar | 100% (barra completa; transição para o Loading 2) |

Os pesos serão calibrados para que a barra avance de forma perceptível e verdadeira, sem saltos falsos. Se um serviço não existir na máquina (ex.: Bluetooth), a etapa correspondente simplesmente não é exibida ou é concluída rapidamente.

### 2.3 Loading 2 (frases de incentivo)

- Tela cheia, sem bordas, sobre a arte `loading_2.jpeg` (azul-marinho profundo com órbitas, estrela de quatro pontas e ondas de luz), com o logo e uma frase de incentivo à reutilização de hardware legado em branco/azul-claro.
- Frases curtas, trocadas a cada ~3 segundos, com transição suave (sem transição no perfil Leve).
- Fica visível por no mínimo ~2,5 s e fecha assim que o desktop estiver realmente pronto (barra, dockbar, wallpaper, `xfwm4`, `xfconf`, notificações e serviços essenciais).
- Tempo máximo de segurança (ex.: 15 s) para nunca deixar o usuário preso.
- Sem texto pequeno demais: em 1024×600 a frase usa pelo menos 16 px.

Exemplos de frases (lista inicial, revisável):

1. "Seu hardware ainda tem muito a oferecer."
2. "Reutilizar é dar continuidade ao que funciona."
3. "Tecnologia consciente começa em aproveitar o que já existe."
4. "Menos desperdício, mais possibilidades."
5. "Cada máquina merece uma segunda chance."
6. "Eficiência também é respeito ao planeta."
7. "O futuro do software também é feito de cuidado com o passado."
8. "Leve por fora, forte por dentro."

---

## 3. Desktop

- Papel de parede exclusivo do Eonlux, aplicado pelo `xfdesktop` em todos os workspaces/monitores.
- Desktop limpo por padrão (sem ícones de arquivos), com a barra superior no topo e a dockbar na base. Ícones no desktop e menu de contexto padrão do `xfdesktop` ficam como opção a confirmar em [07](07-decisoes-e-pendencias.md).
- Sem painéis padrão do XFCE visíveis em nenhum momento.
- Atalhos propostos: `Super` abre a busca do sistema; `Esc` fecha overlays (busca, calendário, Launchpad).

---

## 4. Barra superior

```text
┌──────────────────────────────────────────────────────────────────────────────────────┐
│ [Logo]      quinta-feira, 17 de dezembro de 2026      [Volume] [Wi-Fi] [Bateria] [Calendário] 14:35 │
└──────────────────────────────────────────────────────────────────────────────────────┘
```

| Região | Conteúdo | Comportamento |
|---|---|---|
| **Esquerda** | Logo do sistema (botão) | Clique abre a **busca do sistema** (popover ancorado logo abaixo do logo). Tooltip "Buscar no sistema". |
| **Centro** | Data com dia da semana, dia do mês e ano | pt-BR, por extenso: "quinta-feira, 17 de dezembro de 2026". Centralizada em relação à tela; atualiza na virada do dia. |
| **Direita** | Indicadores de volume, Wi-Fi e bateria + botão de calendário + relógio 24h | Volume abre controle de volume/mudo; Wi-Fi abre o menu de redes do NetworkManager; bateria mostra estado/energia via UPower; calendário abre popup mensal; relógio fixo em 24h (`HH:MM`). Atualizam com dados reais e sem polling pesado. |

Detalhes:

- A barra é uma superfície translúcida fosca com acabamento definido pelas imagens; no perfil Leve e sem compositor, usa fundo opaco equivalente.
- **Indicadores confirmados (D-09):** volume, Wi-Fi e bateria aparecem à direita, antes do calendário e do relógio, como nos mockups. Se um hardware não tiver o sensor/interface (ex.: desktop sem bateria), o indicador correspondente é ocultado em vez de mostrar valor falso.
- A data completa deve caber em 1024 px sem colidir com o logo nem com a área direita; se necessário, o espaço central usa tipografia compacta (nunca corta o ano nem o dia da semana).
- O popup do calendário cabe inteira na tela em 1024×600, com cabeçalho de mês/ano, setas de navegação, dias da semana e dia atual destacado. Fecha com `Esc` ou clique fora.
- A barra é sempre visível, exceto em tela cheia legítima.

### Busca do sistema (aberta pelo logo)

- Abre como um painel flutuante abaixo do logo, com largura máxima de 520 px (respeitando a margem da tela) e altura máxima limitada pela área útil.
- Campo "Buscar no sistema…" com foco automático; resultados filtrados em tempo real (com pequeno atraso de digitação para não pesar).
- Categorias de resultado, nesta ordem: **Aplicativos**, **Configurações** (painéis do XFCE e do Eonlux Desktop), **Ações do sistema** (Desligar, Reiniciar, Suspender, Bloquear a tela, Encerrar sessão).
- Ações do sistema pedem confirmação quando aplicável (desligar, reiniciar, encerrar sessão).
- Navegação por teclado: setas para escolher, Enter para abrir, Esc para fechar; clique fora fecha.
- Sem indexação pesada de arquivos nesta primeira versão: busca em aplicativos `.desktop`, painéis de configuração e ações. Busca de arquivos por nome (limitada à pasta do usuário) pode ser adicionada depois, desde que não adicione daemons pesados.

---

## 5. Dockbar

```text
        ┌──────────────────────────────────────────────────────────────┐
        │ [Logo] │  [app] [app] [app]  …                    │ [Launchpad] │   [Lixeira]
        └──────────────────────────────────────────────────────────────┘
                         pílula flutuante, centralizada, acima da borda inferior
```

### Estrutura

1. **Logo do sistema** no canto esquerdo da pílula (botão; ação a confirmar — proposta padrão: menu rápido com Sobre, Configurações, Bloquear, Suspender, Reiniciar, Desligar).
2. **Área de aplicativos/janelas** — somente aplicativos com janela aberta.
3. **Botão do Launchpad** — ícone estilizado 3×3 (`eonlux-launchpad.svg`), dentro da pílula, no extremo direito; abre o Launchpad.
4. **Lixeira** — ícone fixo à direita, imediatamente após a pílula (fora dela, conforme mockups); abre a lixeira no Thunar e oferece "Esvaziar lixeira" com confirmação no menu de contexto. Reflete visualmente o estado vazia/cheia.

> A ordem visual segue as imagens: a pílula contém logo, aplicativos e Launchpad; a Lixeira fica ao lado direito da pílula. Os dois itens fixos (Launchpad e Lixeira) permanecem sempre acessíveis, mesmo com muitos apps abertos.

### Comportamento

- **Abrir aplicativo → entra na dockbar. Fechar a última janela do aplicativo → sai da dockbar.** Janelas auxiliares marcadas para não aparecer na barra de tarefas (diálogos transientes, popups) não criam ícones próprios; ficam associadas ao aplicativo.
- **Agrupamento por aplicativo:** um ícone por aplicativo; várias janelas são indicadas por pontos/contador. Clique foca a janela mais recente ou restaura a minimizada; cliques sucessivos alternam entre as janelas do grupo; clique no ícone já focado minimiza. Menu de contexto lista janelas e oferece Fechar/Minimizar.
- **Indicadores:** ponto abaixo do ícone para apps abertos; destaque sutil para o app focado; tooltip com o título da janela/app.
- **Expansão:** a dockbar cresce horizontalmente conforme entram aplicativos e encolhe quando saem. Ao atingir a largura máxima (tela − 2 × margem), reduz os ícones um degrau; se ainda faltar espaço, ativa rolagem horizontal/overflow com indicador visual. A dockbar nunca é cortada nem empurra os ícones fixos para fora.
- **Sempre visível**, exceto em tela cheia legítima. Auto-ocultar não faz parte da proposta inicial.
- **Sem saltos:** posição vertical e altura ficam estáveis; só a largura varia, centralizada na tela.
- **Lixeira e Launchpad** continuam acessíveis mesmo com muitos apps abertos (área fixa à direita não entra no overflow).

### Aparência

- Pílula flutuante com cantos muito arredondados, margem inferior visível, preenchimento azul translúcido (alpha), borda ciano luminosa e brilho discreto, conforme `aparência_desktop.jpg` e `Eonlux Safe Guardian_notificações.jpg` (referência citada: dock flutuante do macOS 27).
- Apps abertos exibem ponto indicador abaixo do ícone; o app focado recebe destaque sutil (realce ou indicador mais forte).
- Sem desfoque em tempo real e sem lupa de ampliação por padrão (ampliação por hover pode ser habilitada apenas no perfil Completo se não comprometer a fluidez; no perfil Leve, destaque discreto).
- Estado pressionado, focado e hover definidos no tema; tooltips claros acima da dockbar. No perfil Leve ou sem compositor, a pílula usa cor opaca equivalente.

---

## 6. Launchpad

- Overlay/painel translúcido aberto pelo botão do Launchpad: superfície azul translúcida de cantos bem arredondados, com o wallpaper visível ao redor e através dela (alpha, sem blur caro). Segue `aparência_desktop.jpg`: cabeçalho "Aplicativos" com o ícone 3×3, abas em pílulas no topo e grade de aplicativos abaixo; em telas compactas o painel ocupa quase toda a área útil.
- **Abas no topo:** Todos + categorias específicas. A aba ativa é destacada em azul; em 1024×600 as abas podem rolar horizontalmente sem quebrar o layout.
- **Aba Todos:** todos os aplicativos gráficos instalados, em ordem alfabética pt-BR, **sem classificações, seções ou agrupamentos** — inclusive sem os títulos de seção ("Social", "Produtividade", "Multimídia") que aparecem no mockup.
- **Abas específicas:** filtram os aplicativos pela categoria correspondente. **Decisão D-23 (mista):** os rótulos principais seguem o briefing/projeto, absorvendo os nomes do mockup — **Escritório** (Produtividade), **Internet** (Social), **Mídia** (Multimídia), **Gráficos**, **Jogos**, **Utilidades**, **Educação**, **Sistema**, **Desenvolvimento** e **Outros** (apps sem categoria). Abas vazias ficam ocultas; "Outros" só aparece se houver apps sem categoria. Tabela de categorias freedesktop:

| Aba | Categorias freedesktop consideradas |
|---|---|
| Todos | Todos os aplicativos gráficos instalados |
| Escritório | `Office` (inclui o conceito de "Produtividade" do mockup) |
| Internet | `Network` (inclui o conceito de "Social" do mockup) |
| Mídia | `AudioVideo`, `Audio`, `Video` (inclui "Multimídia") |
| Gráficos | `Graphics` |
| Jogos | `Game` |
| Utilidades | `Utility`, `Accessories` |
| Educação | `Education` |
| Sistema | `System`, `Settings` |
| Desenvolvimento | `Development` |
| Outros | Apps gráficos sem categoria reconhecida (só aparece se houver) |

- Um aplicativo pode aparecer em mais de uma aba específica (se tiver mais de uma categoria), mas nunca duplicado dentro da mesma aba. Aplicativos sem categoria reconhecida aparecem em **Todos** e em **Outros**.
- Abas sem nenhum aplicativo são ocultadas para manter o topo limpo.
- **Grade:** ícone + nome (até duas linhas, com reticências), colunas conforme a classe de tela, linhas suficientes para a altura; rolagem vertical suave ou paginação quando houver mais apps do que espaço. Em 1024×600, a grade é utilizável e nada fica cortado.
- **Interação:** clique abre o aplicativo (se já estiver aberto, foca a janela); Enter abre o item selecionado; setas navegam; `Esc` ou clique fora fecha; ao abrir um app, o overlay fecha.
- Sem campo de busca próprio na proposta inicial (a busca do sistema fica na barra superior); pode ser incluído se as imagens pedirem.
- O overlay é criado sob demanda e destruído/oculto ao fechar, com ~0% de CPU em repouso.

---

## 7. Janelas e tema do sistema

### 7.1 Botões de janela

Ordem obrigatória, **no lado esquerdo** de todas as janelas (normais e maximizadas):

```text
┌───────────────────────────────────────────────────────────────┐
│ [■] [▲] [▼]  Título da janela                                 │
└───────────────────────────────────────────────────────────────┘
   │    │    └── Minimizar — triângulo apontando para baixo
   │    └─────── Maximizar — triângulo apontando para cima
   └──────────── Fechar — quadrado de bordas arredondadas
```

- As formas são ícones próprios do tema Eonlux (não os ícones padrão do XFCE/Adwaita).
- Em janela maximizada, a ordem e as posições não mudam; o botão de maximizar passa a indicar "restaurar" com uma variação visual do ícone (detalhe final definido com as imagens).
- Cores e estados (normal, hover, pressionado, ativo, inativo) seguem o esquema claro/escuro.
- **Conflito com as imagens (D-22, confirmada):** os mockups recebidos mostram os controles no canto superior **direito** com símbolos tradicionais (—, □, ×). A decisão confirmada mantém o briefing: botões **à esquerda** e formas próprias. As artes dos três botões serão criadas em SVG na Fase 8, pois não foram enviadas.
- Cobertura técnica:
  - janelas com decoração do gerenciador (`xfwm4`): tema `xfwm4` + layout de botões configurado;
  - janelas GTK com decoração do cliente (CSD): `Gtk/DecorationLayout = close,maximize,minimize:` e ícones simbólicos próprios no tema de ícones do Eonlux;
  - aplicativos Qt e outros: tema do `xfwm4` e integração de plataforma quando disponível.
- A amostra mínima de validação inclui Thunar, Mousepad, Terminal XFCE, Configurações, diálogos do sistema, navegador e um app GTK com CSD.

### 7.2 Superfícies e transparência

- Todas as janelas do sistema e dos aplicativos Eonlux seguem o esquema de cores do Eonlux, com **leve transparência fosca** (alpha, sem blur).
- A opacidade das superfícies é suficiente para manter leitura confortável sobre qualquer papel de parede; texto e controles têm contraste adequado (WCAG AA como referência: 4,5:1 para texto normal).
- Modo **Claro** e modo **Escuro** compartilham a mesma estrutura e tokens semânticos (fundo, superfície, superfície elevada, borda, texto, texto secundário, destaque, atenção, crítico, sucesso).
- Sem compositor ou no perfil Leve, as superfícies translúcidas viram cores opacas equivalentes — o layout não muda.
- Cantos arredondados, sombras (somente perfis que suportam) e espaçamentos seguem as imagens de referência (`Eonlux Desktop.png`, `Safe Guardian.png`, `Eonlux Care Center - Visão Resumida.png`, Arquivos e Terminal).
- Paleta inicial extraída dos SVGs e dos mockups (azul-marinho `#0B1120`–`#1E293B`, acentos `#137FEC`/`#38BDF8`, superfícies claras) está em [05 — Identidade visual e assets](05-identidade-visual-e-assets.md#paleta-extraída-dos-arquivos-recebidos); os tokens finais (opacidade, raios, tipografia) são fechados na Fase 8.

---

## 8. Eonlux Desktop: efeitos das configurações na interface

| Configuração | Efeito visível |
|---|---|
| Papel de parede | Aplicado pelo `xfdesktop` em todos os workspaces/monitores; escolha entre oficiais e imagem importada pelo usuário |
| Estilo claro/escuro | Troca tema GTK, tema `xfwm4`, ícones, shell, notificações e apps Eonlux de forma imediata e persistente |
| Sons | Liga/desliga sons de eventos do sistema, ajusta volume e reproduz som de teste |
| Zoom da tela | Escala da interface por presets (proposta: 100%, 110%, 125%); o layout recalcula os breakpoints e avisa se o espaço útil ficar pequeno demais |
| Bloquear área de trabalho | Impede alterações de aparência/layout (wallpaper, tema, posição da dockbar, configurações visuais) até desbloquear com autenticação administrativa |

Detalhes funcionais e técnicos em [04 — Aplicativos Eonlux](04-aplicativos-eonlux.md) e [07 — Decisões e pendências](07-decisoes-e-pendencias.md).

---

## 9. Microcopy e acessibilidade

- Todo texto de interface em **português do Brasil**, com tom direto e acolhedor; mensagens de erro explicam o que aconteceu e o que fazer.
- Foco de teclado sempre visível; alvos de clique confortáveis (mínimo ~32 px no modo compacto para ícones da dockbar e botões de janela).
- Nenhuma informação transmitida apenas por cor (usar ícone/texto junto).
- Animações respeitam o perfil de desempenho; no perfil Leve, transições são reduzidas ou removidas.
- Datas, números e unidades seguem o padrão pt-BR (`°C`, `MHz`, `GB`, `GiB` conforme a fonte; horário 24h).

---

## 10. Pendências visuais após as imagens recebidas

As imagens foram recebidas e catalogadas em [05 — Identidade visual e assets](05-identidade-visual-e-assets.md). Continuam em aberto:

**Decisões ainda em aberto**
- **D-06:** ação do logo na dockbar (proposta: menu rápido do sistema).
- **D-08:** desktop limpo, sem ícones de arquivos.
- **D-10:** campo de busca dentro do Launchpad (proposta: não; a busca fica na barra).
- **D-24:** escopo do Eonlux Desktop (proposta: Aparência, Som, Tela, Sistema e Sobre no alpha).

**Arte ou definição técnica ainda ausente**
- Ícones próprios de Lixeira vazia/cheia; SVGs dos botões de janela (serão criados na Fase 8).
- Versões monocromáticas do logo; confirmação do ícone do Eonlux Desktop (engrenagem existente).
- Tipografia oficial, raios, opacidade e tokens exatos de cor (fechados na Fase 8; paleta inicial já extraída dos SVGs).
- Mockup do Loading 2 com a frase montada (a composição segue este documento).
- Visual do greeter de logout e da tela de bloqueio (sem referência recebida; propor na Fase 4/9).
