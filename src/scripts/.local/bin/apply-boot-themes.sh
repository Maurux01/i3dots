#!/usr/bin/env bash
# i3dots · instala temas Catppuccin para GRUB y SDDM usando el wallpaper del escritorio.
# Uso: apply-boot-themes.sh [--wallpaper PATH] [--flavor mocha] [--accent mauve] [--grub] [--sddm] [--dry-run]
set -euo pipefail

FLAVOR="${I3DOTS_THEME_FLAVOR:-mocha}"
ACCENT="${I3DOTS_THEME_ACCENT:-mauve}"
WALLPAPER="${1:-}"
DO_GRUB=auto
DO_SDDM=auto
DRY_RUN=0

while (($#)); do
  case "$1" in
    --wallpaper) shift; WALLPAPER="${1:-}" ;;
    --flavor) shift; FLAVOR="${1:-mocha}" ;;
    --accent) shift; ACCENT="${1:-mauve}" ;;
    --grub) DO_GRUB=yes ;;
    --sddm) DO_SDDM=yes ;;
    --no-grub) DO_GRUB=no ;;
    --no-sddm) DO_SDDM=no ;;
    --dry-run|-n) DRY_RUN=1 ;;
    -h|--help)
      cat <<EOF
Uso: $(basename "$0") [opciones]
  --wallpaper PATH   Imagen a usar como fondo (por defecto: wallpaper actual de i3dots)
  --flavor NAME      Catppuccin flavor (mocha|frappe|macchiato|latte). Default: mocha
  --accent NAME      Acento para SDDM (mauve, blue, etc.). Default: mauve
  --grub / --no-grub Instalar/omitir tema GRUB
  --sddm / --no-sddm Instalar/omitir tema SDDM
  --dry-run          Mostrar acciones sin aplicar
EOF
      exit 0 ;;
    *) WALLPAPER="$1" ;;
  esac
  shift || true
done

info() { printf '[*] %s\n' "$*"; }
ok()   { printf '[+] %s\n' "$*"; }
warn() { printf '[!] %s\n' "$*" >&2; }

have() { command -v "$1" >/dev/null 2>&1; }

sudo_cmd=()
if [[ "$(id -u)" -eq 0 ]]; then
  sudo_cmd=()
elif have sudo; then
  sudo_cmd=(sudo)
else
  warn "Se necesita root/sudo para instalar temas de GRUB/SDDM"
  exit 1
fi

state_file="${XDG_STATE_HOME:-$HOME/.local/state}/i3dots/current-wallpaper"
wallpaper_dir="${XDG_CONFIG_HOME:-$HOME/.config}/wallpapers"

resolve_wallpaper() {
  local wp="$1"
  if [[ -n "$wp" && -f "$wp" ]]; then printf '%s\n' "$wp"; return 0; fi
  if [[ -n "$wp" && -f "$wallpaper_dir/$wp" ]]; then printf '%s\n' "$wallpaper_dir/$wp"; return 0; fi
  if [[ -f "$state_file" ]]; then
    local cur
    cur="$(cat -- "$state_file" 2>/dev/null || true)"
    if [[ -n "$cur" && -f "$wallpaper_dir/$cur" ]]; then printf '%s\n' "$wallpaper_dir/$cur"; return 0; fi
  fi
  find "$wallpaper_dir" -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) | sort | head -n 1
}

WALLPAPER="$(resolve_wallpaper "$WALLPAPER" || true)"
if [[ -z "$WALLPAPER" || ! -f "$WALLPAPER" ]]; then
  warn "No se encontró wallpaper. Usa --wallpaper /ruta/imagen"
  exit 1
fi
info "Wallpaper: $WALLPAPER"

tmp="$(mktemp -d)"
cleanup() { rm -rf -- "$tmp"; }
trap cleanup EXIT

copy_wallpaper_as_png() {
  local src="$1" dst="$2"
  if have magick; then
    magick "$src" "$dst"
  elif have convert; then
    convert "$src" "$dst"
  elif have ffmpeg; then
    ffmpeg -loglevel error -y -i "$src" "$dst"
  else
    # Si no hay convertidor, copiamos tal cual (funciona si ya es png/jpg compatible)
    cp -f -- "$src" "$dst"
  fi
}

