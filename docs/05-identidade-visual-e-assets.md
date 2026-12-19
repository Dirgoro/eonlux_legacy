# 05 — Identidade visual e assets

Este documento organiza as imagens e os arquivos visuais do Eonlux. As imagens de referência foram recebidas em **17/12/2026** e estão preservadas em [`assets/incoming/`](../assets/incoming/), com os nomes e as pastas originais: **31 arquivos, ~40,5 MB** (`Designer Visual/`, `Wallpaper/`, `Ícones/` e arquivos na raiz).

> **Marca:** as imagens mais recentes usam o símbolo orbital azul do **Eonlux** (`eonlux-logo.svg` / `logo.png`). Vários mockups de interface ainda exibem o nome provisório **LegacyOS** e o antigo ícone em "L"; eles são referência de layout e funcionalidade, **não** da marca. O nome oficial é **Eonlux OS 0.1.0-alpha1** (D-04).
>
> **Licença das imagens:** todos os direitos reservados (D-05, confirmada em 18/12/2026). Os arquivos podem permanecer no repositório público como material do projeto, mas não podem ser reutilizados por terceiros sem autorização.

---

## 1. Como as imagens são tratadas

1. **Originais preservados:** nada em `assets/incoming/` é editado, renomeado ou sobrescrito.
2. **Catalogação:** cada arquivo recebido está associado a um dos "slots" do manifesto (seção 4) e listado no inventário completo (seção 4.7).
3. **Derivados:** tamanhos, recortes e formatos específicos (GRUB, Plymouth, wallpapers por resolução, ícones do tema, PNGs @1x/@2x) são gerados por script em pastas próprias (`assets/derived/` ou subpastas de `assets/`), nunca a partir de edições manuais soltas.
4. **Sem redesenho silencioso:** se uma imagem não servir tecnicamente (resolução, texto embutido, fundo opaco onde precisa ser transparente), o problema é apontado e a solução é combinada antes de alterar a arte.
5. **Fidelidade:** durante as fases visuais, cada tela é comparada com a imagem de referência correspondente antes da aprovação.
6. **Conflitos com o briefing:** quando uma imagem diverge de um requisito explícito (ex.: posição dos botões de janela), prevalece o requisito até que o responsável decida de outra forma em [07 — Decisões e pendências](07-decisoes-e-pendencias.md).

### Formatos e qualidades ideais

| Tipo de imagem | Formato preferido | Observações |
|---|---|---|
| Logos e ícones | **SVG** (vetor) ou PNG com fundo transparente em alta resolução (ex.: 1024 px no maior lado) | Evita perda de nitidez em 1024×600 e 1920×1080 |
| Papéis de parede e fundos | PNG ou JPG de alta qualidade, idealmente **1920×1080 ou maior** (ex.: 2560×1440) | Serão geradas versões para 1024×600 e outras resoluções |
| Telas de carregamento | PNG/JPG em alta resolução + logo separado, se possível | Se o logo já estiver embutido na arte, avisar para evitar duplicação |
| Mockups e referências de interface | PNG/JPG na maior resolução disponível | Servem de guia para temas, barra, dock, Launchpad, janelas e apps |
| Botões de janela | SVG/PNG transparente ou descrição visual clara | Fechar (quadrado arredondado), maximizar (triângulo para cima), minimizar (triângulo para baixo); estados normal, hover, pressionado e inativo são bem-vindos |

---

## 2. Organização das pastas

```text
assets/
├─ incoming/              # arquivos originais recebidos (nomes e pastas preservados)
│  ├─ Designer Visual/    # logo, fundos e moldura do bootloader, artes de loading
│  ├─ Wallpaper/          # wallpapers 1–6
│  ├─ Ícones/             # SVGs de ícones (avatar, Care Center, Guardian, Launchpad, Ajustes)
│  └─ *.jpg / *.png       # mockups de desktop, shell, tema e aplicativos
├─ brand/                 # logo principal, símbolo, versões claro/escuro (derivados)
├─ bootloader/            # fundo, moldura e logo do GRUB
├─ loading/
│  ├─ loading-1/          # arte do Plymouth + overlays
│  └─ loading-2/          # arte da segunda tela de carregamento + overlays
├─ wallpaper/             # papéis de parede oficiais (mestres + derivados)
├─ icons/
│  ├─ system/             # logo, calendário, lixeira, Launchpad etc.
│  ├─ apps/               # ícones dos aplicativos Eonlux
│  └─ categories/         # ícones das abas do Launchpad, se houver
├─ reference/             # mockups e referências de interface (barra, dock, janelas, apps)
└─ derived/               # arquivos gerados por script a partir dos originais
```

