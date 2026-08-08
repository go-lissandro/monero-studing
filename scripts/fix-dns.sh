#!/bin/bash
# ============================================================
#  Fix DNS — troca o DNS da conexão ATIVA para 1.1.1.1 / 8.8.8.8
#  Portátil: detecta a conexão Wi-Fi/cabeada em uso automaticamente.
#  Reverte com:  nmcli con modify "<CONN>" ipv4.ignore-auto-dns no ipv4.dns ""
# ============================================================
set -e

# Detecta a conexão ativa (a que tem um IP válido), excluindo docker/vm
CONN="$(nmcli -t -f NAME,DEVICE con show --active 2>/dev/null \
        | grep -E 'wifi|ethernet|wlp|enp' \
        | head -1 | cut -d: -f1)"
if [ -z "$CONN" ]; then
    echo "ERRO: não encontrei conexão ativa Wi-Fi/cabeada." >&2
    echo "Use manualmente:  nmcli con modify \"<NOME>\" ipv4.ignore-auto-dns yes ipv4.dns \"1.1.1.1 8.8.8.8\"" >&2
    exit 1
fi

DNS="1.1.1.1 8.8.8.8"
echo "== Aplicando DNS público na conexão ativa: '${CONN}' =="
nmcli con modify "${CONN}" ipv4.ignore-auto-dns yes ipv4.dns "${DNS}"
echo "== Recarregando conexão =="
nmcli con up "${CONN}"

echo
echo "== Verificação: supportxmr.com deve resolver =="
dig +time=5 +tries=1 supportxmr.com A | grep -E 'status:|SERVER:' || true

echo
echo "== Dashboard do pool =="
echo "   https://supportxmr.com/#/dashboard/881k4F19vXjgtUTrbdKG22LqddKgcSAsgSibZz62K1DWHgrRwPWm1vYa3jJuRgy6HX3eRyovd4jhbed2W9dpqKAA1Ssqzef"
echo
echo "Para REVERTER:  nmcli con modify \"${CONN}\" ipv4.ignore-auto-dns no ipv4.dns \"\""