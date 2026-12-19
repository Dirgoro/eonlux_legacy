# Fase 1 — Métricas e evidências

**Data das medições:** 19/12/2026
**Perfis:** `eonlux-dev-legacy` (2 GB, 2 vCPU) e `eonlux-test-1gb` (1 GB, 1 vCPU), ambos com tela 1024×600
**Ambiente:** Debian 13.8 (Trixie), kernel 6.12.122+deb13-amd64, XFCE 4.20 (`xfce4-session` 4.20.2), Thunar 4.20.2, Firefox ESR 153.9.0esr, LightDM 1.32.0, NetworkManager 1.52.1, zram-tools 0.3.7, OpenSSH 10.0p1, VirtualBox 7.2.24 com `VBoxSVGA` (3D off, 128 MB VRAM), sem Guest Additions.

---

## 1. Configuração de memória aplicada

| Item | 2 GB (2 vCPU) | 1 GB (1 vCPU) |
|---|---|---|
| zram0 (`ALGO=lz4`, `PERCENT=75`, `PRIORITY=100`) | 1,4 GiB (1.552.138.240 bytes) | 725,6 MiB (760.803.328 bytes) |
| `/swapfile` (`PRIORITY=10`) | 4 GiB | 4 GiB |
| Swap total (`free -m`) | 5.576 MiB | 4.821 MiB |
| `vm.swappiness` / `vm.page-cluster` | 150 / 0 | 150 / 0 |
| `zswap` | `N` (`zswap.enabled=0` no cmdline) | `N` (`zswap.enabled=0` no cmdline) |
| Unidades falhas (`systemctl --failed`) | 0 | 0 |
| Swap usado em repouso | 0 B | 0 B |

Evidências: `logs/metrics-2gb.txt`, `logs/metrics-1gb.txt`, `logs/cleanboot-final-2gb.txt`, `logs/cleanboot-1gb-final.txt`, `logs/provision-idempotence.txt`.

---

## 2. Boot, desktop e repouso

| Métrica | 2 GB / 2 vCPU | 1 GB / 1 vCPU |
|---|---|---|
| Boot limpo (`systemd-analyze`) | **25,9 s** (10,99 kernel + 14,96 userspace) | **51,9 s** (23,39 kernel + 28,54 userspace) |
| Boot pós-snapshot `fase-00-limpo` | 32,6 s (13,94 + 18,68) | — (clone bootou em ~82 s até SSH) |
| RAM usada em repouso (`free -m`, boot limpo) | 516 MB (1.456 MB disponíveis) | 570 MB (396 MB disponíveis) |
| RAM usada em repouso (coleta `metrics`) | 576 MB (1.397 MB disponíveis) | 560 MB (406 MB disponíveis) |
| CPU ociosa (`vmstat`, 3 amostras após boot) | 100% / 99% / 100% idle | 100% / 99% / 100% idle |
| Xorg (RSS) | ~100 MB | ~107 MB |
| `xfwm4` (RSS) | ~124 MB | ~134 MB |
| `xfce4-session` (RSS) | ~78 MB | ~78 MB |
| `xfdesktop` (RSS) | ~59 MB | ~53 MB |
| `xfce4-panel` + applets (RSS) | ~41 MB + 27–40 MB | ~41 MB + 41 MB + 36 MB |
| Disco (`/`) | 8,8 GB usados de 23 GB (42%) | 8,9 GB usados de 23 GB (42%) |
| Resolução / área útil | 1024×600; `_NET_WORKAREA = 0,27,1024,573` | 1024×600; `_NET_WORKAREA = 0,27,1024,573` |
| Processos essenciais | `xfwm4`, `xfdesktop`, `xfce4-session`, `xfconfd` | `xfwm4`, `xfdesktop`, `xfce4-session`, `xfconfd` |

Observações:

- No primeiro boot do clone de 1 GB, a checagem feita ~1 min após o login ainda não encontrou `xfdesktop` e a captura saiu vazia; era apenas a inicialização lenta do perfil de 1 vCPU. Na checagem seguinte `xfdesktop` estava ativo (PID 1074) e a captura final (`screenshots/cleanboot-1gb-1024x600.png`) mostra o desktop completo.
- A meta de **RAM ociosa ≤ 450 MB** (ideal ≤ 400 MB) não é atingida pela base XFCE pura (516–576 MB nos dois perfis). É a base completa com painéis/applets padrão antes do Eonlux Shell e da revisão de serviços/autostart das Fases 4–5; **exceção aprovada no portão de 19/12/2026** (ver `checklist.md`), com revisão prevista nessas fases.
- CPU ociosa atende à meta (< 2%) após o pico de inicialização.
- A meta de boot ≤ 35 s é atendida no perfil principal de 2 GB (23,7–32,6 s) e não no perfil de teste de 1 GB/1 vCPU (51,9 s).

Evidências: `logs/metrics-2gb.txt`, `logs/metrics-1gb.txt`, `logs/cleanboot-final-2gb.txt`, `logs/cleanboot-1gb-final.txt`, `logs/boot-after-snapshot-2gb.txt`, `screenshots/cleanboot-final-1024x600.png`, `screenshots/cleanboot-1gb-1024x600.png`, `screenshots/xfce-apps-2gb-1024x600.png`.

---

## 3. Benchmark de zram: lz4 × zstd

Procedimento: `build/scripts/benchmark-memory.sh --timeout 60 --worker-mem 120%`, `stress-ng --vm 1 --vm-bytes 120%` fixado na CPU 0, 60 s por algoritmo, com troca real de algoritmo (`lz4 → zstd → lz4`) e restauração do algoritmo original ao final. O `/swapfile` não recebeu páginas em nenhum dos runs válidos (0 B). No run válido de 1 GB, o `/swapfile` foi reiniciado manualmente na preparação com prioridade automática (`-2`, ainda menor que a zram em 100) e restaurado para prioridade 10 (`swapon -p 10`) na coleta; no run de 2 GB permaneceu em prioridade 10 durante todo o teste.

### 2 GB / 2 vCPU (`benchmark-20261219-142820`, `logs/benchmark-details-2gb.txt`)

| Métrica (60 s) | lz4 | zstd |
|---|---|---|
| Tempo de parede (`time`) | 1:05,14 | 1:00,97 |
| `user` / `sys` | 23,90 s / 40,20 s | 3,01 s / 56,47 s |
| CPU do processo | 98% | 97% |
| Falhas de página maiores | 361.735 | 626.581 |
| Bogo ops (real; usr+sys) | 1.807.983 (27.982/s; 28.290/s) | 10.249 (170/s; 173/s) |
| zram DATA / COMPR / TOTAL | 237,1 M / 63,6 M / 67,8 M | 205,6 M / 39,2 M / 43,9 M |
| zram usada como swap após o run | 240,7 M | 234,1 M |
| `/swapfile` usado | 0 B | 0 B |
| OOM | não | não |

### 1 GB / 1 vCPU (`benchmark-20261219-145205`, `logs/benchmark-details-1gb.txt`)

| Métrica (60 s) | lz4 | zstd |
|---|---|---|
| Tempo de parede (`time`) | 1:00,49 | 1:00,87 |
| `user` / `sys` | 45,88 s / 10,78 s | 37,26 s / 14,84 s |
| CPU do processo | 93% | 85% |
| RSS máximo | 621.712 kB | 630.644 kB |
| Falhas de página maiores | 102.072 | 93.254 |
| Bogo ops (real; usr+sys) | 2.045.748 (33.997/s; 36.195/s) | 1.292.503 (21.434/s; 24.942/s) |
| zram DATA / COMPR / TOTAL | 252,8 M / 73,4 M / 77,3 M | 212,5 M / 39,4 M / 43,6 M |
| zram usada como swap após o run | 284,7 M | 247,0 M |
| `/swapfile` usado | 0 B | 0 B |
| OOM | não | não |

**Leitura dos resultados:**