---

## 3. Regras de adaptação das imagens

- **Papéis de parede:** os originais têm ~3:2 (2528×1686/1696) e serão adaptados para 16:10 e 16:9 (1024×600, 1366×768, 1600×900, 1920×1080 etc.). Em `eonlux-wallpaper-1.jpg`, os textos ficam nos cantos (topo direito, base esquerda e base direita): o recorte para 1024×600 remove ~6% em cima e ~6% embaixo, então os textos continuam visíveis, mas serão conferidos contra a barra superior e a dockbar antes de aprovar. Nenhum texto será cortado ou redesenhado sem aviso.
- **Wallpapers 2–6:** não têm texto; adaptação por recorte centralizado ou redimensionamento, preservando o ponto de foco (lago, esfera, silhueta, montanhas, lago orbital).
- **Bootloader (tema escuro principal):** a composição de referência (`Bootloader.jpg`) usa `background_bootloader.png` (2304×1728, 4:3) + `menu_frame_bootloader.png` (2556×1536, RGBA: exterior transparente, interior azul-marinho translúcido com A≈223 e borda ciano) + logo. Como 4:3 não é 16:9/16:10, o fundo será recortado/estendido por resolução (ou gerado derivado) e a moldura será fatiada em 9 partes (nine-patch) para esticar sem distorcer bordas e cantos. O logo fica sempre separado e centralizado acima da caixa.
- **Bootloader (alternativa clara):** `bootloader_final_Claro.jpeg` (2688×1512, 16:9) é candidata a tema claro ou fundo alternativo; decisão na Fase 2.
- **Loading 1:** `loading_1.png` (2688×1512, 16:9) é **somente arte de fundo** — fundo claro em tons de branco/azul com circuito nas laterais e área central vazia; o logo, a barra de progresso e a linha de status são desenhados por cima pelo Plymouth. Por ser fundo claro, logo/barra/texto usam azul-marinho e azul Eonlux para contraste (não branco).
- **Loading 2:** `loading_2.jpeg` (2688×1512, 16:9) é **somente arte de fundo** — azul-marinho profundo com órbitas, estrela de quatro pontas e ondas de luz; logo e frase são desenhados por cima em branco/azul-claro. A frase nunca fica sobre a estrela; posição e contraste serão validados em 1024×600.
- **Logo:** `eonlux-logo.svg` (viewBox 256×256, fundo transparente, logo orbital com estrela de 4 pontas) é o mestre vetorial; `logo.png` (800×800, RGBA) é o raster de apoio. O logo já aparece completo, sem wordmark; o texto "Eonlux" ao lado, quando necessário, usa a tipografia da interface.
- **Ícones:** SVGs com viewBox 128×128 (`avatar`, `care-center`, `guardian`, `settings`) e 30×30 (`launchpad`); serão rasterizados em 1x/2x por classe de tela e otimizados.
- **Botões de janela:** não foram enviados como arte separada; os mockups mostram botões tradicionais no canto direito, que **não** serão copiados (ver D-22). Os SVGs próprios (Fechar = quadrado arredondado, Maximizar = triângulo para cima, Minimizar = triângulo para baixo) serão criados na Fase 8.
- **Wallpaper:** sempre estático (sem vídeo/animação) para poupar GPU/CPU legada.
- **Peso:** nenhum derivado de uso diário (wallpaper, ícones, splash) deve ser pesado; otimização e orçamento de tamanho na Fase 13.

### Paleta extraída dos arquivos recebidos

Cores objetivas dos SVGs (fonte definitiva para tokens iniciais; a paleta de superfícies será fechada na Fase 8):

