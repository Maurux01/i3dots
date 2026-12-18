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

apply_wallpaper() {
  local rel="$1"
  feh --bg-fill "$wallpaper_dir/$rel"
  mkdir -p -- "$(dirname -- "$state_file")"
  printf '%s\n' "$rel" > "$state_file"
  notify-send "Wallpaper" "$rel" 2>/dev/null || true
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

choice="$(printf '%s\n' "${wallpapers[@]}" | rofi -dmenu -i -p 'wallpaper')"
[[ -n "$choice" ]] || exit 0

apply_wallpaper "$choice"
