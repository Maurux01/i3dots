#!/usr/bin/env bash
# i3dots · aviso de batería baja (X11, sin dependencias extra).
set -uo pipefail

notify() {
  if command -v notify-send >/dev/null 2>&1; then command notify-send "$@" 2>/dev/null || true
  elif command -v dunstify >/dev/null 2>&1; then command dunstify "$@" 2>/dev/null || true
  fi
}

# Evita duplicados
state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/i3dots"
pidfile="$state_dir/battery-notify.pid"
mkdir -p -- "$state_dir"
if [[ -f "$pidfile" ]]; then
  old_pid="$(cat -- "$pidfile" 2>/dev/null || true)"
  if [[ -n "$old_pid" && "$old_pid" != "$$" ]] && kill -0 "$old_pid" 2>/dev/null; then
    cmd="$(tr '\0' ' ' < "/proc/$old_pid/cmdline" 2>/dev/null || true)"
    [[ "$cmd" == *battery-notify.sh* ]] && kill "$old_pid" 2>/dev/null || true
  fi
fi
printf '%s\n' "$$" > "$pidfile"
trap 'rm -f -- "$pidfile"' EXIT INT TERM

last_level=""
while true; do
  bat_path=""
  for p in /sys/class/power_supply/BAT*; do [[ -d "$p" ]] && bat_path="$p" && break; done
  if [[ -z "$bat_path" ]]; then
    sleep 120; continue
  fi
  cap="$(cat "$bat_path/capacity" 2>/dev/null || echo 100)"
  status="$(cat "$bat_path/status" 2>/dev/null || echo Unknown)"
  if [[ "$status" != "Charging" && "$status" != "Full" ]]; then
    if (( cap <= 10 )) && [[ "$last_level" != "critical" ]]; then
      notify -u critical "Batería crítica" "Queda ${cap}%."
      last_level="critical"
    elif (( cap <= 20 )) && [[ "$last_level" != "low" && "$last_level" != "critical" ]]; then
      notify -u normal "Batería baja" "Queda ${cap}%."
      last_level="low"
    fi
  else
    last_level=""
  fi
  sleep 120
done
