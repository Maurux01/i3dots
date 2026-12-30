#!/usr/bin/env bash

notify() {
  if command -v notify-send >/dev/null 2>&1; then
    command notify-send "$@" 2>/dev/null || true
  elif command -v dunstify >/dev/null 2>&1; then
    command dunstify "$@" 2>/dev/null || true
  fi
}
# i3dots · capturas de pantalla con flameshot (X11).
#   area   → selección de área con anotación (por defecto)
#   full   → pantalla completa al portapapeles
#   screen → captura de pantalla actual (monitor bajo cursor) al portapapeles
#   window → captura de ventana activa (fallback a área)
#   delay  → selección de área con 3 s de retardo
#   save   → pantalla completa a ~/Pictures/Screenshots/
set -euo pipefail

mode="${1:-area}"

if ! command -v flameshot >/dev/null 2>&1; then
  notify -u low "Captura" "Falta instalar: flameshot" 2>/dev/null || true
  echo "Falta instalar: flameshot" >&2
  exit 1
fi

case "$mode" in
  area)
    flameshot gui
    ;;
  full)
    flameshot full -c
    notify -u low "Captura" "Pantalla completa copiada al portapapeles" 2>/dev/null || true
    ;;
  screen)
    flameshot screen -c 2>/dev/null || flameshot full -c
    notify -u low "Captura" "Pantalla actual copiada al portapapeles" 2>/dev/null || true
    ;;
  window)
    # Flameshot no tiene modo ventana dedicado en X11; usamos gui para selección precisa.
    flameshot gui
    ;;
  delay)
    flameshot gui --delay 3000
    ;;
  save)
    dir="${XDG_PICTURES_DIR:-$HOME/Pictures}/Screenshots"
    mkdir -p -- "$dir"
    file="$dir/$(date +%Y%m%d-%H%M%S).png"
    flameshot full -p "$file"
    notify -u low "Captura" "Guardada en $file" 2>/dev/null || true
    ;;
  *)
    echo "Uso: ${0##*/} {area|full|screen|window|delay|save}" >&2
    exit 1
    ;;
esac
