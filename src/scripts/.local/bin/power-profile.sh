#!/usr/bin/env bash
# i3dots · selector/toggle de perfil de energía.
set -euo pipefail

notify() {
  if command -v notify-send >/dev/null 2>&1; then command notify-send "$@" 2>/dev/null || true
  elif command -v dunstify >/dev/null 2>&1; then command dunstify "$@" 2>/dev/null || true
  fi
}

if command -v powerprofilesctl >/dev/null 2>&1; then
  current="$(powerprofilesctl get 2>/dev/null || echo unknown)"
  choice="$(printf '%s\0icon\x1f%s\n' \
    "performance" "speedometer" \
    "balanced" "emblem-default" \
    "power-saver" "battery-low" \
    | rofi -dmenu -i -show-icons -p " 󱐋 energía (${current}) " -theme-str 'element-icon { size: 24px; }')"
  [[ -n "$choice" ]] || exit 0
  powerprofilesctl set "$choice" && notify -u low "Perfil de energía" "$choice"
  exit 0
fi

# Fallback simple: mostrar estado
if [[ -d /sys/firmware/acpi/platform_profile ]]; then
  current="$(cat /sys/firmware/acpi/platform_profile 2>/dev/null || echo unknown)"
  notify -u low "Perfil de energía" "Actual: $current (instala power-profiles-daemon para cambiar)"
else
  notify -u low "Perfil de energía" "powerprofilesctl no disponible"
fi
