#!/usr/bin/env bash
# Lanza polybar en cada monitor conectado (evita duplicados en reload).
# En pantallas pequeñas (laptop) muestra módulos esenciales; en monitores
# más grandes muestra todos.
set -euo pipefail

pkill -x polybar 2>/dev/null || true
while pgrep -x polybar >/dev/null 2>&1; do
  sleep 0.1
done

LOG="${XDG_CACHE_HOME:-$HOME/.cache}/polybar.log"
mkdir -p -- "$(dirname -- "$LOG")"

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

export POLYBAR_OS_ICON
# Permite override manual: POLYBAR_OS_ICON="" ~/.config/polybar/launch.sh
if [[ -z "${POLYBAR_OS_ICON:-}" ]]; then
  if [[ -x "$SCRIPT_DIR/os-icon.sh" ]]; then
    POLYBAR_OS_ICON="$("$SCRIPT_DIR/os-icon.sh")"
  elif [[ -x "${XDG_CONFIG_HOME:-$HOME/.config}/polybar/os-icon.sh" ]]; then
    POLYBAR_OS_ICON="$("${XDG_CONFIG_HOME:-$HOME/.config}/polybar/os-icon.sh")"
  else
    POLYBAR_OS_ICON=""
  fi
fi

monitor_width() {
  local mon="$1" line width
  line="$(xrandr --query 2>/dev/null | awk -v m="$mon" '$1==m {print; exit}')"
  width="$(printf '%s\n' "$line" | grep -oE '[0-9]+x[0-9]+\+[0-9]+\+[0-9]+' | head -1 | cut -d'x' -f1 || true)"
  printf '%s\n' "${width:-0}"
}

is_small_screen() {
  local mon="$1" width
  # Laptop/interna: compacta. También por ancho como respaldo.
  case "$mon" in
    eDP*|LVDS*|DSI*) return 0 ;;
  esac
  width="$(monitor_width "$mon")"
  [[ "$width" =~ ^[0-9]+$ ]] && (( width > 0 && width < 1600 ))
}

modules_for_monitor() {
  local mon="$1" primary="$2" modules
  if is_small_screen "$mon"; then
    # Esenciales para pantalla chica (+ perfil de energía y actualizaciones).
    modules="net mic xkeyboard pulseaudio updates powerprofile dnd battery"
  else
    # Monitor grande: todos los módulos.
    modules="net bluetooth mic xkeyboard backlight pulseaudio cpu temperature memory filesystem updates powerprofile dnd battery"
  fi
  # El systray solo puede vivir en una barra para evitar duplicados/conflictos.
  if [[ "$mon" == "$primary" ]]; then
    modules="$modules systray"
  fi
  printf '%s\n' "$modules"
}

modules_left_for_monitor() {
  local mon="$1"
  if is_small_screen "$mon"; then
    printf '%s\n' "menu xworkspaces"
  else
    printf '%s\n' "menu xworkspaces nowplaying"
  fi
}

mapfile -t monitors < <(xrandr --query 2>/dev/null | awk '/ connected/{print $1}')
if [[ ${#monitors[@]} -eq 0 ]]; then
  printf 'polybar: no hay monitores conectados; usando detección automática\n' >>"$LOG"
  POLYBAR_MODULES_LEFT="menu xworkspaces" POLYBAR_MODULES_RIGHT="net mic xkeyboard pulseaudio updates powerprofile dnd battery systray" polybar main >>"$LOG" 2>&1 &
  disown
  exit 0
fi

primary=$(xrandr --query 2>/dev/null | awk '/ connected primary/{print $1; exit}')
[[ -n "$primary" ]] || primary="${monitors[0]}"

for m in "${monitors[@]}"; do
  modules_left="$(modules_left_for_monitor "$m")"
  modules_right="$(modules_for_monitor "$m" "$primary")"
  MONITOR="$m" POLYBAR_MODULES_LEFT="$modules_left" POLYBAR_MODULES_RIGHT="$modules_right" polybar main >>"$LOG" 2>&1 &
  disown
done
