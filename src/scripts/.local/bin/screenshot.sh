#!/usr/bin/env bash
# i3dots · capturas de pantalla con flameshot (X11).
#   area  → selección de área con anotación (por defecto)
#   full  → pantalla completa al portapapeles (se guarda en el historial)
#   delay → selección de área con 3 s de retardo
#   save  → pantalla completa a ~/Pictures/Screenshots/
set -euo pipefail

mode="${1:-area}"

if ! command -v flameshot >/dev/null 2>&1; then
  notify-send -u low "Captura" "Falta instalar: flameshot" 2>/dev/null || true
  echo "Falta instalar: flameshot" >&2
  exit 1
fi

case "$mode" in
  area)
    flameshot gui
    ;;
  full)
    flameshot full -c
    notify-send -u low "Captura" "Pantalla completa copiada al portapapeles" 2>/dev/null || true
    ;;
  delay)
    flameshot gui --delay 3000
    ;;
  save)
    dir="${XDG_PICTURES_DIR:-$HOME/Pictures}/Screenshots"
    mkdir -p -- "$dir"
    file="$dir/$(date +%Y%m%d-%H%M%S).png"
    flameshot full -p "$file"
    notify-send -u low "Captura" "Guardada en $file" 2>/dev/null || true
    ;;
  *)
    echo "Uso: ${0##*/} {area|full|delay|save}" >&2
    exit 1
    ;;
esac