- Em 1 vCPU, o zstd comprimiu ~44–46% menos em COMPR/TOTAL, mas o lz4 entregou **~58% mais bogo ops** (2,05 M contra 1,29 M) e maior fração de CPU útil (93% contra 85%). Em 2 vCPU o lz4 também teve desempenho ordens de grandeza maior sob a mesma carga.
- Em CPU fraca (1 vCPU, cenário mais próximo do Atom), o custo de CPU do zstd não compensa o ganho de compressão para o uso geral e a responsividade.
- **Decisão:** **lz4** mantido como padrão (`ALGO=lz4` em `/etc/default/zramswap`), com `ALGO=zstd` disponível para quem quiser testar/trocar. **D-21 confirmada em 19/12/2026.**
- Um primeiro run de 1 GB foi descartado porque o `/swapfile` estava com 10 MiB residuais do teste de pressão anterior (swapoff/swapon não tinha sido executado); o run válido é o segundo, após limpeza (`clear_swap_rc=0`). O primeiro run de 2 GB também foi descartado por falha na troca de algoritmo (zstd rodou sobre lz4); o run válido é o corrigido, após `activate_zram()` com `hot_remove`/`hot_add`. Os logs descartados ficaram apenas em `build/vm/` (não versionado).

Evidências: `logs/benchmark-lz4-zstd-1vcpu.txt`, `logs/benchmark-details-2gb.txt`, `logs/benchmark-details-1gb.txt`, `logs/benchmark-20261219-142820.tgz`, `logs/benchmark-lz4-zstd-1gb-1vcpu.txt`, `logs/1gb-bundle.tgz`.

---

## 4. Testes de pressão de memória

Procedimento: `build/scripts/pressure-memory.sh` com `stress-ng --vm 1 --vm-bytes <pct> --vm-keep`, fixado na CPU 0, amostragem a cada 2 s de `zramctl`, `swapon --show`, `/proc/meminfo` e `vmstat`; OOM verificado no journal do kernel; sondagens SSH do host a cada ~1,7 s para medir responsividade. `stress-ng --vm-bytes %` calcula o percentual sobre a memória disponível no início do teste.

### 2 GB / 2 vCPU

| Carga | Duração | Pico zram0 (de 1.515.756 KiB) | Pico `/swapfile` | MemAvailable mín. | OOM | Tempo real `stress-ng` | Sondagens SSH |
|---|---|---|---|---|---|---|---|
| 100% | 20 s | 60.388 KiB | 0 | 44 MiB | não | 20,23 s | — |
| 125% | 25 s | 586.276 KiB | 0 | 0 MiB | não | 30,92 s (overrun) | — |
| 150% | 25 s | 1.208.180 KiB | 0 | 0 MiB | não | 30,98 s (overrun) | — |
| 250% | 45 s | 1.515.756 KiB (cheia) | **1.498.376 KiB (~1,43 GiB)** | 3 MiB | não | 51,21 s (overrun) | **26/26 rc=0**, 319–2.409 ms (média 1.071 ms) |

### 1 GB / 1 vCPU

| Carga | Duração | Pico zram0 (de 742.972 KiB) | Pico `/swapfile` | MemAvailable mín. | OOM | Tempo real `stress-ng` | Sondagens SSH |
|---|---|---|---|---|---|---|---|
| 100% | 20 s | 256 KiB | 0 | 254 MiB | não | 20,79 s | — |
| 125% | 20 s | 21.248 KiB | 0 | 139 MiB | não | 20,06 s | — |
| 150% | 25 s | 251.080 KiB | 0 | 64 MiB | não | 25,81 s | — |
| 350% | 45 s | 742.972 KiB (cheia) | **1.059.528 KiB (~1,01 GiB)** | 15 MiB | não | 51,07 s (overrun) | **28/28 rc=0**, 245–2.233 ms (média 889 ms) |

**Leitura dos resultados:**

- Em todos os cenários a zram foi usada primeiro e o `/swapfile` só recebeu páginas quando a zram encheu (cargas de transbordo de 250% em 2 GB e 350% em 1 GB).
- Não houve OOM nem congelamento: as sondagens SSH continuaram respondendo durante o transbordo (pior caso ~2,4 s em 2 GB e ~2,2 s em 1 GB).
- O `stress-ng` estourou o timeout em alguns runs de carga alta e reportou `bogo ops 0`; é efeito do próprio stress-ng sob saturação, não OOM.
- Após os testes, as VMs foram reiniciadas/limpas; o swap voltou a 0 B e o zram0 a lz4 com 0 B usados antes das capturas finais e do snapshot.

