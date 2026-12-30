#!/usr/bin/env bash
# i3dots · aviso único de dependencias faltantes al iniciar sesión.
set -uo pipefail

notify() {
  if command -v notify-send >/dev/null 2>&1; then command notify-send "$@" 2>/dev/null || true
  elif command -v dunstify >/dev/null 2>&1; then command dunstify "$@" 2>/dev/null || true
  fi
}

missing=()
for cmd in notify-send xclip cliphist flameshot pactl brightnessctl playerctl; do
  command -v "$cmd" >/dev/null 2>&1 || missing+=("$cmd")
done

# file manager
if ! command -v nemo >/dev/null 2>&1 && ! command -v thunar >/dev/null 2>&1 && ! command -v nautilus >/dev/null 2>&1; then
  missing+=("file-manager")
fi

# solo avisa si falta algo
if (( ${#missing[@]} > 0 )); then
  notify -u normal "i3dots" "Faltan: ${missing[*]}. Ejecuta i3dots-doctor.sh"
fi
