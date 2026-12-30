#!/usr/bin/env bash
# Menú de energía con rofi.
set -euo pipefail

options=(
  "Bloquear"
  "Cerrar sesión"
  "Suspender"
  "Hibernar"
  "Reiniciar"
  "Apagar"
  "Modo café (toggle)"
  "Night light (toggle)"
)

choice="$(printf '%s\n' "${options[@]}" | rofi -dmenu -i -p ' 󰐥 power ')"
[[ -n "$choice" ]] || exit 0

case "$choice" in
  "Bloquear")            "$HOME/.local/bin/lock.sh" ;;
  "Cerrar sesión")       i3-msg exit ;;
  "Suspender")           systemctl suspend ;;
  "Hibernar")            systemctl hibernate ;;
  "Reiniciar")           systemctl reboot ;;
  "Apagar")              systemctl poweroff ;;
  "Modo café (toggle)")  "$HOME/.local/bin/caffeine-toggle.sh" ;;
  "Night light (toggle)") "$HOME/.local/bin/nightlight-toggle.sh" ;;
  *) exit 1 ;;
esac
