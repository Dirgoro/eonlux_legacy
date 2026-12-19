# 07 — Decisões e pendências

Este documento registra as decisões do projeto. As decisões da Fase 0 foram **confirmadas pelo responsável em 18/12/2026**; a **D-21** foi confirmada em **19/12/2026**, junto com a aprovação do portão da Fase 1. As demais continuam com proposta padrão e podem ser respondidas citando o ID.

---

## Decisões confirmadas

| ID | Decisão confirmada | Registro | Fase |
|---|---|---|---|
| **D-01** | Perfil de desenvolvimento: VM com **2 GB de RAM e 2 vCPU**, disco de 24 GB (4 GB de swap), tela **1024×600**, mais um perfil de teste com **1 GB de RAM**. Os dados reais do D260 podem ser informados depois para ajustar a VM e as metas. | Confirmada em 18/12/2026; executada na Fase 1 (`eonlux-dev-legacy` 2 GB/2 vCPU e clone `eonlux-test-1gb` 1 GB/1 vCPU); hardware físico ainda pode ser detalhado | 1 |
| **D-02** | Foco exclusivo em **64 bits** (`amd64`), como o Aspire One D260. | Confirmada em 18/12/2026 | 1 |
| **D-03** | "Zoom da tela" no Eonlux Desktop significa **escala da interface** (presets de 100%, 110% e 125%), não lupa de acessibilidade. | Confirmada em 18/12/2026 | 9 |
| **D-04** | Nome de exibição **Eonlux OS**, versão **0.1.0-alpha1**. O texto "EonluxOS 1.0 Core" do mockup do bootloader é ilustrativo; as telas finais usam o nome/versão oficiais. | Confirmada em 18/12/2026 | 1+ |
| **D-05** | Repositório **público** `https://github.com/Dirgoro/eonlux_legacy`; **código sob GPL-3.0** (`LICENSE` já no repositório). | Confirmada em 17/12/2026 | 0 |
| **D-05 (imagens)** | As imagens/artes enviadas ficam com **todos os direitos reservados**: podem permanecer no repositório público como material do projeto, mas não podem ser reutilizadas por terceiros sem autorização. | Confirmada em 18/12/2026 | 0+ |
| **D-09** | A barra superior inclui **volume, Wi-Fi e bateria** (como nos mockups) à direita, além do **calendário** e do **relógio 24h**. A data central é completa, com dia da semana, dia, mês e ano. O logo à esquerda abre a busca. | Confirmada em 18/12/2026 | 5 |
| **D-21** | zram com **lz4** como algoritmo padrão (75% da RAM, prioridade 100); `zstd` disponível via `ALGO=zstd` em `/etc/default/zramswap`. | Confirmada em 19/12/2026 com base no benchmark da Fase 1: lz4 é muito mais rápido sob pressão em 1–2 GB (em 1 vCPU, 2.045.748 contra 1.292.503 bogo ops); zstd comprime ~44–46% mais, mas perde em CPU/bogo ops | 1 |
| **D-22** | Os botões de janela ficam **à esquerda**, nesta ordem: **Fechar** (quadrado de bordas arredondadas), **Maximizar** (triângulo para cima) e **Minimizar** (triângulo para baixo). Os botões à direita dos mockups são referência desatualizada. | Confirmada em 18/12/2026 | 8 |
| **D-23** | Launchpad com aba **Todos** alfabética e sem seções/agrupamentos, mais abas **Escritório** (absorve Produtividade), **Internet** (absorve Social), **Mídia** (absorve Multimídia), **Gráficos**, **Jogos**, **Utilidades**, **Educação**, **Sistema**, **Desenvolvimento** e **Outros** (apps sem categoria). Abas vazias ficam ocultas. | Confirmada em 18/12/2026 | 7 |
| **D-25** | A ISO do Eonlux OS deve manter o **modo live ativado para testes do sistema**: boot completo sem instalar, com a sessão Eonlux e os aplicativos disponíveis para validação. O modo live é obrigatório na Fase 13, independentemente da escolha do instalador (D-17). | Confirmada em 19/12/2026 | 13 |

---

## Decisões em aberto (não bloqueiam a Fase 1)