install_grub_theme() {
  local theme_name="catppuccin-${FLAVOR}-grub-theme"
  local theme_src="$tmp/grub/src/$theme_name"
  local theme_dst="/usr/share/grub/themes/$theme_name"
  local grub_default="/etc/default/grub"

  if [[ "$DO_GRUB" == "no" ]]; then return 0; fi
  if [[ "$DO_GRUB" == "auto" ]] && ! { have grub-mkconfig || have grub2-mkconfig || have update-grub || [[ -d /boot/grub ]]; }; then
    info "GRUB no detectado; omito tema GRUB"
    return 0
  fi

  info "Instalando tema GRUB Catppuccin ($FLAVOR)..."
  if (( DRY_RUN )); then
    info "[dry-run] instalaría $theme_name en $theme_dst y configuraría $grub_default"
    return 0
  fi

  have curl || { warn "curl no disponible"; return 1; }
  have tar  || { warn "tar no disponible"; return 1; }

  curl -fsSL --retry 3 "https://github.com/catppuccin/grub/archive/refs/heads/main.tar.gz" -o "$tmp/grub.tar.gz"
  mkdir -p "$tmp/grub"
  tar -xzf "$tmp/grub.tar.gz" -C "$tmp/grub" --strip-components=1
  [[ -d "$theme_src" ]] || { warn "No encontré $theme_name en el repo de Catppuccin GRUB"; return 1; }

  "${sudo_cmd[@]}" mkdir -p /usr/share/grub/themes
  "${sudo_cmd[@]}" rm -rf -- "$theme_dst"
  "${sudo_cmd[@]}" cp -r -- "$theme_src" "$theme_dst"

  # Fondo: usar el wallpaper del desktop.
  local bg_tmp="$tmp/grub-background.png"
  copy_wallpaper_as_png "$WALLPAPER" "$bg_tmp"
  "${sudo_cmd[@]}" cp -f -- "$bg_tmp" "$theme_dst/background.png"

  # Quitar logo/cara de Catppuccin (mantener solo fondo y menú).
  "${sudo_cmd[@]}" python3 - "$theme_dst/theme.txt" <<'PY'
import re, sys
path = sys.argv[1]
t = open(path).read()
t2 = re.sub(r'# Logo image\n\+ image \{.*?file = "logo.png".*?\}\n', '', t, flags=re.S)
if t2 != t:
    open(path, 'w').write(t2)
PY
  ok "Tema GRUB copiado a $theme_dst"

  # Configurar /etc/default/grub
  if [[ -f "$grub_default" ]]; then
    local bak="$grub_default.i3dots.bak"
    if [[ ! -f "$bak" ]]; then
      "${sudo_cmd[@]}" cp -f -- "$grub_default" "$bak"
      info "Backup: $bak"
    fi
    "${sudo_cmd[@]}" python3 - "$grub_default" "$theme_dst/theme.txt" <<'PY'
import sys, re
path, theme = sys.argv[1], sys.argv[2]
text = open(path).read()
def set_kv(text, key, value, comment_out=False):
    pat = re.compile(r'(?m)^\s*#?\s*' + re.escape(key) + r'=.*$')
    line = ('# ' if comment_out else '') + f'{key}={value}'
    if pat.search(text):
        return pat.sub(line, text, count=1)
    return text.rstrip() + '\n' + line + '\n'

text = set_kv(text, 'GRUB_THEME', f'"{theme}"')
# GRUB_TERMINAL_OUTPUT=console puede impedir que se vea el tema.
text = re.sub(r'(?m)^(GRUB_TERMINAL_OUTPUT=.*)$', r'# \1', text)
# Asegura modo gráfico; no fuerza resolución específica.
if not re.search(r'(?m)^\s*GRUB_GFXMODE=', text):
    text = text.rstrip() + '\nGRUB_GFXMODE=auto\n'
open(path,'w').write(text)
PY
    ok "GRUB configurado para usar $theme_name"
  else
    warn "No encontré $grub_default; configura GRUB_THEME manualmente"
  fi

  # Regenerar grub.cfg
  local update_grub_cmd="" grub_mkconfig_cmd=""
  if have update-grub; then update_grub_cmd="update-grub"
  elif [[ -x /usr/sbin/update-grub ]]; then update_grub_cmd="/usr/sbin/update-grub"
  fi
  if have grub-mkconfig; then grub_mkconfig_cmd="grub-mkconfig"
  elif [[ -x /usr/sbin/grub-mkconfig ]]; then grub_mkconfig_cmd="/usr/sbin/grub-mkconfig"
  elif have grub2-mkconfig; then grub_mkconfig_cmd="grub2-mkconfig"
  elif [[ -x /usr/sbin/grub2-mkconfig ]]; then grub_mkconfig_cmd="/usr/sbin/grub2-mkconfig"
  fi

  if [[ -n "$update_grub_cmd" ]]; then
    "${sudo_cmd[@]}" "$update_grub_cmd"
  elif [[ -n "$grub_mkconfig_cmd" ]]; then
    if [[ -d /boot/grub2 ]]; then
      "${sudo_cmd[@]}" "$grub_mkconfig_cmd" -o /boot/grub2/grub.cfg
    else
      "${sudo_cmd[@]}" "$grub_mkconfig_cmd" -o /boot/grub/grub.cfg
    fi
  else
    warn "No encontré update-grub/grub-mkconfig; ejecuta la regeneración manualmente"
  fi
  ok "Tema GRUB aplicado"
}

