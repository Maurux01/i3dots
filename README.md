# i3dots

[![i3](https://img.shields.io/badge/i3wm-556677?style=for-the-badge&logo=i3wm&logoColor=white)](https://i3wm.org/)
[![MIT](https://img.shields.io/badge/MIT-cba6f7?style=for-the-badge)](LICENSE)

Dotfiles modulares para **i3wm (X11)** con estética **Catppuccin Mocha**, flujo cómodo para el día a día y setup de coder. Minimalista: sin compositor, sin blur, sin animaciones.

## Qué incluye

- **Desktop:** i3 + Polybar (una barra por monitor) + Rofi + Dunst + Kitty + Feh.
- **Launcher único (Rofi):** apps, ventanas, portapapeles, proyectos, tmux, red/audio, layouts de monitor y power menu (con iconos/miniaturas donde aplica).
- **Coder flow:** abrir proyectos git rápido, scratchpad, nota rápida, selector tmux, cheatsheet y diagnóstico (`i3dots-doctor.sh`).
- **Capturas y clipboard:** Flameshot (copia+guarda) + historial con `cliphist` (`Super+V`, texto e imágenes).
- **Sistema:** menú Wi-Fi/Bluetooth, selector de audio, perfil de energía, night light, modo café, avisos de batería, auto-ocultado de cursor.
- **Tema consistente:** Catppuccin en GTK/Qt, lock screen con wallpaper actual, y opción de aplicar Catppuccin + wallpaper también en **GRUB** y **SDDM**.
- **Instalación segura:** GNU Stow (o symlinks), idempotente, backups con timestamp y desinstalación limpia.

> Los wallpapers no se versionan en este repo: se descargan desde [Maurux01/wallapapers4rice](https://github.com/Maurux01/wallapapers4rice).

---

## Instalación rápida

```sh
curl -fsSL https://raw.githubusercontent.com/Maurux01/i3dots/main/install.sh | bash
```

Esto clona el repo en `~/.local/share/i3dots`, instala dependencias (según `pacman`/`apt`) y enlaza los dotfiles.

Opciones útiles:

```sh
# Solo dotfiles (sin paquetes)
curl -fsSL https://raw.githubusercontent.com/Maurux01/i3dots/main/install.sh | bash -s -- --no-deps

# Forzar temas GRUB/SDDM (Catppuccin + wallpaper actual)
./install.sh --themes

# Simular sin tocar nada
./install.sh --dry-run
```

Después de instalar:

```sh
i3-msg restart
```

### Instalación local

```sh
git clone --depth 1 https://github.com/Maurux01/i3dots.git
cd i3dots
./install.sh
```

### Opciones del instalador

| Opción | Descripción |
| --- | --- |
| `-h`, `--help` | Ayuda |
| `-n`, `--dry-run` | Simula sin escribir nada |
| `-y`, `--yes` | Acepta confirmaciones |
| `--deps` / `--no-deps` | Instala u omite paquetes |
| `--addons` / `--no-addons` | Instala u omite complementos |
| `--themes` / `--no-themes` | Instala u omite temas GRUB/SDDM |
| `--no-icons` | No aplica iconos/carpetas Papirus |
| `--home DIR` | Instala en otro HOME (pruebas) |
| `--repo/--ref` | Repo/rama a usar |
| `--wallpapers-repo/--ref` | Fuente de wallpapers |

Variables útiles: `I3DOTS_ADDONS`, `I3DOTS_THEMES`, `I3DOTS_THEME_FLAVOR` (default `mocha`), `I3DOTS_THEME_ACCENT` (default `mauve`), `I3DOTS_LINKER=stow|manual`.

### Complementos opcionales

Al final, el instalador puede instalar:
- [shell-workflow](https://github.com/Maurux01/shell-workflow) (`tmux,starship,cava,fastfetch,bashrc,randomizer`, sin tocar kitty).
- [omninvim](https://github.com/Maurux01/omninvim) (requiere Neovim 0.11.5+).

Ambos se ejecutan en modo no-sudo para no modificar el sistema.

---

## Keybinds principales

Modificador: **Super** (`Mod4`). `Alt` = `Mod1`.

| Teclas | Acción |
| --- | --- |
| `Super + Enter` / `Super + Shift + Enter` | Kitty / Kitty en `$HOME` |
| `Super + E` / `Super + B` | File manager / Browser |
| `Super + D` / `Alt + Tab` | Apps / ventanas (Rofi) |
| `Super + G` | Abrir proyecto git (Rofi) |
| `Super + T` | Sesiones tmux (Rofi) |
| `Super + V` | Historial clipboard (texto+imágenes) |
| `Super + I` | Menú Wi-Fi/Bluetooth |
| `Super + Shift + A` | Selector de audio (salida/mic) |
| `Super + W` | Selector de wallpaper (con miniaturas) |
| `Super + Shift + O` | Layout de monitores |
| `Super + X` | Power menu |
| `Super + L` | Bloquear pantalla (wallpaper sync) |
| `Super + N` / `Print` | Captura de área (copia+guarda) |
| `Super + Shift + N` | Captura con retardo |
| `Super + M` / `Shift + Print` | Captura pantalla completa |
| `Super + Ctrl + M` / `Ctrl + Print` | Captura pantalla actual |
| `Super + Shift + M` | Guardar captura completa |
| `Super + Shift + K` | Música TUI (`kew`) |
| `Super + Shift + T` | Nota rápida (`~/Documents/notes/inbox.md`) |
| `Super + minus` / `Super + Shift + minus` | Scratchpad mostrar / mover |
| `` Super + ` `` | Terminal scratchpad (dropdown) |
| `Super + H` / `Super + Shift + V` | Split horizontal / vertical |
| `Super + F` / `Super + R` | Fullscreen / resize |
| `Super + Space` / `Super + Shift + Space` | Foco tiling/floating / toggle floating |
| `Super + 1..0` | Ir a workspace |
| `Super + Shift + 1..0` | Mover ventana a workspace |
| `Super + Shift + Tab` | Workspace anterior |
| `Super + BackSpace` | Cerrar notificación |
| `Super + Shift + BackSpace` | Historial de notificaciones |
| `Super + Ctrl + BackSpace` | Pausar/reactivar notificaciones |
| `Super + Shift + F` | Modo foco (pausa notificaciones) |
| `Super + F8` | Perfil de energía |
| `Super + F9` | Night light |
| `Super + F10` | Modo café (anti-suspensión) |
| `Super + F1` | Cheatsheet |
| `Super + Shift + C/R/E` | Reload i3 / Restart i3 / Salir |

> En portapapeles (Rofi): `Alt+d` borra entrada, `Alt+Shift+d` limpia todo. En reloj Polybar: click alterna 24h/AM-PM, click derecho calendario.

---

## Flujo diario

- **Proyectos:** `Super+G` busca repos en `~/Documentos`, `~/Projects`, `~/dev`, `~/work`, `~/src` y abre en Kitty.
- **Clipboard:** watcher X11 guarda texto e imágenes; `Super+V` para recuperar.
- **Capturas:** Flameshot guarda en `~/Pictures/Screenshots/` y copia al portapapeles.
- **Monitores:** `Super+Shift+O` aplica layout (extend/mirror/laptop/external) y relanza Polybar.
- **Lock/boot sync:** `Super+L` usa el wallpaper actual. Al cambiar wallpaper (`Super+W`), se sincroniza lockscreen y también GRUB/SDDM automáticamente (vía `sync-boot-wallpaper.sh` + regla sudoers instalada por `apply-boot-themes.sh`).
- **Salud:** `~/.local/bin/i3dots-doctor.sh` revisa dependencias y estado.

---

## Estructura (Stow)

| Paquete | Destino |
| --- | --- |
| `src/i3/` | `~/.config/i3/config` |
| `src/polybar/` | `~/.config/polybar/{config.ini,launch.sh,os-icon.sh}` |
| `src/kitty/` | `~/.config/kitty/kitty.conf` |
| `src/rofi/` | `~/.config/rofi/config.rasi` |
| `src/dunst/` | `~/.config/dunst/dunstrc` |
| `src/cliphist/` | `~/.config/cliphist/config` |
| `src/gtk-3.0/`, `src/gtk-4.0/` | settings GTK |
| `src/fontconfig/` | `~/.config/fontconfig/fonts.conf` |
| `src/qt5ct/` | `~/.config/qt5ct/qt5ct.conf` |
| `src/xprofile/` | `~/.xprofile` (Qt theme env) |
| `src/scripts/` | `~/.local/bin/*.sh` |
| `src/xinitrc/` | `~/.xinitrc` |

Paquetes:
- Base: `packages/essential.txt` (Arch) / `packages/apt.txt` (Debian/Ubuntu)
- Opcionales: `packages/aur.txt` / `packages/apt-extra.txt`
- CLI dev opcional: `packages/dev.txt` / `packages/apt-dev.txt`

---

## Personalización

- **Terminal/browser/files:** variables en `src/i3/.config/i3/config` (`$terminal`, `$browser`, `$filemanager`).
- **File manager:** `open-filemanager.sh` detecta nemo/thunar/nautilus/pcmanfm; puedes forzar con `FILEMANAGER=thunar`.
- **Wallpaper:** `Super+W` o `~/.local/bin/wallpaper-picker.sh --random|--next|--prev|--sync`.
- **GRUB/SDDM:** `~/.local/bin/apply-boot-themes.sh --wallpaper <img> --flavor mocha --accent mauve`.
- **Monitores:** `~/.local/bin/monitor-layout.sh menu|auto|extend-right|mirror|...`
- **Polybar:** `src/polybar/.config/polybar/` (ícono distro por `os-icon.sh`, override con `POLYBAR_OS_ICON`).
- **Batería:** ajusta `BAT1`/`ACAD` en `src/polybar/.config/polybar/config.ini` según `/sys/class/power_supply`.
- **Iconos:** `~/.local/bin/apply-icons.sh` (Papirus + Catppuccin folders).

---

## Verificación y problemas comunes

```sh
~/.local/bin/i3dots-doctor.sh
```

- **Polybar no aparece:** revisa `~/.cache/polybar.log` y `xrandr --query`.
- **Sin notificaciones de scripts:** instala `libnotify-bin` (Debian) / `libnotify` (Arch).
- **Clipboard no guarda:** verifica `pgrep -af cliphist-watch` y que existan `xclip` + `cliphist`.
- **Super+E no abre archivos:** instala `nemo` o `thunar`, o define `FILEMANAGER`.
- **Sin audio en barra:** instala `pipewire-pulse`/PipeWire.
- **Glifos raros:** confirma Nerd Font (`fc-match monospace`).

---

## Desinstalar

```sh
curl -fsSL https://raw.githubusercontent.com/Maurux01/i3dots/main/uninstall.sh | bash
```

O desde el repo:

```sh
./uninstall.sh
```

Restaura backups y elimina symlinks gestionados por i3dots.

## Licencia

[MIT](LICENSE)
