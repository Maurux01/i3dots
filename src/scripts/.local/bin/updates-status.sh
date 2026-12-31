#!/usr/bin/env bash
# i3dots · paquetes pendientes (Debian/apt) para Polybar.
set -euo pipefail
have() { command -v "$1" >/dev/null 2>&1; }
count=0
if have apt-get; then
  count=$(apt-get -s -o Debug::NoLocking=1 upgrade 2>/dev/null | awk '/^Inst /{c++} END{print c+0}')
elif have checkupdates; then
  count=$(checkupdates 2>/dev/null | wc -l | tr -d ' ')
fi
count="${count:-0}"
if [[ "$count" =~ ^[0-9]+$ ]] && (( count > 0 )); then
  echo " 󰏔 ${count} "
else
  echo " 󰏔 0 "
fi
