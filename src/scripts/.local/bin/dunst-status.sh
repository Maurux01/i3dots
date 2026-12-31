#!/usr/bin/env bash
# i3dots · indicador DND/notificaciones para Polybar.
set -euo pipefail
have() { command -v "$1" >/dev/null 2>&1; }
if ! have dunstctl; then echo " 󰂚 "; exit 0; fi
if [[ "$(dunstctl is-paused 2>/dev/null || echo false)" == "true" ]]; then
  echo " 󰂛 DND "
else
  echo " 󰂚 "
fi
