#!/usr/bin/env bash
# i3dots · indicador VPN/proxy (NetworkManager) para Polybar.
set -euo pipefail
have() { command -v "$1" >/dev/null 2>&1; }
if ! have nmcli; then exit 0; fi
vpn="$(nmcli -t -f TYPE,STATE,NAME connection show --active 2>/dev/null | awk -F: '$1=="vpn" && $2=="activated" {print $3; exit}')"
if [[ -n "$vpn" ]]; then
  if ((${#vpn} > 12)); then vpn="${vpn:0:11}…"; fi
  echo " 󰌾 ${vpn} "
  exit 0
fi
if [[ -n "${http_proxy:-}${https_proxy:-}${ALL_PROXY:-}" ]]; then
  echo " 󰌾 proxy "
  exit 0
fi
# Sin VPN: no mostrar nada.
exit 0
