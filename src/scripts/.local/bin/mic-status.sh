#!/usr/bin/env bash
# i3dots · estado del micrófono por defecto (Pulse/PipeWire) para Polybar.
set -euo pipefail
have() { command -v "$1" >/dev/null 2>&1; }
action="${1:-status}"
if ! have pactl; then echo " 󰍭 "; exit 0; fi
default_source() { pactl get-default-source 2>/dev/null || echo "@DEFAULT_SOURCE@"; }
is_muted() { pactl get-source-mute "$(default_source)" 2>/dev/null | grep -qi 'yes'; }
volume() { pactl get-source-volume "$(default_source)" 2>/dev/null | awk '/Volume:/{print $5; exit}' | tr -d '%'; }
case "$action" in
  status)
    if is_muted; then echo " 󰍭 "
    else
      v="$(volume || true)"
      if [[ -n "${v:-}" ]]; then echo " 󰍬 ${v}% "; else echo " 󰍬 "; fi
    fi
    ;;
  toggle) pactl set-source-mute "$(default_source)" toggle >/dev/null 2>&1 || true ;;
  *) echo "Uso: ${0##*/} {status|toggle}" >&2; exit 1 ;;
esac