| Uso | Cores |
|---|---|
| Logo — azuis | `#0A3D91`, `#0D47A1`, `#1565C0`, `#1976D2`, `#1E88E5`, `#42A5F5`, `#4FC3F7`, `#00B0FF`, `#80D8FF` |
| Logo — claros/neutros | `#BBDEFB`, `#E3F2FD`, `#FFFFFF` |
| Superfícies escuras | `#0B0F16`, `#0B1120`, `#0F141C`, `#0F172A`, `#19212D`, `#1E293B` |
| Destaque/acento | `#137FEC`, `#0284C7`, `#0369A1`, `#0B66C3`, `#29C5FF`, `#38BDF8` |
| Sucesso | `#10B981` |
| Texto claro | `#E0F2FE`, `#E6F4FF`, `#F8FAFC`, `#CBD5E1`, `#94A3B8` |

Superfícies claras (fundo `#F4F7FB`–`#F8FAFC`, barra lateral escura) e acentos de atenção/crítico (amarelo/vermelho) aparecem apenas nos mockups rasterizados e serão amostrados e formalizados como tokens na Fase 8.

---

## 4. Manifesto de assets

Status: `mapeado` (recebido e associado ao slot), `parcial` (recebido, mas precisa de confirmação ou derivado), `pendente` (ainda não recebido), `a derivar` (será gerado a partir dos originais).

### 4.1 Marca

| Slot | Arquivo em `assets/incoming/` | Dimensões | Status | Observações |
|---|---|---|---|---|
| `brand.logo.primary` | `Designer Visual/eonlux-logo.svg` | vetor 256×256 | mapeado | Logo orbital azul com estrela de 4 pontas e anel/órbita; fundo transparente |
| `brand.logo.symbol` | `Designer Visual/logo.png` | 800×800 RGBA | mapeado | Raster transparente do mesmo símbolo; usar na barra, dock, loading e ícone do app |
| `brand.logo.monochrome.light` | — | — | pendente | Não enviado; derivar versão de uma cor para fundos claros na Fase 8/13 |
| `brand.logo.monochrome.dark` | — | — | pendente | Não enviado; derivar versão clara/azul-clara para fundos escuros na Fase 8/13 |
| `brand.avatar` | `Ícones/eonlux-avatar.svg` | vetor 128×128 | mapeado | Avatar de usuário (círculo azul-escuro com busto estilizado); não é ícone de app |

### 4.2 Bootloader e telas de carregamento

| Slot | Arquivo em `assets/incoming/` | Dimensões | Status | Observações |
|---|---|---|---|---|
| `bootloader.background` | `Designer Visual/background_bootloader.png` | 2304×1728 (4:3) | mapeado | Fundo escuro azul-marinho com curvas de luz ciano; é o fundo do mockup escuro |
| `bootloader.background.light` | `Designer Visual/bootloader_final_Claro.jpeg` | 2688×1512 (16:9) | mapeado | Fundo claro azul/branco com órbitas e estrela; sem UI; candidato a variante clara (Fase 2) |
| `bootloader.menu_frame` | `Designer Visual/menu_frame_bootloader.png` | 2556×1536 RGBA | mapeado | Moldura da caixa de seleção: exterior transparente; interior azul translúcido (A≈223) com borda ciano e linha divisória no topo |
| `bootloader.reference` | `Designer Visual/Bootloader.jpg` | 2400×1792 | mapeado | Mockup escuro final: logo grande centralizado acima da caixa; itens "Boot EonluxOS (Default)", "Advanced Options", "Utilities" e cabeçalho "EonluxOS 1.0 Core"; textos em inglês e nome/versão a alinhar (D-04) e localizar para pt-BR |
| `bootloader.logo` | `Designer Visual/eonlux-logo.svg` ou `logo.png` | vetor / 800×800 | mapeado | Overlay centralizado acima da caixa de menu |
| `loading1.background` | `Designer Visual/loading_1.png` | 2688×1512 (16:9) | mapeado | Arte clara (branco/azul) com circuito nas laterais; **sem** logo, barra ou texto embutidos |
| `loading1.logo` | `Designer Visual/eonlux-logo.svg` ou `logo.png` | vetor / 800×800 | mapeado | Overlay no terço superior; UI em azul-marinho para contraste no fundo claro |
| `loading2.background` | `Designer Visual/loading_2.jpeg` | 2688×1512 (16:9) | mapeado | Arte escura azul-marinho com órbitas, estrela e ondas de luz; **sem** logo ou frase embutidos |
| `loading2.logo` | `Designer Visual/eonlux-logo.svg` ou `logo.png` | vetor / 800×800 | mapeado | Overlay no topo |
| `loading2.reference` | — | — | pendente | Sem mockup com a frase montada; composição segue [03 — Experiência e interface](03-experiencia-e-interface.md) |