| ID | Pergunta | Proposta padrão | Fase |
|---|---|---|---|
| **D-06** | O que deve acontecer ao clicar no **logo do canto esquerdo da dockbar**? | Abrir um menu rápido do sistema (Sobre, Configurações, Bloquear, Suspender, Reiniciar, Desligar) | 6 |
| **D-07** | "Dockbar expansível" significa crescer horizontalmente conforme abrem aplicativos (proposta) ou também se auto-ocultar quando não usada? | Cresce horizontalmente; sempre visível, exceto em tela cheia legítima | 6 |
| **D-08** | O desktop deve ser **limpo, sem ícones de arquivos** (proposta), ou mostrar ícones como Lixeira/Início na área de trabalho? | Desktop limpo; arquivos ficam no Thunar e na Lixeira da dockbar | 4 |
| **D-10** | O Launchpad deve ter campo de busca interno? | Sem busca interna (a busca fica na barra superior); abas vazias ocultas e "Outros" para apps sem categoria já confirmados em D-23 | 7 |
| **D-11** | No boot, entrar direto no desktop (autologin) e mostrar tela de login apenas no logout (proposta)? | Sim, autologin no boot; greeter tematizado no logout | 4 |
| **D-12** | O sistema será apenas em **pt-BR** ou também em inglês? | pt-BR como padrão; estrutura pronta para tradução futura, sem prometer inglês no alpha | 1+ |
| **D-13** | O Care Center deve atualizar os valores somente ao abrir e no botão "Atualizar agora" (proposta) ou também automaticamente a cada ~5 s enquanto estiver aberto? | Atualizar ao abrir + botão manual; sem atualização contínua | 11 |
| **D-14** | Sobre a bateria CMOS: quando o equipamento não expuser sensor de tensão, o Care Center deve mostrar "Não disponível neste equipamento" em vez de leituras improvisadas? | Sim, mostrar indisponível com explicação; alertar só quando houver sensor real | 10/11 |
| **D-15** | Quais aplicativos padrão devem vir instalados além dos Eonlux? | Firefox ESR, Thunar, Mousepad, Terminal XFCE, Ristretto, Parole e suíte de escritório leve (a definir entre LibreOffice e alternativas leves do Debian 13) | 1/13 |
| **D-16** | O bloqueio da área de trabalho deve impedir qualquer alteração visual até autenticação de administrador? | Sim, bloqueio via Polkit + modo quiosque do XFCE + política do shell | 9 |
| **D-17** | A entrega final deve ser uma **ISO live com instalador Calamares** (proposta) ou apenas uma imagem live? | ISO híbrida (BIOS legado + UEFI sem Secure Boot) com Calamares e marca Eonlux | 13 |
| **D-18** | O repositório APT próprio para atualizações do Eonlux entra no alpha ou fica para depois? | Fora do alpha; atualizações via APT do Debian e reinstalação/upgrade dos pacotes Eonlux | 13 |
| **D-19** | Você consegue testar snapshots/ISOs no D260 real durante o projeto? | Sim; a validação física é obrigatória para o portão final | 4+ |
| **D-20** | O swap em disco de 4 GB deve ser uma **partição dedicada** criada na instalação (proposta) ou um **arquivo `/swapfile`**? | Partição dedicada no sistema instalado; swapfile na VM de desenvolvimento; Calamares avisa se o disco não comportar | 13 |
| **D-24** | O Eonlux Desktop do alpha cobre só o escopo do briefing (Aparência, Som, Tela, Sistema, Sobre) ou também Rede e internet, Notificações, Contas e Privacidade, como na barra lateral do mockup? | Manter o escopo do briefing no alpha; itens extras podem virar atalhos para painéis do XFCE em versão futura | 9 |

---

## Premissas já adotadas (a menos que você peça mudança)

- Base **Debian 13 (Trixie)**, XFCE, X11, arquitetura `amd64`.
- Shell próprio (`eonlux-shell`) em GTK 3 com barra superior, dockbar, Launchpad e busca; XFCE permanece como núcleo.
- Transparência por alpha (sem blur em tempo real), com perfis Leve/Equilibrado/Completo e fallback opaco.
- Nomes internos provisórios: `eonlux-shell`, `eonlux-care`, `eonlux-care-center`, `eonlux-safe-guardian`, `eonlux-desktop`, `eonlux-theme`, `eonlux-branding`, `eonlux-boot`, `eonlux-session`.
- Documentação e interface em português do Brasil; código e nomes técnicos em inglês.
- Somente dados reais de sensores; nada de valores simulados na interface.
- O Eonlux Care não faz coleta contínua em segundo plano; coleta no boot e sob demanda.
- Memória: **zram com 75% da RAM (prioridade 100) + swap em disco de 4 GB (prioridade 10)**, com `zswap.enabled=0` e parâmetros de memória calibráveis; algoritmo **lz4** confirmado (D-21, 19/12/2026; `zstd` configurável via `ALGO=` em `/etc/default/zramswap`).
- **Exceção aprovada no portão da Fase 1 (19/12/2026):** a meta de RAM ociosa ≤ 450 MB não foi atingida na base XFCE pura (516–576 MB nos perfis de 2 GB e 1 GB); a meta será reavaliada nas Fases 4–5, com o Eonlux Shell e a limpeza de serviços/autostart.
- VM de desenvolvimento com **VBoxSVGA** (3D desligado, 128 MB VRAM, 1024×600), sem Guest Additions (removidas por deadlock do `vboxguest` no kernel 6.12; SSH/coleta via NAT e OpenSSH).
- **Marca oficial:** Eonlux, com o símbolo orbital azul de `eonlux-logo.svg`; os textos "LegacyOS" que aparecem em mockups antigos são exploração visual e serão substituídos pelo nome oficial em toda a interface.
- **Repositório:** público, `https://github.com/Dirgoro/eonlux_legacy`, branch `main`; código sob **GPL-3.0**; imagens/artes com **todos os direitos reservados**.
- **Imagens recebidas em 17/12/2026:** 31 arquivos catalogados em [05 — Identidade visual e assets](05-identidade-visual-e-assets.md) e preservados em `assets/incoming/`.
- O projeto não é uma versão oficial do Debian e preservará créditos e licenças do Debian e do XFCE.

---

## O que falta receber / próximos passos

1. **Fase 2 — Bootloader (GRUB)** em andamento a partir de 19/12/2026, após aprovação do portão da Fase 1 (exceção de RAM ociosa aprovada e D-21 confirmada com lz4).
2. **Autenticação no GitHub** para enviar os commits locais (o `gh` ainda não está logado e não há credenciais salvas). Depois do `gh auth login`, o push pode ser feito.
3. **Dados reais do D260** (RAM, CPU, Wi-Fi e disco), quando você tiver acesso ao equipamento, para ajustar a VM e as metas de desempenho — não bloqueou a Fase 1, que rodou nos perfis de 2 GB e 1 GB.
4. **D-24** (escopo do Eonlux Desktop) e as demais decisões não bloqueantes, quando a fase correspondente chegar.
5. **Validação física (D-19)** nos marcos das Fases 4, 6, 8 e 13.
