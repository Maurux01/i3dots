#!/usr/bin/env bash
# i3dots · modo foco/presentación: pausa notificaciones y (opcional) desactiva autolock.
set -euo pipefail

state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/i3dots"
state_file="$state_dir/focus-mode"
mkdir -p -- "$state_dir"

notify() {
  if command -v notify-send >/dev/null 2>&1; then command notify-send "$@" 2>/dev/null || true
  elif command -v dunstify >/dev/null 2>&1; then command dunstify "$@" 2>/dev/null || true
  fi
}

if [[ -f "$state_file" ]]; then
  rm -f -- "$state_file"
  command -v dunstctl >/dev/null 2>&1 && dunstctl set-paused false || true
  # Reactiva xss-lock si existe (solo si estaba en sesión); no lo forzamos.
  notify -u low "Modo foco" "Desactivado (notificaciones activas)"
else
  printf 'on\n' > "$state_file"
  command -v dunstctl >/dev/null 2>&1 && dunstctl set-paused true || true
  notify -u low "Modo foco" "Activado (notificaciones pausadas)"
fi
