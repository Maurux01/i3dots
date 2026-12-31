#!/usr/bin/env bash
# i3dots · canción actual (playerctl) para Polybar.
set -euo pipefail
have() { command -v "$1" >/dev/null 2>&1; }
maxlen=38
if ! have playerctl; then exit 0; fi
status="$(playerctl status 2>/dev/null || true)"
case "$status" in
  Playing|Paused) ;;
  *) exit 0 ;;
esac
artist="$(playerctl metadata artist 2>/dev/null || true)"
title="$(playerctl metadata title 2>/dev/null || true)"
if [[ -n "$artist" && -n "$title" ]]; then text="$artist - $title"
elif [[ -n "$title" ]]; then text="$title"
else text="$(playerctl metadata --format '{{playerName}}' 2>/dev/null || true)"; fi
text="${text//$'\n'/ }"
if ((${#text} > maxlen)); then text="${text:0:maxlen-1}…"; fi
icon="󰐊"
[[ "$status" == "Paused" ]] && icon="󰏤"
printf ' %s %s \n' "$icon" "$text"