install_sddm_theme() {
  local theme_name="catppuccin-${FLAVOR}-${ACCENT}"
  local theme_dst="/usr/share/sddm/themes/$theme_name"
  local sddm_conf="/etc/sddm.conf"
  local sddm_conf_d="/etc/sddm.conf.d"

  if [[ "$DO_SDDM" == "no" ]]; then return 0; fi
  if [[ "$DO_SDDM" == "auto" ]] && ! { have sddm || [[ -d /usr/share/sddm ]]; }; then
    info "SDDM no detectado; omito tema SDDM"
    return 0
  fi

  info "Instalando tema SDDM Catppuccin ($FLAVOR/$ACCENT)..."
  if (( DRY_RUN )); then
    info "[dry-run] instalaría $theme_name en $theme_dst y configuraría SDDM"
    return 0
  fi

  have curl   || { warn "curl no disponible"; return 1; }
  have unzip  || have python3 || { warn "Necesitas unzip o python3 para extraer el tema SDDM"; return 1; }

  local zip="$tmp/sddm.zip"
  local url="https://github.com/catppuccin/sddm/releases/latest/download/${theme_name}-sddm.zip"
  curl -fsSL --retry 3 "$url" -o "$zip"

  mkdir -p "$tmp/sddm"
  if have unzip; then
    unzip -oq "$zip" -d "$tmp/sddm"
  else
    python3 -m zipfile -e "$zip" "$tmp/sddm"
  fi

  # El zip suele contener un directorio con el nombre del tema.
  local extracted=""
  extracted="$(find "$tmp/sddm" -mindepth 1 -maxdepth 1 -type d -name "$theme_name" -print -quit)"
  [[ -n "$extracted" ]] || extracted="$(find "$tmp/sddm" -mindepth 1 -maxdepth 1 -type d -print -quit)"
  [[ -n "$extracted" ]] || { warn "No se pudo extraer el tema SDDM"; return 1; }

  "${sudo_cmd[@]}" mkdir -p /usr/share/sddm/themes
  "${sudo_cmd[@]}" rm -rf -- "$theme_dst"
  "${sudo_cmd[@]}" cp -r -- "$extracted" "$theme_dst"

  # Fondo: usar wallpaper del desktop.
  local bg_name
  bg_name="$(basename -- "$WALLPAPER")"
  "${sudo_cmd[@]}" mkdir -p "$theme_dst/backgrounds"
  "${sudo_cmd[@]}" cp -f -- "$WALLPAPER" "$theme_dst/backgrounds/$bg_name"

  # Ajustar theme.conf
  local conf="$theme_dst/theme.conf"
  if [[ -f "$conf" ]]; then
    "${sudo_cmd[@]}" python3 - "$conf" "$bg_name" <<'PY'
import sys, re
path, bg = sys.argv[1], sys.argv[2]
text = open(path).read()
def set_kv(text, key, value):
    pat = re.compile(r'(?m)^\s*' + re.escape(key) + r'\s*=.*$')
    line = f'{key}="{value}"'
    if pat.search(text):
        return pat.sub(line, text, count=1)
    return text.rstrip() + '\n' + line + '\n'
text = set_kv(text, 'Background', f'backgrounds/{bg}')
text = set_kv(text, 'CustomBackground', 'true')
text = set_kv(text, 'LoginBackground', 'true')
open(path,'w').write(text)
PY
  fi
  ok "Tema SDDM copiado a $theme_dst"

  # Configurar SDDM para usar el tema.
  if [[ -d "$sddm_conf_d" ]]; then
    local conf_file="$sddm_conf_d/theme.conf"
    if (( DRY_RUN )); then
      info "[dry-run] escribiría $conf_file"
    else
      printf '[Theme]\nCurrent=%s\n' "$theme_name" | "${sudo_cmd[@]}" tee "$conf_file" >/dev/null
      ok "SDDM configurado en $conf_file"
    fi
  elif [[ -f "$sddm_conf" ]]; then
    local bak="$sddm_conf.i3dots.bak"
    [[ -f "$bak" ]] || "${sudo_cmd[@]}" cp -f -- "$sddm_conf" "$bak"
    "${sudo_cmd[@]}" python3 - "$sddm_conf" "$theme_name" <<'PY'
import sys, re
path, theme = sys.argv[1], sys.argv[2]
text = open(path).read() if __import__('os').path.exists(path) else ''
if re.search(r'(?m)^\[Theme\]', text):
    if re.search(r'(?m)^\s*Current\s*=.*$', text):
        text = re.sub(r'(?m)^\s*Current\s*=.*$', f'Current={theme}', text, count=1)
    else:
        text = re.sub(r'(?m)^(\[Theme\]\s*)$', r'\1' + f'\nCurrent={theme}', text, count=1)
else:
    text = text.rstrip() + f'\n[Theme]\nCurrent={theme}\n'
open(path,'w').write(text)
PY
    ok "SDDM configurado en $sddm_conf"
  else
    printf '[Theme]\nCurrent=%s\n' "$theme_name" | "${sudo_cmd[@]}" tee "$sddm_conf" >/dev/null
    ok "SDDM configurado en $sddm_conf"
  fi

  ok "Tema SDDM aplicado"
}

