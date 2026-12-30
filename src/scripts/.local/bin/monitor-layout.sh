#!/usr/bin/env bash
# i3dots · layouts rápidos de monitor para X11 (xrandr + rofi).
# Uso: monitor-layout.sh [auto|extend-right|extend-left|mirror|laptop-only|external-only|menu]
set -euo pipefail

notify() {
  if command -v notify-send >/dev/null 2>&1; then command notify-send "$@" 2>/dev/null || true
  elif command -v dunstify >/dev/null 2>&1; then command dunstify "$@" 2>/dev/null || true
  fi
}

need() { command -v "$1" >/dev/null 2>&1 || { echo "Falta: $1" >&2; exit 1; }; }
need xrandr

state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/i3dots"
state_file="$state_dir/monitor-layout"
mkdir -p -- "$state_dir"

mapfile -t connected < <(xrandr --query | awk '/ connected/{print $1}')
if (( ${#connected[@]} == 0 )); then
  notify -u low "Pantallas" "No se detectaron monitores"
  exit 1
fi

primary="$(xrandr --query | awk '/ connected primary/{print $1; exit}')"
[[ -n "$primary" ]] || primary="${connected[0]}"

internal=""
external=""
for m in "${connected[@]}"; do
  if [[ "$m" == "eDP-1" || "$m" == "eDP1" || "$m" == "LVDS-1" || "$m" == "LVDS1" ]]; then
    internal="$m"
  elif [[ -z "$external" && "$m" != "$primary" ]]; then
    external="$m"
  fi
done
[[ -n "$internal" ]] || internal="$primary"
if [[ -z "$external" ]]; then
  for m in "${connected[@]}"; do [[ "$m" != "$internal" ]] && external="$m" && break; done
fi

choice="${1:-menu}"
if [[ "$choice" == "menu" ]]; then
  need rofi
  choice="$(
    printf '%s\t%s\0icon\x1f%s\n' \
      "auto" "Automático (xrandr --auto)" "video-display" \
      "extend-right" "Extender (externa a la derecha)" "go-next" \
      "extend-left" "Extender (externa a la izquierda)" "go-previous" \
      "mirror" "Espejar pantallas" "edit-copy" \
      "laptop-only" "Solo laptop" "computer-laptop" \
      "external-only" "Solo externa" "video-display" \
    | rofi -dmenu -i -show-icons -p ' 󰍹 pantalla ' -display-columns 2 -display-column-separator $'\t' -theme-str 'element-icon { size: 28px; }' \
    | cut -f1
  )"
fi

[[ -n "$choice" ]] || exit 0

apply_layout() {
  case "$1" in
    auto)
      xrandr --auto ;;
    extend-right)
      if [[ -n "$external" ]]; then
        xrandr --output "$internal" --primary --auto --output "$external" --auto --right-of "$internal"
      else xrandr --auto; fi ;;
    extend-left)
      if [[ -n "$external" ]]; then
        xrandr --output "$internal" --primary --auto --output "$external" --auto --left-of "$internal"
      else xrandr --auto; fi ;;
    mirror)
      if [[ -n "$external" ]]; then
        # Usa resolución común simple; xrandr elegirá la mejor disponible.
        res="$(xrandr --query | awk '/\*/{print $1; exit}')"
        xrandr --output "$internal" --primary --mode "$res" --output "$external" --mode "$res" --same-as "$internal" 2>/dev/null \
          || xrandr --output "$internal" --auto --output "$external" --auto --same-as "$internal"
      else xrandr --auto; fi ;;
    laptop-only)
      xrandr --output "$internal" --primary --auto
      for m in "${connected[@]}"; do [[ "$m" != "$internal" ]] && xrandr --output "$m" --off; done ;;
    external-only)
      if [[ -n "$external" ]]; then
        xrandr --output "$external" --primary --auto
        for m in "${connected[@]}"; do [[ "$m" != "$external" ]] && xrandr --output "$m" --off; done
      else
        notify -u low "Pantallas" "No hay monitor externo conectado"; exit 1
      fi ;;
    *)
      echo "Uso: ${0##*/} {auto|extend-right|extend-left|mirror|laptop-only|external-only|menu}" >&2
      exit 1 ;;
  esac
}

apply_layout "$choice"
printf '%s\n' "$choice" > "$state_file"

# Relanza polybar para que tome los monitores nuevos.
if command -v polybar >/dev/null 2>&1; then
  ( ~/.config/polybar/launch.sh >/dev/null 2>&1 & ) || true
fi

notify -u low "Pantallas" "Layout: $choice (${connected[*]})"
