#!/usr/bin/env bash
# i3dots · terminal scratchpad (dropdown) usando marca i3.
set -euo pipefail

mark="spterm"
term="${TERMINAL:-kitty}"

# Si ya existe la ventana marcada, toggle.
if i3-msg -t get_marks 2>/dev/null | grep -q "\"$mark\""; then
  i3-msg "[con_mark=\"$mark\"] scratchpad show, resize set 1200 720, move position center" >/dev/null
  exit 0
fi

# Lanza kitty y marca la ventana nueva por título único.
title="i3dots-scratchpad-term"
"$term" --title "$title" &
sleep 0.25
i3-msg "[title=\"^${title}$\"] mark --add $mark, move scratchpad, scratchpad show, resize set 1200 720, move position center" >/dev/null
