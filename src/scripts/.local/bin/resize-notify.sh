#!/usr/bin/env bash
# i3dots · notificación del modo resize de i3.
set -euo pipefail

state="${1:-}"

case "$state" in
  on)
    msg="Modo resize: <span foreground='#a6e3a1'><b>ACTIVO</b></span> (flechas para ajustar / Enter o Esc para salir)"
    ;;
  off)
    msg="Modo resize: <span foreground='#f38ba8'><b>DESACTIVADO</b></span>"
    ;;
  *)
    exit 0
    ;;
esac

if command -v notify-send >/dev/null 2>&1; then
  notify-send -u low -a i3 "i3" "$msg" 2>/dev/null || true
elif command -v dunstify >/dev/null 2>&1; then
  dunstify -u low -a i3 "i3" "$msg" 2>/dev/null || true
fi
