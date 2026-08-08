# Monero CPU Miner — Docker + Idle Automation

Minera Monero (XMR) com CPU usando **XMRig 6.21.0** compilado a partir do
código-fonte dentro de uma imagem **Alpine multi-stage** (nada de binário
pré-compilado baixado, evitando falsos positivos de antivírus). A mineração
é **pausada automaticamente quando você usa o PC** e **retomada após 5
minutos de inatividade** (configurável).

```
┌──────────────┐   idle detection   ┌─────────────────────┐
│ Host scripts │ ─────────────────▶ │ docker compose      │
│ Linux/Windows│  pause / unpause   │ pause | unpause     │
└──────────────┘                    └──────────┬──────────┘
                                               │ runs XMRig → pool.supportxmr.com:3333
```

## Pré-requisitos

- **Docker Engine + Docker Compose v2** (`docker compose version`)
- Python 3 (apenas para os scripts de detecção de ociosidade)
- Linux: `xprintidle` para X11 (opcional; GNOME Wayland é auto-detectado)

## Começando (todos os SO)

```bash
cd monero-docker-mining
cp .env.example .env          # 1) cria a config
nano .env                     # 2) edite WALLET_ADDRESS (obrigatório)
docker compose build          # 3) compila o XMRig (primeira vez demora ~5-10 min)
docker compose up -d          # 4) sobe o minerador
docker compose logs -f        # 5) veja hashrate / logs em tempo real
```

## Como ajustar

| O quê | Onde | Como |
|-------|------|------|
| **Carteira** | `.env` → `WALLET_ADDRESS` | obrigatório; preencha antes do `up` |
| **Threads** | `.env` → `THREADS` | `auto` (todos os núcleos) ou número ex.: `4`; depois `docker compose up -d --force-recreate` |
| **Pool** | `.env` → `POOL_URL` | padrão `pool.supportxmr.com:3333` |
| **Worker** | `.env` → `WORKER_NAME` | padrão `worker1` |
| **Ociosidade** | `.env` → `IDLE_THRESHOLD_MINUTES` | padrão `5`; depois reinicie o serviço de monitoramento |

## Comandos úteis

```bash
docker compose logs -f        # hashrate e logs (Ctrl+C para sair)
docker compose pause          # pausa manual (para de usar CPU)
docker compose unpause        # retoma manualmente
docker compose restart        # reinicia
docker compose down           # PARA TUDO e remove o container
docker compose down -v        # como acima + remove a imagem
```

## Se o hashrate ficar em 0 H/s

Antes de tudo, confirme que o **nome do pool resolve por DNS na sua máquina**
(o container herda o DNS do host):

```bash
getent hosts pool.supportxmr.com   # Linux/macOS
# ou em um navegador: https://pool.supportxmr.com (deve carregar)
```

Se o comando não retorna um IP, ajuste o `POOL_URL` no `.env` para um endereço
que resolva (ou corrija o DNS do sistema). Depois recrie o container:
`docker compose up -d --force-recreate`.

## Automação de ociosidade por SO

### Linux (systemd — serviço do usuário)

```bash
# 1) (recomendado para X11) instale o detector de idle:
#    Debian/Ubuntu: sudo apt install xprintidle
#    Fedora:        sudo dnf install xprintidle
#    Arch:          sudo pacman -S xprintidle
#    GNOME Wayland: nada a instalar (auto-detectado)

# 2) instale e ative o serviço (rode na sua sessão gráfica):
./scripts/linux/install_service.sh

# 3) gerencie:
systemctl --user status  xmrig-idle   # status
systemctl --user restart xmrig-idle   # reiniciar (ex.: após mudar .env)
systemctl --user stop    xmrig-idle   # parar o monitor
```

- Pausa a mineração assim que detecta uso do PC; retoma após
  `IDLE_THRESHOLD_MINUTES` de inatividade.
- Se o container estiver parado (`docker compose down`), o monitor **não**
  sobe ele sozinho — isso respeita uma parada manual sua.

### Windows (serviço pywin32)

```powershell
# PowerShell ADMINISTRADOR:
powershell -ExecutionPolicy Bypass -File .\scripts\windows\install_service.ps1
# ou manualmente:
python .\scripts\windows\install_service.py install
python .\scripts\windows\install_service.py start
```

- Gerencie: `sc query XMRigIdleMonitor` · `install_service.py stop|remove`
- Teste em primeiro plano: `python .\scripts\windows\idle_monitor.py debug`
- **Nota (Docker Desktop):** o serviço roda como `LocalSystem`. Se o seu
  Docker Desktop exige a sessão do usuário, configure o serviço para rodar
  como o seu usuário (Services.msc → XMRigIdleMonitor → Log On) **ou** use
  uma Scheduled Task de logon rodando `idle_monitor.py` (roda no seu contexto
  de usuário e funciona direto com o Docker Desktop).

## Verificando hashrate

O XMRig loga o hashrate a cada 30s:

```text
[2026-08-08 12:00:00] speed 10s/60s/15m 542.5 550.1 n/a H/s max 553.2 H/s
```

O hashrate esperado depende do CPU (RandomX). Ex.: Ryzen 7 5800X ≈ 9-11 kH/s.

## Estrutura

```
monero-docker-mining/
├── docker/            # Dockerfile multi-stage + entrypoint
├── docker-compose.yml
├── .env.example       # modelo de configuração
├── scripts/
│   ├── linux/         # idle_monitor.py + instalador + render.sh (gera o unit systemd)
│   └── windows/       # serviço pywin32 + instaladores
└── README.md
```

> O unit do serviço systemd é **gerado dinamicamente** pelo `render.sh` a partir
> das variáveis de exibição da sua sessão gráfica — não editando um template.

## Testes (opcional)

```bash
./scripts/test.sh        # requer bats (sudo apt install bats)
```

## Segurança

- `WALLET_ADDRESS` vive apenas no `.env` local (fora da imagem; `.dockerignore` exclui).
- O XMRig roda como usuário **não-root** dentro do container.
- Build a partir do código-fonte com checksum SHA256 verificado.