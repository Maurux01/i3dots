#!/usr/bin/env bash
# i3dots · selector rápido de salida/entrada de audio (PipeWire/Pulse).
set -euo pipefail

need() { command -v "$1" >/dev/null 2>&1 || { echo "Falta: $1" >&2; exit 1; }; }
need rofi
need pactl

notify() {
  if command -v notify-send >/dev/null 2>&1; then command notify-send "$@" 2>/dev/null || true
  elif command -v dunstify >/dev/null 2>&1; then command dunstify "$@" 2>/dev/null || true
  fi
}

mode="${1:-menu}"
if [[ "$mode" == "menu" ]]; then
  choice="$(printf '%s\0icon\x1f%s\n' "Salida (sink)" "audio-speakers" "Entrada (micrófono)" "audio-input-microphone" \
    | rofi -dmenu -i -show-icons -p ' 󰕾 audio ' -theme-str 'element-icon { size: 24px; }')"
  case "$choice" in
    "Salida (sink)") mode="sink" ;;
    "Entrada (micrófono)") mode="source" ;;
    *) exit 0 ;;
  esac
fi

case "$mode" in
  sink)
    default="$(pactl get-default-sink 2>/dev/null || true)"
    choice="$(pactl -f json list short sinks 2>/dev/null | python3 -c '
import sys,json
try: items=json.load(sys.stdin)
except: items=[]
for i in items:
    name=i.get("name","")
    desc=i.get("description",name)
    print(f"{name}\t{desc}")
' 2>/dev/null || pactl list short sinks | awk '{print $2"\t"$2}')"
    [[ -n "$choice" ]] || exit 0
    picked="$(printf '%s\n' "$choice" | while IFS=$'\t' read -r name desc; do
      mark=" "; [[ "$name" == "$default" ]] && mark="*"
      printf '%s %s\t%s\0icon\x1f%s\n' "$mark" "$desc" "$name" "audio-speakers"
    done | rofi -dmenu -i -show-icons -p ' 󰕾 salida ' -display-columns 2 -display-column-separator $'\t' | cut -f2)"
    [[ -n "$picked" ]] || exit 0
    pactl set-default-sink "$picked"
    notify -u low "Audio" "Salida: $picked"
    ;;
  source)
    default="$(pactl get-default-source 2>/dev/null || true)"
    choice="$(pactl -f json list short sources 2>/dev/null | python3 -c '
import sys,json
try: items=json.load(sys.stdin)
except: items=[]
for i in items:
    name=i.get("name","")
    desc=i.get("description",name)
    if "monitor" in name: continue
    print(f"{name}\t{desc}")
' 2>/dev/null || pactl list short sources | awk '$2 !~ /monitor/ {print $2"\t"$2}')"
    [[ -n "$choice" ]] || exit 0
    picked="$(printf '%s\n' "$choice" | while IFS=$'\t' read -r name desc; do
      mark=" "; [[ "$name" == "$default" ]] && mark="*"
      printf '%s %s\t%s\0icon\x1f%s\n' "$mark" "$desc" "$name" "audio-input-microphone"
    done | rofi -dmenu -i -show-icons -p ' 󰍬 mic ' -display-columns 2 -display-column-separator $'\t' | cut -f2)"
    [[ -n "$picked" ]] || exit 0
    pactl set-default-source "$picked"
    notify -u low "Audio" "Entrada: $picked"
    ;;
esac
