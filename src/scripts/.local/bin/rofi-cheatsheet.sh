#!/usr/bin/env bash
# i3dots · cheatsheet rápido de keybinds (rofi).
set -euo pipefail

need() { command -v "$1" >/dev/null 2>&1 || { echo "Falta: $1" >&2; exit 1; }; }
need rofi

cat <<'EOF' | rofi -dmenu -i -p ' 󰌌 keys ' -markup-rows >/dev/null
<b>Apps</b>                Super+Enter terminal · Super+E archivos · Super+B browser · Super+Shift+K música (kew)
<b>Launcher</b>            Super+D apps · Alt+Tab ventanas · Super+V portapapeles · Super+T tmux
<b>Red/Audio</b>           Super+I menú red/wifi/bluetooth · Super+Shift+A selector audio
<b>Capturas</b>            Super+N/Print área · Super+Shift+N retardo · Super+M full · Super+Ctrl+M pantalla
<b>Proyectos</b>           Super+G abrir proyecto (git) · Super+Shift+O layout monitor
<b>Scratchpad</b>          Super+minus mostrar/ocultar · Super+Shift+minus mover · Super+` terminal dropdown
<b>Notas</b>               Super+Shift+T nota rápida (scratchpad)
<b>Ventanas</b>            Super+H/Shift+V split · Super+F fullscreen · Super+R resize
<b>Ventanas</b>            Super+Space foco tiling/floating · Super+Shift+Space floating
<b>Workspaces</b>          Super+1..0 ir · Super+Shift+1..0 mover · Super+Shift+Tab volver
<b>Sistema</b>             Super+X power · Super+Shift+L lock · Super+W wallpaper
<b>Extras</b>              Super+F8 perfil energía · Super+F9 night light · Super+F10 modo café
<b>Notifs</b>              Super+BackSpace cerrar · Super+Alt+BackSpace cerrar todas · Super+Shift+BackSpace historial · Super+Ctrl+BackSpace pausar
<b>Sesión i3</b>           Super+Shift+C reload · Super+Shift+R restart · Super+Shift+E salir
EOF
