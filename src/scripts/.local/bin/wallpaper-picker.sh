#!/usr/bin/env bash
# Selecciona y aplica un wallpaper desde ~/.config/wallpapers (poblado desde el
# repo de wallpapers remoto durante la instalación de i3dots).
set -euo pipefail

wallpaper_dir="${I3DOTS_WALLPAPER_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/wallpapers}"
wallpapers_repo="${I3DOTS_WALLPAPERS_REPO:-Maurux01/wallapapers4rice}"
wallpapers_ref="${I3DOTS_WALLPAPERS_REF:-main}"
wallpapers_archive_url="${I3DOTS_WALLPAPERS_ARCHIVE_URL:-https://github.com/${wallpapers_repo}/archive/${wallpapers_ref}.tar.gz}"
state_file="${XDG_STATE_HOME:-$HOME/.local/state}/i3dots/current-wallpaper"

sync_wallpapers() {
  local tmp extracted dir
  command -v curl >/dev/null 2>&1 || { echo "curl no disponible" >&2; return 1; }
  command -v tar  >/dev/null 2>&1 || { echo "tar no disponible" >&2; return 1; }
  tmp="$(mktemp -d)"
  trap 'rm -rf -- "$tmp"' RETURN
  mkdir -p -- "$wallpaper_dir"
  curl -fsSL --retry 3 "$wallpapers_archive_url" -o "$tmp/wallpapers.tar.gz"
  mkdir -p -- "$tmp/unpack"
  tar -xzf "$tmp/wallpapers.tar.gz" -C "$tmp/unpack"
  extracted="$(find "$tmp/unpack" -mindepth 1 -maxdepth 1 -type d -print -quit)"
  [[ -n "$extracted" ]] || return 1
  dir="$extracted/wallpapers"
  [[ -d "$dir" ]] || dir="$extracted"
  if command -v rsync >/dev/null 2>&1; then
    rsync -a --exclude '.git/' --exclude '.gitignore' "$dir"/ "$wallpaper_dir"/
  else
    cp -a "$dir"/. "$wallpaper_dir"/
    rm -f -- "$wallpaper_dir/.gitignore"
  fi
}

list_wallpapers() {
  find "$wallpaper_dir" -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) \
    | sed "s#^$wallpaper_dir/##" | sort
}

sync_lock_cache() {
  local src="$1"
  local cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/i3dots"
  local cache_png="$cache_dir/lockscreen.png"
  local cache_src="$cache_dir/lockscreen.source"
  local base="$cache_dir/lockscreen-base.png"
  local lock_text="Introduce la contraseña"
  local lock_version="v2"
  mkdir -p -- "$cache_dir"

  local font=""
  for f in /usr/share/fonts/truetype/dejavu/DejaVuSans.ttf /usr/share/fonts/dejavu/DejaVuSans.ttf /usr/share/fonts/TTF/DejaVuSans.ttf; do
    [[ -f "$f" ]] && font="$f" && break
  done

  if command -v ffmpeg >/dev/null 2>&1; then
    ffmpeg -loglevel error -y -i "$src" -vf "scale=1920:1080:force_original_aspect_ratio=increase,crop=1920:1080" "$base" 2>/dev/null || true
    if [[ -n "$font" && -f "$base" ]]; then
      ffmpeg -loglevel error -y -i "$base" -vf "colorbalance=bs=-0.1:bm=-0.1:bh=-0.1,drawtext=fontfile='${font}':text='${lock_text}':fontcolor=0xCDD6F4:fontsize=52:x=(w-text_w)/2:y=(h-text_h)/2-140:shadowcolor=0x1E1E2E@0.8:shadowx=2:shadowy=2" "$cache_png" 2>/dev/null || cp -f -- "$base" "$cache_png"
    elif [[ -f "$base" ]]; then
      cp -f -- "$base" "$cache_png"
    fi
  elif command -v magick >/dev/null 2>&1; then
    magick "$src" -resize 1920x1080^ -gravity center -extent 1920x1080 PNG24:"$cache_png" 2>/dev/null || true
  elif command -v convert >/dev/null 2>&1; then
    convert "$src" -resize 1920x1080^ -gravity center -extent 1920x1080 PNG24:"$cache_png" 2>/dev/null || true
  else
    case "$src" in *.png|*.PNG) cp -f -- "$src" "$cache_png" 2>/dev/null || true ;; esac
  fi
  printf '%s\n' "${lock_version}|${src}|${lock_text}" > "$cache_src" 2>/dev/null || true
}

