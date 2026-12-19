# Fase 1 — Checklist do portão

**Data:** 19/12/2026
**Perfis testados:** `eonlux-dev-legacy` (2 GB, 2 vCPU, 1024×600) e `eonlux-test-1gb` (1 GB, 1 vCPU, 1024×600)
**Base:** Debian 13.8 (Trixie), XFCE 4.20, kernel 6.12.122+deb13-amd64, VirtualBox 7.2.24 (VBoxSVGA)

**Situação:** critérios técnicos verificados e **portão aprovado pelo responsável em 19/12/2026**, incluindo a exceção de RAM ociosa (revisão nas Fases 4–5) e a confirmação da D-21 (lz4 como padrão; zstd configurável via `ALGO=zstd`).

---

## Critérios do portão

| Critério | Resultado | Evidência |
|---|---|---|
| Debian 13 + XFCE funcional na VM em 1024×600 | **OK** | `logs/metrics-2gb.txt`, `logs/cleanboot-final-2gb.txt`, `logs/boot-after-snapshot-2gb.txt`, `screenshots/cleanboot-final-1024x600.png` |
| zram (75% da RAM) + swap em disco (4 GB) ativos, priorizados e aprovados em 1 GB e 2 GB | **OK** | `logs/metrics-2gb.txt`, `logs/metrics-1gb.txt`, `logs/pressure-*`, `logs/responsiveness-*` |
| Provisionamento reproduzível a partir do snapshot limpo | **OK** | `logs/provision-idempotence.txt`; snapshot `fase-00-limpo` (UUID `bf2a649b-5216-4031-92e4-ddab5236d3ff`), boot validado em `logs/boot-after-snapshot-2gb.txt`; clone `eonlux-test-1gb` bootou e passou nos testes |
| Métricas iniciais registradas | **OK** | `metrics.md`, `logs/metrics-2gb.txt`, `logs/metrics-1gb.txt` |
| Snapshot `fase-01-base` criado e documentação atualizada | **OK** | Snapshot `fase-01-base` (UUID `c4dac03f-dd8a-4d9b-ae5b-789df40c2c44`); `docs/01`, `docs/02`, `docs/06`, `docs/07`, `README.md` |

---

## Testes funcionais (T1/T2)

| Teste | Resultado | Observações / evidência |
|---|---|---|
| Boot completo até o desktop XFCE em 1024×600, sem tela preta | **OK** | 2 GB: boot estável, 0 unidades falhas (`cleanboot-final-2gb.txt`). 1 GB: desktop levou mais tempo para acomodar na primeira inicialização; depois estável (`cleanboot-1gb-final.txt`). |
| Resolução confirmada (`xrandr`/`xdpyinfo`) e persistente | **OK** | `1024x600`; área útil `_NET_WORKAREA = 0,27,1024,573` nos dois perfis. Configuração via `/etc/lightdm/lightdm.conf.d/60-eonlux-display.conf` + autostart `eonlux-vm-display-session.desktop`. |
| `systemctl --failed` limpo | **OK** | `0 loaded units listed` nos dois perfis. |
| Rede NAT + internet | **OK** | `nmcli` conectado; `HTTP/2 200` em `deb.debian.org` (`environment-checks.txt`, `cleanboot-*`). |
| Áudio (sink e reprodução) | **OK** | Sink "Áudio interno"; `aplay` rc=0; `pw-play` rc=0; volume 0.40 (`audio-check.txt`, `audio-final.txt`). |
| Terminal, Thunar e Firefox abrindo e cabendo na área útil | **OK** | `apps-open-2gb.txt` + `screenshots/xfce-apps-2gb-1024x600.png`: Terminal 717×369, Firefox 1024×549, Thunar 640×480 dentro de 1024×573 úteis. |
| Teclado ABNT2/pt-BR e fuso `America/Sao_Paulo` | **OK** | `layout: br`, `variant: abnt2`, `LANG=pt_BR.UTF-8`, timezone `America/Sao_Paulo` (`environment-checks.txt`). |
| Sem `vboxguest`/Guest Additions; driver `vboxvideo` in-tree | **OK** | Apenas `vboxvideo` e dependências DRM carregados; nenhuma unidade `vbox*`; sem pacotes `virtualbox-guest-*` (`metrics-*.txt`). |
| Provisionamento idempotente (2ª execução sem efeitos colaterais) | **OK** | 5ª execução: RC=0; mesmos SHA-256 antes/depois em `/etc/fstab`, GRUB, zramswap, sysctl, teclado, locale, authorized_keys e setup de display; `zramswap` sem restart (`NRestarts=0`, timestamp inalterado); `/swapfile` com mtime inalterado (`provision-idempotence.txt`). |
| Memória: zram 75%, prioridade 100, swap em disco 4 GB, prioridade 10, `zswap.enabled=0`, sysctl | **OK** | 2 GB: zram0 1,4 GiB (1.552.138.240 bytes), swapfile 4 GiB, swap total 5.576 MiB. 1 GB: zram0 725,6 MiB (742.972 KiB), swap total 4.821 MiB. `vm.swappiness=150`, `vm.page-cluster=0`, `zswap=0`/`zswap.enabled=0` no cmdline. (`metrics-*.txt`). |
| Pressão de memória — 2 GB (100%, 125%, 150%, transbordo 250%) | **OK** | Zram usada primeiro; `/swapfile` só entrou no transbordo (pico 1.498.376 KiB); sem OOM; 26/26 sondagens SSH rc=0 (pior 2.409 ms). `pressure-2gb-*`, `responsiveness-2gb-250pct.txt`, `pressure-2gb-bundle.tgz`. |
| Pressão de memória — 1 GB (100%, 125%, 150%, transbordo 350%) | **OK** | Zram usada primeiro; `/swapfile` só entrou no transbordo (pico 1.059.528 KiB); sem OOM; 28/28 sondagens SSH rc=0 (pior 2.233 ms). `pressure-1gb-*`, `responsiveness-1gb-350pct.txt`, `1gb-bundle.tgz`. |
| Benchmark lz4 × zstd em 1 vCPU | **OK** | lz4 escolhido: mais taxa de operações sob pressão e menor custo de CPU; zstd comprime ~35–46% mais (44–46% em 1 vCPU), porém é mais lento em CPU fraca (`benchmark-*`, `metrics.md`). |
| Boot pós-snapshot e pós-troca de controlador gráfico | **OK** | `VBoxSVGA` estável em 1024×600; `VMSVGA` foi descartado (travava em tela preta 720×400). Guest Additions 7.2.24 removidas (deadlock `vboxguest` no kernel 6.12). |

