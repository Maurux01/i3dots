#!/usr/bin/env bash
# i3dots · estado Bluetooth para Polybar.
set -euo pipefail
have() { command -v "$1" >/dev/null 2>&1; }
if ! have bluetoothctl; then exit 0; fi
powered="no"
if bluetoothctl show 2>/dev/null | grep -qi 'Powered: yes'; then powered="yes"; fi
if [[ "$powered" != "yes" ]]; then echo " 󰂲 "; exit 0; fi
connected="$(bluetoothctl devices Connected 2>/dev/null | wc -l | tr -d ' ' || echo 0)"
if [[ "${connected:-0}" =~ ^[0-9]+$ ]] && (( connected > 0 )); then
  echo " 󰂱 ${connected} "
else
  echo " 󰂯 "
fi
