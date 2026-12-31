#!/usr/bin/env bash

notify() {
  if command -v notify-send >/dev/null 2>&1; then
    command notify-send "$@" 2>/dev/null || true
  elif command -v dunstify >/dev/null 2>&1; then
    command dunstify "$@" 2>/dev/null || true
  fi
}
# i3dots · capturas de pantalla con flameshot (X11).
# Por defecto copia al portapapeles y guarda archivo en ~/Pictures/Screenshots/.
#   area   → selección de área con anotación (por defecto)
#   full   → pantalla completa
#   screen → pantalla actual
#   delay  → selección de área con 3 s de retardo
#   save   → solo guardar pantalla completa (compat)
set -euo pipefail

mode="${1:-area}"

if ! command -v flameshot >/dev/null 2>&1; then
  notify -u low "Captura" "Falta instalar: flameshot" 2>/dev/null || true
  echo "Falta instalar: flameshot" >&2
  exit 1
fi

dir="${XDG_PICTURES_DIR:-$HOME/Pictures}/Screenshots"
mkdir -p -- "$dir"
file="$dir/$(date +%Y%m%d-%H%M%S).png"

case "$mode" in
  area)
    flameshot gui -c -p "$file" || true
    [[ -s "$file" ]] && notify -u low "Captura" "Copiada y guardada: $file" 2>/dev/null || true ;;
  full)
    flameshot full -c -p "$file"
    notify -u low "Captura" "Copiada y guardada: $file" 2>/dev/null || true ;;
  screen)
    flameshot screen -c -p "$file" 2>/dev/null || flameshot full -c -p "$file"
    notify -u low "Captura" "Copiada y guardada: $file" 2>/dev/null || true ;;
  window)
    flameshot gui -c -p "$file" || true
    [[ -s "$file" ]] && notify -u low "Captura" "Copiada y guardada: $file" 2>/dev/null || true ;;
  delay)
    flameshot gui -d 3000 -c -p "$file" || true
    [[ -s "$file" ]] && notify -u low "Captura" "Copiada y guardada: $file" 2>/dev/null || true ;;
  save)
    flameshot full -p "$file"
    notify -u low "Captura" "Guardada: $file" 2>/dev/null || true ;;
  *)
    echo "Uso: ${0##*/} {area|full|screen|window|delay|save}" >&2
    exit 1 ;;
esac
