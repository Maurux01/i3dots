#!/usr/bin/env bash

notify() {
  if command -v notify-send >/dev/null 2>&1; then
    command notify-send "$@" 2>/dev/null || true
  elif command -v dunstify >/dev/null 2>&1; then
    command dunstify "$@" 2>/dev/null || true
  fi
}
# i3dots · historial del portapapeles (cliphist + rofi, X11).
#   Enter              → restaura la entrada al portapapeles
#   Alt+d              → elimina la entrada seleccionada
#   Alt+Shift+d        → borra todo el historial
set -uo pipefail

for dependency in cliphist rofi xclip; do
  if ! command -v "$dependency" >/dev/null 2>&1; then
    notify -u low "Portapapeles" "Falta instalar: $dependency" 2>/dev/null || true
    exit 1
  fi
done

tmp="$(mktemp)"
trap 'rm -f -- "$tmp"' EXIT

cliphist list \
  | rofi -dmenu -i -p '  clip ' \
      -display-columns 2 \
      -display-column-separator '\t' \
      -kb-custom-1 'Alt+d' \
      -kb-custom-2 'Alt+Shift+d' \
      > "$tmp"
rc=$?

# 0 = Enter, 10 = Alt+d (borrar entrada), 11 = Alt+Shift+d (vaciar).
(( rc == 0 || rc == 10 || rc == 11 )) || exit 0
selected="$(cat -- "$tmp")"

if (( rc == 11 )); then
  cliphist wipe
  notify -u low "Portapapeles" "Historial borrado" 2>/dev/null || true
  exit 0
fi

[[ -n "$selected" ]] || exit 0

if (( rc == 10 )); then
  printf '%s\n' "$selected" | cliphist delete
  notify -u low "Portapapeles" "Entrada eliminada" 2>/dev/null || true
  exit 0
fi

printf '%s\n' "$selected" | cliphist decode | xclip -selection clipboard
notify -u low "Portapapeles" "Restaurado al portapapeles" 2>/dev/null || true
