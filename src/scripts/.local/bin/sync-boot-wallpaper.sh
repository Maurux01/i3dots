#!/usr/bin/env bash
# i3dots · sincroniza wallpaper a temas GRUB/SDDM (requiere root).
set -euo pipefail

src="${1:-}"
[[ -n "$src" && -f "$src" ]] || { echo "Uso: sync-boot-wallpaper.sh /ruta/wallpaper" >&2; exit 1; }

flavor="${I3DOTS_THEME_FLAVOR:-mocha}"
accent="${I3DOTS_THEME_ACCENT:-mauve}"
sddm_theme="/usr/share/sddm/themes/catppuccin-${flavor}-${accent}"
grub_theme="/usr/share/grub/themes/catppuccin-${flavor}-grub-theme"

# SDDM
if [[ -d "$sddm_theme" ]]; then
  bg_name="$(basename -- "$src")"
  mkdir -p "$sddm_theme/backgrounds"
  cp -f -- "$src" "$sddm_theme/backgrounds/$bg_name"
  if [[ -f "$sddm_theme/theme.conf" ]]; then
    python3 - "$sddm_theme/theme.conf" "$bg_name" <<'PY'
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

# GRUB (solo reemplaza imagen; no requiere grub-mkconfig)
if [[ -d "$grub_theme" ]]; then
  tmpbg="$(mktemp --suffix=.png)"
  trap 'rm -f -- "$tmpbg"' EXIT
  if command -v ffmpeg >/dev/null 2>&1; then
    ffmpeg -loglevel error -y -i "$src" "$tmpbg" || cp -f -- "$src" "$tmpbg"
  elif command -v magick >/dev/null 2>&1; then
    magick "$src" "$tmpbg" || cp -f -- "$src" "$tmpbg"
  elif command -v convert >/dev/null 2>&1; then
    convert "$src" "$tmpbg" || cp -f -- "$src" "$tmpbg"
  else
    cp -f -- "$src" "$tmpbg"
  fi
  cp -f -- "$tmpbg" "$grub_theme/background.png"
fi