Evidências: `logs/pressure-2gb-100pct.txt`, `logs/pressure-2gb-125pct.txt`, `logs/pressure-2gb-150pct.txt`, `logs/pressure-2gb-250pct.txt`, `logs/responsiveness-2gb-250pct.txt`, `logs/pressure-2gb-bundle.tgz`, `logs/pressure-1gb-100pct.txt`, `logs/pressure-1gb-125pct.txt`, `logs/pressure-1gb-150pct.txt`, `logs/pressure-1gb-350pct.txt`, `logs/responsiveness-1gb-350pct.txt`, `logs/1gb-bundle.tgz`.

---

## 5. Calibração registrada

| Parâmetro | Valor final (Fase 1) | Justificativa |
|---|---|---|
| `ALGO` (zram) | **lz4** (D-21 confirmada em 19/12/2026) | Mais bogo ops e menor custo de CPU sob pressão em 1–2 GB; zstd disponível via `ALGO=zstd` |
| `PERCENT` (zram) | 75 | zram de 75% da RAM; testes de transbordo mostram que enche antes de recorrer ao disco |
| `PRIORITY` (zram) | 100 | Prioridade maior que o swap em disco |
| Swap em disco | `/swapfile` 4 GiB, prioridade 10 (VM de desenvolvimento) | Reserva de segurança; só usada no transbordo |
| `vm.swappiness` | 150 | Mantido; favorece zram sem thrashing nos testes |
| `vm.page-cluster` | 0 | Mantido; leitura em bloco unitário adequada à zram |
| `zswap.enabled` | 0 | Evita compressão duplicada |

---

## 6. Funcionalidades verificadas (2 GB)

| Item | Resultado | Evidência |
|---|---|---|
| Locale pt_BR.UTF-8, teclado `br`/`abnt2`, timezone `America/Sao_Paulo`, NTP ativo | OK | `logs/environment-checks.txt` |
| Rede NAT + internet (`HTTP/2 200` em `deb.debian.org`) | OK | `logs/environment-checks.txt` |
| Áudio Intel 82801AA-ICH + PipeWire 1.4.2 (`aplay` rc=0, `pw-play` rc=0, volume 0.40) | OK | `logs/audio-check.txt`, `logs/audio-final.txt` |
| Terminal XFCE, Thunar e Firefox ESR abrindo dentro da área útil | OK | `logs/apps-open-2gb.txt`, `screenshots/xfce-apps-2gb-1024x600.png` (Terminal 717×369, Firefox 1024×549, Thunar 640×480 em workarea 1024×573) |
| Sem `vboxguest`/Guest Additions; só `vboxvideo` in-tree | OK | `logs/metrics-2gb.txt`, `logs/cleanboot-final-2gb.txt` |
| Provisionamento idempotente (5ª execução, RC=0, hashes iguais, `zramswap` sem restart) | OK | `logs/provision-idempotence.txt`, `logs/provision-run5.log` |
| Boot limpo pós-snapshot e pós-criação do snapshot `fase-01-base` | OK | `logs/cleanboot-final-2gb.txt`, `logs/boot-after-snapshot-2gb.txt` |

Mensagens de log conhecidas e não críticas: `vboxvideo: vbva_enable failed` / `hgsmi_get_mode_hints failed: -5` (falta de Guest Additions), `systemd-ssh-generator` (AF_VSOCK indisponível) e duas regras `90-alsa-restore.rules` sem rótulo correspondente. Nenhuma gera unidade falha ou impede boot, rede, áudio ou vídeo.

---

## 7. Artefatos fora do versionamento

- `build/iso/`, `build/vm/`, `build/out/` são ignorados pelo `.gitignore` (chave SSH, credenciais, ISOs e logs descartados ficam apenas locais).
- VMs e snapshots ficam no VirtualBox do host:
  - `eonlux-dev-legacy`: `poweroff`; snapshots `fase-00-limpo` (`bf2a649b-5216-4031-92e4-ddab5236d3ff`) e `fase-01-base` (`c4dac03f-dd8a-4d9b-ae5b-789df40c2c44`, atual); UART de diagnóstico desligada.
  - `eonlux-test-1gb`: `poweroff`; clone de `fase-00-limpo` (1 GB, 1 vCPU, SSH NAT 2223).