---

## Exceções e decisões do portão (aprovadas em 19/12/2026)

1. **Meta de RAM ociosa (≤ 450 MB) não atingida no XFCE puro — exceção aprovada:** medido 516–576 MiB no perfil de 2 GB e 560–570 MiB no de 1 GB (faixa típica; ver `metrics.md`). É a base XFCE completa, antes do Eonlux Shell próprio e da revisão de serviços/autostart das Fases 4–5; a meta será reavaliada nessas fases.
2. **D-21 confirmada — lz4 como padrão:** recomendação do benchmark da Fase 1 aceita; `ALGO=zstd` continua disponível em `/etc/default/zramswap`.
3. **Boot em 1 GB:** 51,9 s (`systemd-analyze`) no clone de 1 vCPU/1 GB, acima da meta de 35 s; o perfil principal de 2 GB ficou em 23,7–32,6 s (dentro da meta). O perfil de 1 GB é o cenário mais apertado para testes de memória, não a VM principal de desenvolvimento.
4. **Mensagens de log conhecidas e não críticas:** `vboxvideo` (vbva_enable/hgsmi_get_mode_hints) por falta de Guest Additions, `systemd-ssh-generator` (AF_VSOCK) e duas regras `90-alsa-restore.rules`; nenhuma gera unidade falha ou impede boot/áudio/rede.
5. **Envio ao GitHub:** commits locais ainda não enviados; `gh` sem autenticação.
6. **Validação física no D260 (D-19):** pendente para os marcos das Fases 4, 6, 8 e 13.

---

## Snapshot e limpeza

- `fase-00-limpo` — `bf2a649b-5216-4031-92e4-ddab5236d3ff`: base limpa da Fase 1 (Debian 13 + XFCE, VBoxSVGA, 1024×600, zram/swap provisionados, sem Guest Additions).
- `fase-01-base` — `c4dac03f-dd8a-4d9b-ae5b-789df40c2c44`: estado final validado (mesma base, com boot pós-snapshot conferido).
- `eonlux-test-1gb`: clone completo de `fase-00-limpo` para 1 GB/1 vCPU, SSH NAT na porta 2223; usado nos testes de 1 GB e desligado ao final.
- VM de desenvolvimento `eonlux-dev-legacy` ficou desligada; UART de diagnóstico removido (`uart1=off`), rede NAT/SSH 2222 preservada.