### 4.3 Desktop, barra, dockbar e Launchpad

| Slot | Arquivo em `assets/incoming/` | Dimensões | Status | Observações |
|---|---|---|---|---|
| `wallpaper.desktop` | `Wallpaper/eonlux-wallpaper-1.jpg` | 2528×1686 | mapeado | Papel de parede oficial: lago ao amanhecer com os textos "DESEMPENHO / ESTABILIDADE / LIBERDADE / SEMPRE COM VOCÊ", "COMPUTADORES ANTIGOS / GRANDES POSSIBILIDADES" e "Tecnologia que continua com você" |
| `wallpaper.alternatives` | `Wallpaper/eonlux-wallpaper-2.jpg` a `eonlux-wallpaper-6.jpg` | 2528×1696 cada | mapeado | 2: lago com circuito; 3: esfera tecnológica e lago; 4: silhueta em vale ao anoitecer; 5: montanhas com rede neural e circuito na água; 6: lago orbital à noite |
| `topbar.reference` | `aparência_desktop.jpg`; `Designer Menu iniciar.png` | 2560×1664; 1536×1024 | mapeado | Barra fina azul-marinho translúcida: logo só à esquerda; data centralizada ("Terça-feira, 06 de dezembro"); à direita volume, Wi-Fi, bateria e relógio "13:45". **D-09 confirmada:** os indicadores entram na barra; a data final inclui o ano (o mockup omitia) e o calendário fica junto ao relógio |
| `topbar.calendar.icon` | — | — | a derivar | Sem arte própria; usar ícone simbólico do tema (ou o botão de calendário definido em D-09) |
| `dock.reference` | `aparência_desktop.jpg`; `Designer Menu iniciar.png`; `Eonlux Safe Guardian_notificações.jpg`; `Designer (2).png` | várias | mapeado | Pílula flutuante azul translúcida com borda ciano luminosa e cantos muito arredondados; logo à esquerda; apps abertos com ponto indicador; botão 3×3 do Launchpad dentro da pílula à direita; Lixeira separada à direita, fora da pílula |
| `dock.trash.empty` | — | — | pendente | Sem vetor; existe apenas o ícone de lixeira dentro dos mockups (estilo lata cinza). Criar SVG próprio no tema (ou receber arte) |
| `dock.trash.full` | — | — | pendente | Idem, variante cheia |
| `dock.launchpad.button` | `Ícones/eonlux-launchpad.svg` | vetor 30×30 | mapeado | Orbe azul-escuro com órbita e grade 3×3 de quadradinhos em tons de azul/ciano |
| `launchpad.reference` | `aparência_desktop.jpg` | 2560×1664 | mapeado | Painel azul translúcido grande e centralizado, cantos arredondados, título "Aplicativos" com ícone 3×3, abas em pílulas, grade de 6 colunas com ícone + nome; wallpaper visível ao redor. **D-23 confirmada:** a aba Todos é alfabética e sem seções/agrupamentos; as abas usam os rótulos mistos (Escritório, Internet, Mídia, Gráficos, Jogos, Utilidades, Educação, Sistema, Desenvolvimento e Outros) |
| `launchpad.category.icons` | — | — | não necessário | Abas são somente texto na referência; não há ícones de categoria |

### 4.4 Tema e janelas do sistema

