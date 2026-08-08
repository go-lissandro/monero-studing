#!/bin/bash
# ============================================================
#  Boost v2 - HugePages (RandomX precisa ~1168) + MSR mod via kernel module
#  Rode com:  sudo bash scripts/boost-miner.sh
# ============================================================
set -e

echo "=== 1/4 Carregando o módulo MSR no HOST ==="
# XMRig precisa do device /dev/cpu/N/msr. Garantir que o kernel module 'msr'
# esteja carregado (alguns sistemas não carregam na boot).
modprobe msr 2>&1 || echo "modprobe msr falhou (pode já estar)"
lsmod | grep '^msr' || echo "módulo msr ainda ausente"
ls -la /dev/cpu/0/msr 2>&1 | awk '{print "  device:", $1, $NF}'

echo "=== 2/4 Ativar HugePages (2200 x 2MB = 4.4GB - cobre 1168 do RandomX) ==="
echo 2200 > /proc/sys/vm/nr_hugepages
NEW=$(cat /proc/sys/vm/nr_hugepages)
echo "  nr_hugepages agora: $NEW"
grep -E 'HugePages_(Total|Free)' /proc/meminfo

echo "=== 3/4 Garantir acesso root no container (devices + ulimits já no compose) ==="
echo "  (compose já tem: user:'0:0', devices /dev/cpu/*/msr, memlock:-1)"

echo "=== 4/4 Recompor o container ==="
cd /home/lissandro/monero-docker-mining
docker compose up -d --force-recreate xmrig 2>&1 | tail -3

echo
echo "=== Verificação ==="
docker logs xmrig 2>&1 | grep -iE 'huge pages|msr|randomx' | head -10
echo
echo "Esperado: 'huge pages 100%' e SEM 'FAILED TO APPLY MSR MOD'"
echo "Se 'huge pages' ainda < 100%: aumentar /proc/sys/vm/nr_hugepages até cobrir."
echo "Se MSR ainda falha: rodar manualmente no host >> docker exec -u root xmrig modprobe msr (não funciona) — ver próxima linha de suporte."