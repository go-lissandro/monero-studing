# 📦 Monero Miner — Pacote Portátil Multi-Máquina

Todas as máquinas mineram para a **mesma wallet**. O pool soma o hashrate
automaticamente e o **Pending Balance** é unificado por endereço.

> **Wallet:** `881k4F19v...Ssqzef` (configurada no `.env.example`)
> **Pool:** pool.supportxmr.com:3333

---

## ✅ Requisito em todas as máquinas

- **Docker** (Docker Desktop no Windows/Mac, Docker Engine no Linux)
- Internet
- Linux: `sudo bash scripts/boost-miner.sh` (para HugePages/MSR)

---

## 🐧 Linux (qualquer PC com Docker)

```bash
# 1. Copiar a pasta do projeto (via pendrive/rede/git)
cp -r monero-docker-mining ~/monero-miner && cd ~/monero-miner

# 2. Configurar (já vem com sua wallet; só ajustar THREADS se quiser)
cp .env.example .env
#   . Edite se quiser: THREADS=auto, WORKER_NAME=pc2, etc.

# 3. Subir
docker compose up -d --force-recreate xmrig

# 4. Verificar
docker logs xmrig 2>&1 | grep -iE 'accepted|rejected'

# 5. Boost (opcional, ganho ~15%)
sudo bash scripts/boost-miner.sh
```

---

## 🪟 Windows (PC com Docker Desktop)

1. **Instalar Docker Desktop** (https://www.docker.com/products/docker-desktop/)
2. Abra o **PowerShell** e ative o WSL2 se pedir
3. Copie a pasta do projeto → `C:\monero-miner`
4. No PowerShell, dentro da pasta:
   ```powershell
   cp .env.example .env
   docker compose up -d --force-recreate xmrig
   docker logs xmrig 2>&1 | Select-String "accepted|rejected"
   ```

> 💡 Windows usa o `scripts/windows/` para o serviço idle (pausar quando você
> usa o PC): `python scripts/windows/install_service.py`

---

## 🍎 Mac (Docker Desktop)

```bash
cp .env.example .env
docker compose up -d --force-recreate xmrig
docker logs xmrig 2>&1 | grep -iE 'accepted|rejected'
```

> CPUs Apple Silicon são **muito eficientes** para RandomX — vale a pena!

---

## 📊 Como acompanhar o total (soma de todas)

Abra no navegador (qualquer máquina, quando o DNS resolver):

```
https://supportxmr.com/#/dashboard/881k4F19vXjgtUTrbdKG22LqddKgcSAsgSibZz62K1DWHgrRwPWm1vYa3jJuRgy6HX3eRyovd4jhbed2W9dpqKAA1Ssqzef
```

**Pending Balance** = soma de todas as máquinas.

---

## ⚠️ Recomendações por máquina

| Dica | Motivo |
|---|---|
| `THREADS=auto` | Usa todos os núcleos (máx hashrate) |
| Nomeie workers (`WORKER_NAME=pc2`, `pc3`...) | Facilita identificar cada máquina no dashboard |
| Não use a máquina para outros workloads pesados | Miner consome 100% CPU |
| Energia | Se pagar a conta de luz, o custo de ~50W/PC pode ser > XMR. Só vale se a energia for barata/grátis |

---

## 🔒 Segurança

- O `.env` contém seu endereço (não é segredo, é público — mas não compartilhe o `.keys` da wallet)
- A **frase-semente (25 palavras)** da wallet só você deve ter
- Backup da carteira: `wallet_1.keys` + `.env` no **pendrive**