| Slot | Arquivo em `assets/incoming/` | Dimensões | Status | Observações |
|---|---|---|---|---|
| `theme.reference.windows` | `Eonlux Desktop.png`; `Eonlux Care Center - Visão Resumida.png`; `Safe Guardian.png`; `LegacyOS - Explorador de arquivos.png`; `LegacyOS - Terminal com navegador.png`; `Designer (1).png`; `Eonlux Care Centrer.jpg` | várias | mapeado | Referências de janela escura (Ajustes, Safe Guardian, Arquivos, Terminal) e clara com barra lateral escura (Care Center). Todas as janelas dos mockups usam cantos arredondados, cabeçalho escuro e acento azul |
| `theme.window.close` | — | — | a derivar | Botão Fechar (quadrado de bordas arredondadas) em SVG, estados normal/hover/pressionado/inativo; **não** usar os "×" dos mockups (D-22) |
| `theme.window.maximize` | — | — | a derivar | Botão Maximizar (triângulo para cima) em SVG + variação restaurar |
| `theme.window.minimize` | — | — | a derivar | Botão Minimizar (triângulo para baixo) em SVG |
| `theme.palette` | `Designer de cores e estilo do sistema.jpg`; cores dos SVGs | 1264×843 | parcial | A imagem é um estudo inicial ainda com marca LegacyOS; tokens objetivos virão dos SVGs (seção 3) + amostragem dos mockups novos na Fase 8 |
| `theme.light.reference` | `Eonlux Care Center - Visão Resumida.png` | 1272×637 | mapeado | Conteúdo claro sobre fundo quase branco com barra lateral azul-escura; textos ainda dizem "LegacyOS" e serão substituídos |
| `theme.dark.reference` | `Eonlux Desktop.png`; `Safe Guardian.png`; `LegacyOS - Explorador de arquivos.png` | 1270×635; 1281×637; 1265×637 | mapeado | Superfícies azul-marinho/cinza-azuladas, cartões com borda sutil, acento azul elétrico |

**Conflito resolvido (D-22):** todos os mockups de janela mostram os controles no canto **superior direito** com símbolos tradicionais (minimizar "—", maximizar "□", fechar "×"). O briefing do projeto exige os botões no **lado esquerdo**, na ordem **Fechar** (quadrado de bordas arredondadas), **Maximizar** (triângulo para cima) e **Minimizar** (triângulo para baixo). A decisão confirmada em 18/12/2026 mantém o briefing; os mockups estão desatualizados nesse ponto.

### 4.5 Aplicativos Eonlux

| Slot | Arquivo em `assets/incoming/` | Dimensões | Status | Observações |
|---|---|---|---|---|
| `app.care-center.icon` | `Ícones/eonlux-care-center.svg` | vetor 128×128 | mapeado | Squircle azul-escuro com escudo azul, linha de pulso branca e selo verde de verificado |
| `app.care-center.reference` | `Eonlux Care Center - Visão Resumida.png`; `Designer (1).png`; `Eonlux Care Centrer.jpg` | várias | mapeado | Resumo com barra lateral escura, pontuação em anel (92/100), cartões de saúde e diagnóstico rápido; mockups densos trazem cartões de CPU, RAM/zRAM/swap, armazenamento, bateria, temperaturas, drivers, data/hora e limpeza. Itens fora do escopo inicial (limpeza, drivers, data/hora) não serão implementados só por aparecerem na arte |
| `app.safe-guardian.icon` | `Ícones/eonlux-guardian.svg` | vetor 128×128 | mapeado | Squircle escuro com escudo azul e check branco |
| `app.safe-guardian.reference` | `Safe Guardian.png`; `Eonlux Safe Guardian_notificações.jpg`; `Designer (2).png` | 1281×637; 667×1000; 1024×1536 | mapeado | Janela "Central de segurança" (pontuação 91/100, alertas, "Nova varredura") e painel suspenso com abas Notificações / Saúde Rápida / Ações + cartões de notificação no desktop. "Firewall bloqueou conexão" e "128.402 itens" são ilustrativos, fora do escopo do Safe Guardian |
| `app.eonlux-desktop.icon` | `Ícones/eonlux-settings.svg` | vetor 128×128 | parcial | Engrenagem azul em squircle escuro; usar provisoriamente como ícone do Eonlux Desktop até confirmar se haverá ícone próprio |
| `app.eonlux-desktop.reference` | `Eonlux Desktop.png` | 1270×635 | mapeado | Tela "Aparência" (tema Claro/Escuro/Automático, modo noturno automático, efeitos de transparência, animações da interface, intensidade do vidro). Também mostra itens de sidebar Rede e internet, Notificações, Contas e Privacidade (escopo a confirmar, D-24) |
| `app.eonlux-care.reference` | — | — | pendente | Serviço sem interface própria; sem referência visual. O avatar não é ícone do serviço |

