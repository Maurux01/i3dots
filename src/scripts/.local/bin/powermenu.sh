#!/usr/bin/env bash
# Menú de energía con rofi (con iconos).
set -euo pipefail

entries=(
  "Bloquear|system-lock-screen"
  "Cerrar sesión|system-log-out"
  "Suspender|system-suspend"
  "Hibernar|system-hibernate"
  "Reiniciar|system-reboot"
  "Apagar|system-shutdown"
  "Modo café (toggle)|caffeine"
  "Night light (toggle)|weather-clear-night"
)

menu() {
  local label icon
  for entry in "${entries[@]}"; do
    label="${entry%%|*}"
    icon="${entry##*|}"
    printf '%s\0icon\x1f%s\n' "$label" "$icon"
  done
}

choice="$(menu | rofi -dmenu -i -show-icons -p ' 󰐥 power ' -theme-str 'element-icon { size: 28px; } listview { lines: 8; }')"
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
