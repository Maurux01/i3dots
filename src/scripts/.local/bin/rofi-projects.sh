#!/usr/bin/env bash
# i3dots · abre un proyecto git en kitty (flujo coder rápido).
set -euo pipefail

notify() {
  if command -v notify-send >/dev/null 2>&1; then command notify-send "$@" 2>/dev/null || true
  elif command -v dunstify >/dev/null 2>&1; then command dunstify "$@" 2>/dev/null || true
  fi
}

need() { command -v "$1" >/dev/null 2>&1 || { echo "Falta: $1" >&2; exit 1; }; }
need rofi

roots=(
  "$HOME/Documentos"
  "$HOME/Documents"
  "$HOME/Projects"
  "$HOME/projects"
  "$HOME/dev"
  "$HOME/work"
  "$HOME/src"
)

tmp="$(mktemp)"
trap 'rm -f -- "$tmp"' EXIT

find_repos() {
  local root
  for root in "${roots[@]}"; do
    [[ -d "$root" ]] || continue
    if command -v fd >/dev/null 2>&1; then
      fd -H -t d '^\.git$' "$root" --max-depth 5 2>/dev/null | sed 's|/\.git/$||; s|/\.git$||'
    elif command -v fdfind >/dev/null 2>&1; then
      fdfind -H -t d '^\.git$' "$root" --max-depth 5 2>/dev/null | sed 's|/\.git/$||; s|/\.git$||'
    else
      find "$root" -maxdepth 5 -type d -name .git 2>/dev/null | sed 's|/\.git$||'
    fi
  done
}

find_repos | awk '!seen[$0]++' | sort > "$tmp"

if [[ ! -s "$tmp" ]]; then
  notify -u low "Proyectos" "No encontré repos git en ~/Documentos, ~/Projects, ~/dev..."
  exit 0
fi

# Muestra nombre y ruta corta.
choice="$(awk -v home="$HOME" '{
  p=$0; display=p; gsub("^"home"/", "~/", display);
  n=split(p,a,"/"); name=a[n];
  printf "%s\t%s\n", name, display
}' "$tmp" | rofi -dmenu -i -p ' 󰅨 proyecto ' -display-columns 2 -display-column-separator $'\t' | cut -f2)"

[[ -n "$choice" ]] || exit 0
choice="${choice/#\~/$HOME}"
[[ -d "$choice" ]] || exit 1

term="${TERMINAL:-kitty}"
if command -v "$term" >/dev/null 2>&1; then
  exec "$term" --directory "$choice"
fi
# Fallback genérico
if command -v kitty >/dev/null 2>&1; then
  exec kitty --directory "$choice"
elif command -v x-terminal-emulator >/dev/null 2>&1; then
  exec x-terminal-emulator --working-directory="$choice"
fi

notify -u low "Proyectos" "No se encontró terminal para abrir $choice"
exit 1
