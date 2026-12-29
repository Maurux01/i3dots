#!/usr/bin/env bash
# i3dots · chequeo rápido de dependencias y estado del entorno.
set -uo pipefail

ok=0 warn=0 miss=0

mark_ok()   { printf '  [OK]   %s\n' "$1"; ok=$((ok+1)); }
mark_warn() { printf '  [WARN] %s\n' "$1"; warn=$((warn+1)); }
mark_miss() { printf '  [MISS] %s\n' "$1"; miss=$((miss+1)); }

has() { command -v "$1" >/dev/null 2>&1; }

check_cmd() {
  local cmd="$1" why="$2" level="${3:-miss}"
  if has "$cmd"; then
    mark_ok "$cmd — $why"
  elif [[ "$level" == "warn" ]]; then
    mark_warn "$cmd — $why"
  else
    mark_miss "$cmd — $why"
  fi
}

printf 'i3dots doctor\n'
printf '=============\n\n'

printf 'Binarios base:\n'
check_cmd i3 "window manager"
check_cmd polybar "barra"
check_cmd rofi "launcher/menús"
check_cmd dunst "notificaciones"
check_cmd dunstctl "control de notificaciones" warn
check_cmd kitty "terminal"
check_cmd feh "wallpaper"
check_cmd xrandr "monitores"
check_cmd xclip "portapapeles X11"
check_cmd flameshot "capturas"
check_cmd cliphist "historial portapapeles"
check_cmd notify-send "notificaciones (libnotify)" warn
check_cmd pactl "volumen (Pulse/PipeWire)"
check_cmd playerctl "media keys" warn
check_cmd brightnessctl "brillo" warn
check_cmd i3lock "bloqueo"
check_cmd xss-lock "autolock"
check_cmd nm-applet "red (tray)" warn

printf '\nFile manager (alguno):\n'
if has nemo || has thunar || has nautilus || has pcmanfm; then
  for fm in nemo thunar nautilus pcmanfm; do has "$fm" && mark_ok "$fm"; done
else
  mark_miss "nemo/thunar/nautilus/pcmanfm — $mod+e (open-filemanager.sh)"
fi

printf '\nCLI dev (opcionales):\n'
check_cmd git "control de versiones" warn
check_cmd tmux "multiplexor" warn
check_cmd nvim "editor" warn
check_cmd rg "ripgrep (búsqueda)" warn
check_cmd fzf "fuzzy finder" warn
check_cmd jq "JSON CLI" warn
if has fd; then mark_ok "fd — búsqueda de archivos"
elif has fdfind; then mark_ok "fdfind — búsqueda de archivos (Debian)"
else mark_warn "fd/fdfind — búsqueda de archivos"; warn=$((warn+1)); fi
if has bat; then mark_ok "bat — cat con syntax highlight"
elif has batcat; then mark_ok "batcat — cat con syntax highlight (Debian)"
else mark_warn "bat/batcat — cat con syntax highlight"; warn=$((warn+1)); fi

printf '\nEstado:\n'
if [[ -n "${DISPLAY:-}" ]]; then mark_ok "DISPLAY=${DISPLAY}"; else mark_warn "DISPLAY no definido (ejecuta dentro de sesión X)"; fi
if pgrep -x polybar >/dev/null 2>&1; then mark_ok "polybar corriendo ($(pgrep -x polybar | wc -l) proceso(s))"; else mark_warn "polybar no está corriendo"; fi
if pgrep -f '[c]liphist-watch\.sh' >/dev/null 2>&1; then mark_ok "cliphist-watch.sh corriendo"; else mark_warn "cliphist-watch.sh no está corriendo"; fi
if pgrep -x dunst >/dev/null 2>&1; then mark_ok "dunst corriendo"; else mark_warn "dunst no está corriendo"; fi
if [[ -L "$HOME/.config/i3/config" ]]; then mark_ok "~/.config/i3/config es symlink"; else mark_warn "~/.config/i3/config no es symlink al repo"; fi

printf '\nResumen: %s OK, %s avisos, %s faltantes\n' "$ok" "$warn" "$miss"
(( miss == 0 )) || exit 1
