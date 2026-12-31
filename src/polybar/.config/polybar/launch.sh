#!/usr/bin/env bash
# Lanza polybar en cada monitor conectado (evita duplicados en reload).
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

mapfile -t monitors < <(xrandr --query 2>/dev/null | awk '/ connected/{print $1}')
if [[ ${#monitors[@]} -eq 0 ]]; then
  printf 'polybar: no hay monitores conectados; usando detección automática\n' >>"$LOG"
  POLYBAR_MODULES_RIGHT="vpn network network-wired bluetooth mic xkeyboard backlight pulseaudio cpu temperature memory filesystem updates powerprofile dnd battery systray" polybar main >>"$LOG" 2>&1 &
  disown
  exit 0
fi

primary=$(xrandr --query 2>/dev/null | awk '/ connected primary/{print $1; exit}')
[[ -n "$primary" ]] || primary="${monitors[0]}"

for m in "${monitors[@]}"; do
  modules_right="vpn network network-wired bluetooth mic xkeyboard backlight pulseaudio cpu temperature memory filesystem updates powerprofile dnd battery"
  # El systray solo puede vivir en una barra para evitar duplicados/conflictos.
  if [[ "$m" == "$primary" ]]; then
    modules_right="vpn network network-wired bluetooth mic xkeyboard backlight pulseaudio cpu temperature memory filesystem updates powerprofile dnd battery systray"
  fi
  MONITOR="$m" POLYBAR_MODULES_RIGHT="$modules_right" polybar main >>"$LOG" 2>&1 &
  disown
done
