#!/usr/bin/env bash
# i3dots · bloqueo de pantalla (Catppuccin + wallpaper sincronizado).
set -euo pipefail

state_file="${XDG_STATE_HOME:-$HOME/.local/state}/i3dots/current-wallpaper"
wallpaper_dir="${XDG_CONFIG_HOME:-$HOME/.config}/wallpapers"
cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/i3dots"
cache_png="$cache_dir/lockscreen.png"
cache_src="$cache_dir/lockscreen.source"
lock_text="Introduce la contraseña"
lock_version="v2"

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

pick_font() {
  for f in \
    /usr/share/fonts/truetype/dejavu/DejaVuSans.ttf \
    /usr/share/fonts/dejavu/DejaVuSans.ttf \
    /usr/share/fonts/TTF/DejaVuSans.ttf \
    "$HOME/.local/share/fonts/JetBrainsMonoNerdFont/JetBrainsMonoNerdFont-Regular.ttf"; do
    [[ -f "$f" ]] && { printf '%s\n' "$f"; return 0; }
  done
  return 1
}

build_cache() {
  local src="$1"
  [[ -n "$src" && -f "$src" ]] || return 1
  local sig="${lock_version}|${src}|${lock_text}"
  # Reusa cache si la fuente no cambió.
  if [[ -f "$cache_png" && -f "$cache_src" ]] && [[ "$(cat -- "$cache_src" 2>/dev/null || true)" == "$sig" ]] && [[ "$cache_png" -nt "$src" ]]; then
    return 0
  fi

  local font=""
  font="$(pick_font || true)"
  local base="$cache_dir/lockscreen-base.png"

  if command -v ffmpeg >/dev/null 2>&1; then
    ffmpeg -loglevel error -y -i "$src" -vf "scale=1920:1080:force_original_aspect_ratio=increase,crop=1920:1080" "$base"
    if [[ -n "$font" ]]; then
      # oscurece un poco y escribe texto Catppuccin
      ffmpeg -loglevel error -y -i "$base" -vf "colorbalance=bs=-0.1:bm=-0.1:bh=-0.1,drawtext=fontfile='${font}':text='${lock_text}':fontcolor=0xCDD6F4:fontsize=52:x=(w-text_w)/2:y=(h-text_h)/2-140:shadowcolor=0x1E1E2E@0.8:shadowx=2:shadowy=2,drawtext=fontfile='${font}':text='':fontcolor=0xCBA6F7:fontsize=42:x=(w-text_w)/2:y=(h-text_h)/2-220:shadowcolor=0x1E1E2E@0.8:shadowx=2:shadowy=2" "$cache_png"
    else
      cp -f -- "$base" "$cache_png"
    fi
  elif command -v magick >/dev/null 2>&1; then
    magick "$src" -resize 1920x1080^ -gravity center -extent 1920x1080 \
      -fill '#CDD6F4' -pointsize 52 -gravity center -annotate +0-140 "$lock_text" \
      PNG24:"$cache_png"
  elif command -v convert >/dev/null 2>&1; then
    convert "$src" -resize 1920x1080^ -gravity center -extent 1920x1080 \
      -fill '#CDD6F4' -pointsize 52 -gravity center -annotate +0-140 "$lock_text" \
      PNG24:"$cache_png"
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
    --verif-text="Verificando..." --wrong-text="Incorrecta" --noinput-text="Introduce la contraseña" \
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