sync_boot_wallpaper() {
  local src="$1"
  local flavor="${I3DOTS_THEME_FLAVOR:-mocha}"
  local accent="${I3DOTS_THEME_ACCENT:-mauve}"
  local sddm_theme="/usr/share/sddm/themes/catppuccin-${flavor}-${accent}"
  local grub_theme="/usr/share/grub/themes/catppuccin-${flavor}-grub-theme"
  local sudo_cmd=()
  if [[ "$(id -u)" -eq 0 ]]; then sudo_cmd=(); elif command -v sudo >/dev/null 2>&1 && sudo -n true 2>/dev/null; then sudo_cmd=(sudo); else return 0; fi

  # SDDM: copia wallpaper y actualiza theme.conf
  if [[ -d "$sddm_theme" ]]; then
    local bg_name; bg_name="$(basename -- "$src")"
    "${sudo_cmd[@]}" cp -f -- "$src" "$sddm_theme/backgrounds/$bg_name" 2>/dev/null || true
    if [[ -f "$sddm_theme/theme.conf" ]]; then
      "${sudo_cmd[@]}" python3 - "$sddm_theme/theme.conf" "$bg_name" <<'PY' 2>/dev/null || true
import sys, re
path,bg=sys.argv[1],sys.argv[2]
t=open(path).read()
def setv(t,k,v):
    p=re.compile(r'(?m)^\s*'+re.escape(k)+r'\s*=.*$')
    line=f'{k}="{v}"'
    return p.sub(line,t,1) if p.search(t) else t.rstrip()+"\n"+line+"\n"
t=setv(t,'Background',f'backgrounds/{bg}')
t=setv(t,'CustomBackground','true')
open(path,'w').write(t)
PY
    fi
  fi

  # GRUB: reemplaza background.png (no requiere grub-mkconfig)
  if [[ -d "$grub_theme" ]]; then
    local tmpbg="${TMPDIR:-/tmp}/i3dots-grub-bg.png"
    if command -v magick >/dev/null 2>&1; then magick "$src" "$tmpbg" 2>/dev/null || cp -f -- "$src" "$tmpbg";
    elif command -v convert >/dev/null 2>&1; then convert "$src" "$tmpbg" 2>/dev/null || cp -f -- "$src" "$tmpbg";
    elif command -v ffmpeg >/dev/null 2>&1; then ffmpeg -loglevel error -y -i "$src" "$tmpbg" 2>/dev/null || cp -f -- "$src" "$tmpbg";
    else cp -f -- "$src" "$tmpbg"; fi
    "${sudo_cmd[@]}" cp -f -- "$tmpbg" "$grub_theme/background.png" 2>/dev/null || true
    rm -f -- "$tmpbg"
  fi
}

apply_wallpaper() {
  local rel="$1"
  feh --bg-fill "$wallpaper_dir/$rel"
  mkdir -p -- "$(dirname -- "$state_file")"
  printf '%s\n' "$rel" > "$state_file"
  sync_lock_cache "$wallpaper_dir/$rel"
  sync_boot_wallpaper "$wallpaper_dir/$rel"
  if command -v notify-send >/dev/null 2>&1; then
    command notify-send -i "$wallpaper_dir/$rel" "Wallpaper" "$rel" 2>/dev/null || true
  elif command -v dunstify >/dev/null 2>&1; then
    command dunstify -i "$wallpaper_dir/$rel" "Wallpaper" "$rel" 2>/dev/null || true
  fi
}

if [[ "${1:-}" == "--sync" ]]; then
  sync_wallpapers
  echo "Wallpapers sincronizados en $wallpaper_dir"
  exit 0
fi

mkdir -p -- "$wallpaper_dir"
mapfile -t wallpapers < <(list_wallpapers)

if ((${#wallpapers[@]} == 0)); then
  sync_wallpapers || true
  mapfile -t wallpapers < <(list_wallpapers)
fi

((${#wallpapers[@]})) || { echo "No hay wallpapers en $wallpaper_dir" >&2; exit 1; }

case "${1:-}" in
  --random)
    choice="${wallpapers[RANDOM % ${#wallpapers[@]}]}"
    apply_wallpaper "$choice"
    exit 0
    ;;
  --next|--prev)
    current=""
    [[ -f "$state_file" ]] && current="$(cat -- "$state_file" 2>/dev/null || true)"
    idx=0
    for i in "${!wallpapers[@]}"; do
      if [[ "${wallpapers[$i]}" == "$current" ]]; then idx="$i"; break; fi
    done
    if [[ "${1:-}" == "--next" ]]; then
      idx=$(( (idx + 1) % ${#wallpapers[@]} ))
    else
      idx=$(( (idx - 1 + ${#wallpapers[@]}) % ${#wallpapers[@]} ))
    fi
    apply_wallpaper "${wallpapers[$idx]}"
    exit 0
    ;;
  "")
    ;;
  *)
    echo "Uso: $(basename -- "$0") [--sync|--random|--next|--prev]" >&2
    exit 1
    ;;
esac

# Muestra miniaturas en rofi (requiere rofi con soporte de iconos en dmenu).
choice="$(
  for rel in "${wallpapers[@]}"; do
    printf '%s\0icon\x1f%s\n' "$rel" "$wallpaper_dir/$rel"
  done | rofi -dmenu -i -show-icons -p ' 󰸉 wallpaper ' -theme-str 'element-icon { size: 64px; } listview { lines: 8; }'
)"
[[ -n "$choice" ]] || exit 0

apply_wallpaper "$choice"
