#!/usr/bin/env bash
# i3dots · estado de red unificado (wifi/ethernet/vpn) para Polybar.
set -euo pipefail
have() { command -v "$1" >/dev/null 2>&1; }
if ! have nmcli; then exit 0; fi

# VPN activa (si hay)
vpn="$(nmcli -t -f TYPE,STATE,NAME connection show --active 2>/dev/null | awk -F: '$1=="vpn" && $2=="activated" {print $3; exit}')"
vpn_tag=""
if [[ -n "$vpn" ]]; then
  if ((${#vpn} > 8)); then vpn="${vpn:0:7}…"; fi
  vpn_tag=" 󰌾"
fi

# Conexión principal
dev_line="$(nmcli -t -f DEVICE,TYPE,STATE,CONNECTION device status 2>/dev/null | awk -F: '$3=="connected" && ($2=="wifi" || $2=="ethernet") {print; exit}')"
if [[ -z "$dev_line" ]]; then
  # gris (surface2) cuando no hay conexión
  echo "%{F#585b70} 󰤮 off %{F-}"
  exit 0
fi

type="$(printf '%s' "$dev_line" | cut -d: -f2)"
name="$(printf '%s' "$dev_line" | cut -d: -f4-)"
if ((${#name} > 14)); then name="${name:0:13}…"; fi

if [[ "$type" == "wifi" ]]; then
  signal="$(nmcli -t -f IN-USE,SIGNAL device wifi list 2>/dev/null | awk -F: '$1=="*"{print $2; exit}')"
  icon="󰤨"
  case "${signal:-}" in
    '' ) icon="󰤨" ;;
    [0-9]|1[0-9]|2[0-4]) icon="󰤯" ;;
    2[5-9]|3[0-9]|4[0-9]) icon="󰤟" ;;
    5[0-9]|6[0-9]) icon="󰤢" ;;
    7[0-9]|8[0-9]) icon="󰤥" ;;
    *) icon="󰤨" ;;
  esac
  echo " ${icon} ${name}${vpn_tag} "
else
  echo " 󰈁 ${name}${vpn_tag} "
fi
