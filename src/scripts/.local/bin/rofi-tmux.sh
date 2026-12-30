#!/usr/bin/env bash
# i3dots · selector de sesiones tmux (rofi).
set -euo pipefail

need() { command -v "$1" >/dev/null 2>&1 || { echo "Falta: $1" >&2; exit 1; }; }
need rofi
need tmux

term="${TERMINAL:-kitty}"
sessions="$(tmux list-sessions -F '#{session_name}	#{session_windows} ventanas	#{?session_attached,adjunta,libre}' 2>/dev/null || true)"

build_menu() {
  if [[ -n "$sessions" ]]; then
    while IFS= read -r line; do
      [[ -n "$line" ]] || continue
      printf '%s\0icon\x1f%s\n' "$line" "utilities-terminal"
    done <<< "$sessions"
  fi
  printf '%s\0icon\x1f%s\n' "__new__	+ Nueva sesión" "list-add"
}

choice="$(build_menu | rofi -dmenu -i -show-icons -p ' 󰆍 tmux ' -display-columns 2 -display-column-separator $'\t' -theme-str 'element-icon { size: 24px; }' | cut -f1)"
[[ -n "$choice" ]] || exit 0

if [[ "$choice" == "__new__" ]]; then
  name="$(printf '' | rofi -dmenu -p 'nombre sesión tmux' || true)"
  [[ -n "$name" ]] || name="main"
  exec "$term" -e tmux new-session -A -s "$name"
else
  exec "$term" -e tmux attach-session -t "$choice"
fi