### 4.6 Sons

Os sons do sistema (eventos, notificações, teste de som) não são imagens, mas farão parte da identidade. Nenhum arquivo de som foi recebido. Se houver arquivos, serão catalogados em `assets/sounds/` com licença e origem registradas. Caso contrário, será usada uma seleção livre compatível com o tema de sons do freedesktop, documentada na Fase 8/9.

### 4.7 Inventário completo dos arquivos recebidos

| # | Arquivo em `assets/incoming/` | Dimensões | Tamanho | Slot / uso |
|---|---|---|---|---|
| 1 | `aparência_desktop.jpg` | 2560×1664 | 2.274 KB | `launchpad.reference`, `topbar.reference`, `dock.reference` (desktop Eonlux) |
| 2 | `Designer (1).png` | 1536×1024 | 2.193 KB | `app.care-center.reference`, `theme.reference.windows` (Care Center denso, LegacyOS) |
| 3 | `Designer (2).png` | 1024×1536 | 2.460 KB | `app.safe-guardian.reference`, `dock.reference` (retrato, LegacyOS) |
| 4 | `Designer de cores e estilo do sistema.jpg` | 1264×843 | 774 KB | `theme.palette` (estudo inicial LegacyOS) |
| 5 | `Designer Menu iniciar.png` | 1536×1024 | 1.940 KB | `topbar.reference`, `dock.reference` (menu de aplicativos aberto) |
| 6 | `Eonlux Care Center - Visão Resumida.png` | 1272×637 | 126 KB | `app.care-center.reference`, `theme.light.reference` |
| 7 | `Eonlux Care Centrer.jpg` | 1000×667 | 230 KB | `app.care-center.reference` (nome original preservado, com a grafia "Centrer") |
| 8 | `Eonlux Desktop.png` | 1270×635 | 117 KB | `app.eonlux-desktop.reference`, `theme.dark.reference` |
| 9 | `Eonlux Safe Guardian_notificações.jpg` | 667×1000 | 215 KB | `app.safe-guardian.reference`, `dock.reference` |
| 10 | `LegacyOS - Explorador de arquivos.png` | 1265×637 | 83 KB | `theme.dark.reference` (Arquivos) |
| 11 | `LegacyOS - Terminal com navegador.png` | 1280×642 | 141 KB | `theme.dark.reference` (Terminal + navegador) |
| 12 | `Safe Guardian.png` | 1281×637 | 149 KB | `app.safe-guardian.reference` (janela completa) |
| 13 | `Designer Visual/background_bootloader.png` | 2304×1728 | 2.705 KB | `bootloader.background` |
| 14 | `Designer Visual/Bootloader.jpg` | 2400×1792 | 1.623 KB | `bootloader.reference` |
| 15 | `Designer Visual/bootloader_final_Claro.jpeg` | 2688×1512 | 1.422 KB | `bootloader.background.light` |
| 16 | `Designer Visual/eonlux-logo.svg` | vetor 256×256 | 2 KB | `brand.logo.primary`, `brand.logo.symbol`, `bootloader.logo`, `loading*.logo` |
| 17 | `Designer Visual/loading_1.png` | 2688×1512 | 3.517 KB | `loading1.background` |
| 18 | `Designer Visual/loading_2.jpeg` | 2688×1512 | 1.412 KB | `loading2.background` |
| 19 | `Designer Visual/logo.png` | 800×800 | 82 KB | `brand.logo.symbol` (PNG transparente) |
| 20 | `Designer Visual/menu_frame_bootloader.png` | 2556×1536 | 3.598 KB | `bootloader.menu_frame` |
| 21 | `Wallpaper/eonlux-wallpaper-1.jpg` | 2528×1686 | 1.675 KB | `wallpaper.desktop` |
| 22 | `Wallpaper/eonlux-wallpaper-2.jpg` | 2528×1696 | 2.626 KB | `wallpaper.alternatives` |
| 23 | `Wallpaper/eonlux-wallpaper-3.jpg` | 2528×1696 | 2.525 KB | `wallpaper.alternatives` |
| 24 | `Wallpaper/eonlux-wallpaper-4.jpg` | 2528×1696 | 2.200 KB | `wallpaper.alternatives` |
| 25 | `Wallpaper/eonlux-wallpaper-5.jpg` | 2528×1696 | 3.033 KB | `wallpaper.alternatives` |
| 26 | `Wallpaper/eonlux-wallpaper-6.jpg` | 2528×1696 | 2.467 KB | `wallpaper.alternatives` |
| 27 | `Ícones/eonlux-avatar.svg` | vetor 128×128 | 2 KB | `brand.avatar` |
| 28 | `Ícones/eonlux-care-center.svg` | vetor 128×128 | 3 KB | `app.care-center.icon` |
| 29 | `Ícones/eonlux-guardian.svg` | vetor 128×128 | 1 KB | `app.safe-guardian.icon` |
| 30 | `Ícones/eonlux-launchpad.svg` | vetor 30×30 | 1 KB | `dock.launchpad.button` |
| 31 | `Ícones/eonlux-settings.svg` | vetor 128×128 | 2 KB | `app.eonlux-desktop.icon` (provisório) |