install_grub_theme || warn "Tema GRUB no se pudo aplicar completamente"
install_sddm_theme || warn "Tema SDDM no se pudo aplicar completamente"

# Permite sincronizar wallpaper de GRUB/SDDM automáticamente al cambiar fondo.
sync_script=""
for candidate in "$HOME/.local/bin/sync-boot-wallpaper.sh" "$(dirname -- "$0")/sync-boot-wallpaper.sh"; do
  [[ -f "$candidate" ]] && sync_script="$candidate" && break
done
if [[ -n "$sync_script" ]]; then
  real_sync="$(readlink -f "$sync_script" 2>/dev/null || echo "$sync_script")"
  sudoers_file="/etc/sudoers.d/i3dots-boot-wallpaper"
  tmp_sudoers="$(mktemp)"
  {
    echo "${SUDO_USER:-$USER} ALL=(root) NOPASSWD: $sync_script *"
    [[ "$real_sync" != "$sync_script" ]] && echo "${SUDO_USER:-$USER} ALL=(root) NOPASSWD: $real_sync *"
  } > "$tmp_sudoers"
  if /usr/sbin/visudo -cf "$tmp_sudoers" >/dev/null 2>&1 || visudo -cf "$tmp_sudoers" >/dev/null 2>&1; then
    "${sudo_cmd[@]}" cp -f -- "$tmp_sudoers" "$sudoers_file"
    "${sudo_cmd[@]}" chmod 440 "$sudoers_file"
    ok "Sync automático de wallpaper para GRUB/SDDM habilitado (sudoers)"
  else
    warn "No se pudo validar regla sudoers para sync automático"
  fi
  rm -f -- "$tmp_sudoers"
fi

ok "Temas de arranque listos (flavor=$FLAVOR accent=$ACCENT)"
