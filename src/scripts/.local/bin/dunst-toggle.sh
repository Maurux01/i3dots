#!/usr/bin/env bash
# i3dots · controla dunst (cerrar, historial, pausar).
set -euo pipefail

action="${1:-toggle-pause}"

if ! command -v dunstctl >/dev/null 2>&1; then
  echo "Falta dunstctl (paquete dunst)" >&2
  exit 1
fi

notify() {
  if command -v notify-send >/dev/null 2>&1; then command notify-send "$@" 2>/dev/null || true
  elif command -v dunstify >/dev/null 2>&1; then command dunstify "$@" 2>/dev/null || true
  fi
}

case "$action" in
  close)        dunstctl close ;;
  close-all)    dunstctl close-all ;;
  history)      dunstctl history-pop ;;
  toggle-pause)
    dunstctl set-paused toggle
    if [[ "$(dunstctl is-paused)" == "true" ]]; then
      notify -u low "Notificaciones" "Pausadas (no molestar)"
    else
      notify -u low "Notificaciones" "Activadas"
    fi
    ;;
  *)
    echo "Uso: ${0##*/} {close|close-all|history|toggle-pause}" >&2
    exit 1 ;;
esac