---

## 5. Derivados que serão gerados (por fase)

| Fase | Derivados |
|---|---|
| 2 — Bootloader | Fundos do GRUB em 1024×600, 1366×768 e 1920×1080 a partir de `background_bootloader.png` (e avaliar `bootloader_final_Claro.jpeg` como variante); moldura fatiada de `menu_frame_bootloader.png`; logo em tamanhos proporcionais |
| 3 — Loading 1 | Fundo `loading_1.png` em resoluções-alvo; sprites/overlay da barra de progresso e estilos de texto em azul-marinho |
| 4 — Loading 2 | Fundo `loading_2.jpeg` em resoluções-alvo e versão otimizada para carregamento rápido |
| 5–7 — Shell | Ícones da barra, dock, lixeira (criar SVG vazia/cheia), Launchpad e logo em PNG/SVG por classe de tela; fallback opaco |
| 8 — Tema | SVGs dos botões de janela (Fechar quadrado arredondado, Maximizar triângulo para cima, Minimizar triângulo para baixo) em todos os estados; ícones simbólicos CSD; tokens de cor a partir da paleta dos SVGs + mockups; versões monocromáticas do logo |
| 9–12 — Apps | Ícones finais dos apps (confirmar ícone do Eonlux Desktop); ilustrações de estados vazios, se necessárias |
| 13 — ISO | Todos os assets finais empacotados, otimizados e com licenças documentadas |

Os scripts de geração ficarão em `scripts/assets/` e serão executáveis novamente a qualquer momento (build reproduzível).

---

## 6. Checklist de assets

- [x] Logo do sistema em vetor (`eonlux-logo.svg`) e PNG transparente (`logo.png`).
- [ ] Versões monocromáticas do logo (claro/escuro) — derivar.
- [x] Fundo do bootloader (`background_bootloader.png`), moldura (`menu_frame_bootloader.png`), mockup (`Bootloader.jpg`) e alternativa clara (`bootloader_final_Claro.jpeg`).
- [x] Artes de fundo do Loading 1 (`loading_1.png`) e do Loading 2 (`loading_2.jpeg`); logo separado.
- [x] Papel de parede exclusivo (`eonlux-wallpaper-1.jpg`) e 5 alternativas.
- [x] Referências da barra superior, dockbar e Launchpad (`aparência_desktop.jpg`, `Designer Menu iniciar.png`, `Eonlux Safe Guardian_notificações.jpg`).
- [x] Referências de janelas e tema escuro/claro (`Eonlux Desktop.png`, `Safe Guardian.png`, `Eonlux Care Center - Visão Resumida.png`, Arquivos, Terminal), com a ressalva da marca LegacyOS e dos botões de janela (D-22 confirmada: prevalece o briefing).
- [ ] Arte própria dos botões de janela (SVG/PNG) — criar na Fase 8 conforme briefing.
- [ ] Ícones de lixeira vazia/cheia — criar ou receber.
- [x] Ícones de Care Center, Safe Guardian, Launchpad e avatar; engrenagem para o Eonlux Desktop (provisória).
- [ ] Ícone definitivo do Eonlux Desktop e ícone do serviço Care (se houver) — confirmar.
- [ ] Sons do sistema (se forem próprios) — opcional; usar seleção livre se não houver.
