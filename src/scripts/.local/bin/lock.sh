#!/usr/bin/env bash
# i3dots · bloqueo de pantalla (Catppuccin + wallpaper sincronizado).
set -euo pipefail

state_file="${XDG_STATE_HOME:-$HOME/.local/state}/i3dots/current-wallpaper"
wallpaper_dir="${XDG_CONFIG_HOME:-$HOME/.config}/wallpapers"
cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/i3dots"
cache_png="$cache_dir/lockscreen.png"
cache_src="$cache_dir/lockscreen.source"
lock_version="v3"

mkdir -p -- "$cache_dir"

resolve_wallpaper() {
  local wp=""
  if [[ -f "$state_file" ]]; then
    wp="$(cat -- "$state_file" 2>/dev/null || true)"
    if [[ -n "$wp" && -f "$wallpaper_dir/$wp" ]]; then printf '%s\n' "$wallpaper_dir/$wp"; return 0; fi
  fi
  find "$wallpaper_dir" -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) | sort | head -n 1
}

wp="$(resolve_wallpaper || true)"

build_cache() {
  local src="$1"
  [[ -n "$src" && -f "$src" ]] || return 1
  local sig="${lock_version}|${src}"
  if [[ -f "$cache_png" && -f "$cache_src" ]] && [[ "$(cat -- "$cache_src" 2>/dev/null || true)" == "$sig" ]] && [[ "$cache_png" -nt "$src" ]]; then
    return 0
  fi

  if command -v ffmpeg >/dev/null 2>&1; then
    ffmpeg -loglevel error -y -i "$src" -vf "scale=1920:1080:force_original_aspect_ratio=increase,crop=1920:1080,format=rgb24" "$cache_png"
  elif command -v magick >/dev/null 2>&1; then
    magick "$src" -resize 1920x1080^ -gravity center -extent 1920x1080 PNG24:"$cache_png"
  elif command -v convert >/dev/null 2>&1; then
    convert "$src" -resize 1920x1080^ -gravity center -extent 1920x1080 PNG24:"$cache_png"
  else
    case "$src" in
      *.png|*.PNG) cp -f -- "$src" "$cache_png" ;;
      *) return 1 ;;
    esac
  fi
  printf '%s\n' "$sig" > "$cache_src"
}

# i3lock-color (si existe) da mejor look Catppuccin.
if command -v i3lock-color >/dev/null 2>&1; then
  args=(--nofork --indicator --radius=120 --ring-width=10 \
    --inside-color=1e1e2ecc --ring-color=cba6f7ff --line-color=00000000 \
    --keyhl-color=a6e3a1ff --bshl-color=f38ba8ff --separator-color=00000000 \
    --insidever-color=89b4facc --ringver-color=89b4faff \
    --insidewrong-color=f38ba8cc --ringwrong-color=f38ba8ff \
    --verif-text="Verificando..." --wrong-text="Incorrecta" --noinput-text="" \
    --lock-text="" --time-color=cdd6f4ff --date-color=a6adc8ff --time-str="%H:%M" --date-str="%A, %d %B")
  if [[ -n "$wp" && -f "$wp" ]]; then
    args+=(--image "$wp" --fill)
  else
    args+=(--color=1e1e2e)
  fi
  exec i3lock-color "${args[@]}"
fi

# i3lock vanilla (compatible)
if [[ -n "$wp" ]] && build_cache "$wp" && [[ -f "$cache_png" ]]; then
  exec i3lock -n -i "$cache_png" -e -f -c 1e1e2e
fi

exec i3lock -n -e -f -c 1e1e2e
