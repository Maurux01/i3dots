# i3dots


[![i3](https://img.shields.io/badge/i3wm-556677?style=for-the-badge&logo=i3wm&logoColor=white)](https://i3wm.org/)
[![MIT](https://img.shields.io/badge/MIT-cba6f7?style=for-the-badge)](LICENSE)

**Dotfiles modulares para i3wm con kitty, Polybar en cada monitor, historial de
portapapeles (cliphist), capturas (flameshot) y flujo diario para coder
(proyectos, scratchpad, layouts de monitor, notas).** Un solo launcher (rofi),
sin compositor, sin blur y sin animaciones. Paleta
[Catppuccin Mocha](https://catppuccin.com/) en i3, kitty, rofi, dunst, polybar y
wallpaper, con JetBrains Mono Nerd Font.

La instalación se gestiona con **GNU Stow** (con fallback a symlinks), es
idempotente y hace backups con timestamp antes de tocar nada. El instalador
detecta `pacman` o `apt-get` e instala las dependencias del WM automáticamente
cuando se ejecuta por `curl`.

Los wallpapers **no se guardan en este repo**: se descargan con `curl` desde
[Maurux01/wallapapers4rice](https://github.com/Maurux01/wallapapers4rice)
durante la instalación y se pueden rotar con `Super + W`.

Al final de la instalación se pregunta (una vez por complemento) si quieres
instalar [shell-workflow](https://github.com/Maurux01/shell-workflow) y
[omninvim](https://github.com/Maurux01/omninvim). Ambos se bajan por `curl` y
se ejecutan desde su repo extraído. A `shell-workflow` se le pasa
`--only=tmux,starship,cava,fastfetch,bashrc,randomizer` para que **no pise
`~/.config/kitty/kitty.conf`**, que i3dots ya gestiona con Stow. Ambos se
ejecutan con `--no-sudo`: no actualizan el sistema ni instalan paquetes con
`sudo`, solo copian configs y lo que va en `$HOME`. `omninvim` requiere Neovim
0.11.5+ en el PATH (por ejemplo en `~/.local/bin`) y puede tardar varios
minutos en sincronizar plugins y LSP.

---

## Instalación en un comando

```sh
curl -fsSL https://raw.githubusercontent.com/Maurux01/i3dots/main/install.sh | bash
```

Ese comando clona el repo en `~/.local/share/i3dots`, instala los paquetes
esenciales (`packages/essential.txt` en Arch, `packages/apt.txt` en
Debian/Ubuntu/Pop!_OS) y los opcionales (`packages/aur.txt` /
`packages/apt-extra.txt`), y luego enlaza los dotfiles. Los paquetes requieren
`sudo`; si no los quieres instalar:

```sh
curl -fsSL https://raw.githubusercontent.com/Maurux01/i3dots/main/install.sh \
  | bash -s -- --no-deps
```

Tras la instalación:

```sh
i3-msg restart
```

(o cierra sesión y vuelve a entrar para que arranquen i3, Polybar y dunst).

### Desde un clon local

```sh
git clone --depth 1 https://github.com/Maurux01/i3dots.git
cd i3dots
./install.sh
```

En modo local el instalador pregunta antes de instalar paquetes; usa `--deps`
para forzar la instalación o `--no-deps` para omitirla.

### Opciones del instalador

| Opción | Descripción |
| --- | --- |
| `-h`, `--help` | Ayuda |
| `-n`, `--dry-run` | Simula sin escribir nada (muestra los comandos de paquetes) |
| `-y`, `--yes` | Acepta confirmaciones |
| `--deps` | Fuerza la instalación de dependencias (por `curl` ya viene activo) |
| `--no-deps` | No instala ni pregunta por paquetes |
| `--no-icons` | No aplica iconos/carpetas Catppuccin (Papirus) |
| `--addons` | Instala shell-workflow y omninvim sin preguntar |
| `--no-addons` | No instala ni pregunta por los complementos |
| `--themes` | Instala temas Catppuccin para GRUB/SDDM (usa wallpaper actual) |
| `--no-themes` | No instala ni pregunta por temas GRUB/SDDM |
| `--home DIR` | Instala en otro `$HOME` (pruebas) |
| `--repo USER/REPO` | Repositorio a descargar, o ruta local (por defecto `Maurux01/i3dots`) |
| `--ref REF` | Rama o tag distinto de `main` |
| `--wallpapers-repo USER/REPO` | Repo fuente de wallpapers |
| `--wallpapers-ref REF` | Rama/tag del repo de wallpapers |

Variables: `I3DOTS_REPO`, `I3DOTS_REF`, `I3DOTS_ARCHIVE_URL`,
`I3DOTS_LINKER=stow|manual`, `I3DOTS_WALLPAPERS_REPO`,
`I3DOTS_WALLPAPERS_REF`, `I3DOTS_WALLPAPERS_ARCHIVE_URL`,
`I3DOTS_ADDONS=ask|yes|no` y `XDG_DATA_HOME`.

Sin terminal (por ejemplo en CI), la pregunta de complementos se omite con un
aviso; usa `--addons` o `I3DOTS_ADDONS=yes` para forzarlos.

Prueba aislada:

```sh
./install.sh --no-deps --no-icons --home /tmp/i3dots-test --dry-run
./install.sh --no-deps --no-icons --home /tmp/i3dots-test
./uninstall.sh --yes --home /tmp/i3dots-test
```

---

## Desinstalación en un comando

```sh
curl -fsSL https://raw.githubusercontent.com/Maurux01/i3dots/main/uninstall.sh | bash
```

Si stdin no es interactivo, el desinstalador asume la confirmación; para revisar
antes:

```sh
curl -fsSL https://raw.githubusercontent.com/Maurux01/i3dots/main/uninstall.sh \
  | bash -s -- --dry-run
```

Desde un clon:

```sh
./uninstall.sh
```

| Opción | Descripción |
| --- | --- |
| `-h`, `--help` | Ayuda |
| `-n`, `--dry-run` | Muestra qué haría |
| `-y`, `--yes` | Sin confirmación |
| `--purge` | Borra también los backups |
| `--home DIR` | Desinstala en otro `$HOME` (pruebas) |

El desinstalador ejecuta `stow -D`, restaura los archivos anteriores desde
`~/.local/share/i3dots-state/backups/<timestamp>/` y elimina los enlaces creados.
Si la instalación fue por `curl`, borra `~/.local/share/i3dots` después de limpiar.

---

## Flujo diario (coder)

- **Proyectos:** `Super + G` busca repos git (`~/Documentos|Projects|dev|work|src`) y abre el seleccionado en Kitty.
- **Scratchpad:** `Super + minus` muestra/oculta; `Super + Shift + minus` envía la ventana actual al scratchpad.
- **Portapapeles:** `Super + V` historial con rofi (`Alt+d` borra entrada, `Alt+Shift+d` limpia todo).
- **Capturas:** flameshot copia al portapapeles y guarda en `~/Pictures/Screenshots/` (`screenshot.sh`).
- **Monitores:** `Super + Shift + O` cambia layout (extend/mirror/laptop/external) y relanza Polybar.
- **Red/Audio:** `Super + I` menú Wi-Fi/Bluetooth; `Super + Shift + A` selector de salida/mic.
- **Notificaciones:** cerrar/historial/pausar con dunstctl; `Super + Shift + F` activa modo foco.
- **Notas rápidas:** `Super + Shift + T` abre `~/Documents/notes/inbox.md`.
- **Lock:** `Super + L` bloquea con i3lock usando el wallpaper actual (Catppuccin).
- **Tmux:** `Super + T` lista/adjunta/crea sesiones.
- **Energía/pantalla:** `Super + F8` perfil de energía, `Super + F9` night light, `Super + F10` modo café.
- **Barra:** click en reloj alterna 24h/AM-PM y click derecho muestra calendario; click en batería muestra detalle; scroll en volumen y click medio mutea mic.
- **Calidad de vida:** cursor se oculta al inactividad (`unclutter`), aviso de deps faltantes al inicio, tema Qt (`qt5ct`).
- **Boot themes:** `apply-boot-themes.sh` instala Catppuccin en GRUB y SDDM usando el mismo wallpaper del escritorio (Mocha/Mauve por defecto).
- **Diagnóstico:** `~/.local/bin/i3dots-doctor.sh` verifica dependencias y estado.
- **Cheatsheet:** `Super + F1`.

## Qué instala

Cada subdirectorio de `src/` es un paquete Stow que replica rutas relativas a
`$HOME`:

| Paquete Stow | Destino |
| --- | --- |
| `src/i3/` | `~/.config/i3/config` |
| `src/kitty/` | `~/.config/kitty/kitty.conf` |
| `src/polybar/` | `~/.config/polybar/{config.ini,launch.sh,os-icon.sh}` (una barra por monitor) |
| `src/cliphist/` | `~/.config/cliphist/config` (historial del portapapeles) |
| `src/rofi/` | `~/.config/rofi/config.rasi` (único launcher; no se instala wofi) |
| `src/dunst/` | `~/.config/dunst/dunstrc` |
| `src/gtk-3.0/`, `src/gtk-4.0/` | `~/.config/gtk-*/settings.ini` |
| `src/fontconfig/` | `~/.config/fontconfig/fonts.conf` |
| `src/scripts/` | `~/.local/bin/*.sh` |
| `src/xinitrc/` | `~/.xinitrc` |

Además, `install.sh` descarga wallpapers desde
`https://github.com/Maurux01/wallapapers4rice` a `~/.config/wallpapers/` (no se
versionan en este repo). `wallpaper-picker.sh` permite elegir/rotar (`--random`,
`--next`, `--prev`, `--sync`).

Los archivos quedan como symlinks hacia el checkout. Puedes gestionarlos a mano
con `stow -d src -t ~ -R .` / `stow -d src -t ~ -D .`. El estado de la
instalación vive en `~/.local/share/i3dots-state/` (separado del checkout).

Paquetes requeridos: los de [`packages/essential.txt`](packages/essential.txt)
en Arch o [`packages/apt.txt`](packages/apt.txt) en Debian/Ubuntu/Pop!_OS.
Opcionales: [`packages/aur.txt`](packages/aur.txt) o
[`packages/apt-extra.txt`](packages/apt-extra.txt). Herramientas CLI de coder
(opcionales): [`packages/dev.txt`](packages/dev.txt) /
[`packages/apt-dev.txt`](packages/apt-dev.txt). Polybar >= 3.7 (módulo
`internal/tray`).

Instalación manual en Arch:

```sh
sudo pacman -S --needed $(grep -Ev '^[[:space:]]*(#|$)' packages/essential.txt)
yay -S --needed $(grep -Ev '^[[:space:]]*(#|$)' packages/aur.txt | awk '{print $1}')
```

Instalación manual en Debian/Ubuntu/Pop!_OS:

```sh
sudo apt-get update
sudo apt-get install -y --no-install-recommends \
  $(grep -Ev '^[[:space:]]*(#|$)' packages/apt.txt)
sudo apt-get install -y --no-install-recommends \
  $(grep -Ev '^[[:space:]]*(#|$)' packages/apt-extra.txt)
```

---

## Keybinds

Modificador: **Super**. `Mod1` = Alt.

| Teclas | Acción |
| --- | --- |
| `Super + Enter` / `Shift + Enter` | kitty / kitty en `$HOME` |
| `Super + E`, `Super + B` | File manager (nemo/thunar/...), Brave |
| `Super + Shift + K` | Reproductor de música TUI (`kew`) |
| `Super + D`, `Alt + Tab` | rofi: apps / ventanas |
| `Super + G` | rofi: abrir proyecto git en kitty |
| `Super + T` | rofi: sesiones tmux (attach/new) |
| `Super + I` | rofi: Wi-Fi / Bluetooth / conexiones |
| `Super + Shift + A` | rofi: selector de salida/micrófono de audio |
| `Super + V` | Historial del portapapeles (cliphist + rofi) |
| `Super + O`, `Super + P`, `Super + W`, `Super + X` | SSH, calc, wallpaper, energía |
| `Super + N`, `Print` | flameshot: área anotable |
| `Super + Shift + N` | flameshot: área con retardo de 3 s |
| `Super + M`, `Shift + Print` | flameshot: pantalla completa al portapapeles |
| `Super + Ctrl + M`, `Ctrl + Print` | flameshot: pantalla actual al portapapeles |
| `Super + Shift + M` | flameshot: pantalla completa a `~/Pictures/Screenshots/` |
| `Super + Shift + O` | Layout de monitores (xrandr + rofi) |
| `Super + F1` | Cheatsheet de keybinds |
| `Super + Shift + T` | Nota rápida (`~/Documents/notes/inbox.md`) |
| `Super + Shift + F` | Modo foco (pausa/reactiva notificaciones) |
| `Super + F8` | Perfil de energía (powerprofilesctl) |
| `Super + F9` | Night light toggle (cálido/normal) |
| `Super + F10` | Modo café toggle (evita suspensión/pantalla) |
| `Super + L` / `Super + Shift + L` | Bloquear pantalla (wallpaper sync) |
| `Super + [1..9,0]` / `Shift + ...` | Ir / mover a workspace |
| `Super + H`, `Super + Shift + V` | Split horizontal / vertical |
| `Super + F`, `Super + R`, `Super + Space`, `Super + Shift + Space` | Fullscreen, resize, foco, floating |
| `Super + minus` / `Super + Shift + minus` | Scratchpad: mostrar / mover ventana |
| `` Super + ` `` | Terminal scratchpad (dropdown) |
| `Super + BackSpace` | Cerrar notificación (dunst) |
| `Super + Shift + BackSpace` | Historial de notificaciones (dunst) |
| `Super + Ctrl + BackSpace` | Pausar/reactivar notificaciones |
| `Super + Shift + C/R/E` | Reload i3, restart i3, salir |
| `XF86Audio*`, `XF86MonBrightness*` | Volumen, mute, media, brillo |

---

## Personalización

- Terminal, navegador y gestor: variables `$terminal`, `$browser` y
  `$filemanager` en `src/i3/.config/i3/config` (`$filemanager` usa
  `~/.local/bin/open-filemanager.sh` y detecta nemo/thunar/nautilus/pcmanfm).
- Diagnóstico rápido: `~/.local/bin/i3dots-doctor.sh` (dependencias y estado).
- Colores: variables Catppuccin en i3, `[colors]` de Polybar y paleta de kitty.
- Wallpapers: se bajan del repo externo en la instalación; usa `Super + W` para elegir, o `~/.local/bin/wallpaper-picker.sh --sync|--random|--next|--prev`.
- Batería: ajusta `BAT1`/`ACAD` en `[module/battery]` del Polybar config según
  `/sys/class/power_supply`.
- Barra: `launch.sh` lanza **una barra por monitor conectado**; el systray queda
  solo en el monitor `primary`. El ícono de distro se detecta con
  `~/.config/polybar/os-icon.sh` (override con `POLYBAR_OS_ICON=""`). La barra
  no muestra título de ventana (diseño limpio).
- Portapapeles: `cliphist-watch.sh` guarda texto e imágenes del portapapeles X11
  en cliphist; `Super + V` abre el historial en rofi (`Alt + d` borra la
  entrada, `Alt + Shift + d` vacía todo). Ajusta límites en
  `~/.config/cliphist/config`.
- Capturas: **flameshot** (X11, anotación/retardo/clipboard). `~/.local/bin/screenshot.sh {area|full|delay|save}`.
  Las capturas al portapapeles también quedan en el historial de cliphist.
- Monitores: `Super + Shift + O` abre layouts rápidos (`xrandr`) y relanza Polybar.
- Proyectos: `Super + G` busca repos git en `~/Documentos|Projects|dev|work|src` y abre kitty ahí.
- Scratchpad: `Super + minus` / `Super + Shift + minus` (terminal/ventana rápida).
- Notificaciones: `dunstctl` por keybind (cerrar/historial/pausar) y modo foco (`Super + Shift + F`).
- Launcher: **rofi** es el único menú (`Super + D`, `Alt + Tab`, `Super + V`,
  `Super + G`, `Super + Shift + O`, menú de la barra); no se instala ni configura wofi.
- Red/Bluetooth: si están instalados, `nm-applet` y `blueman-applet` se inician
  automáticamente y aparecen en la systray de Polybar.
- Fuentes: `JetBrainsMono Nerd Font` se fija como `monospace` en
  `src/fontconfig/.config/fontconfig/fonts.conf`. Tras cambiarla: `fc-cache -f`.
- Iconos: `I3DOTS_ACCENT=blue I3DOTS_FLAVOR=latte ~/.local/bin/apply-icons.sh`.
- Neovim: su config vive en otro repo; aquí sólo se garantizan fuente y terminal.

Tras editar cualquier config: `i3-msg reload` y `~/.config/polybar/launch.sh`.

---

## Verificación rápida

```sh
~/.local/bin/i3dots-doctor.sh
```

Comprueba binarios, symlinks y procesos clave (polybar, dunst, cliphist-watch).

## Solución de problemas

- **Polybar no aparece**: revisa `~/.cache/polybar.log` y `xrandr --query`.
  `launch.sh` lanza una barra por monitor conectado; si no detecta ninguno,
  usa la detección automática de Polybar. El systray solo se muestra en el
  monitor principal para evitar conflictos.
- **Sin sonido en la barra**: instala `pipewire-pulse`.
- **Sin notificaciones de scripts**: instala `libnotify-bin` (Debian) o
  `libnotify` (Arch); los scripts usan fallback a `dunstify`.
- **`Super+E` no abre nada**: instala `nemo` o `thunar`, o define
  `FILEMANAGER=thunar`.
- **Portapapeles vacío**: verifica `pgrep -af cliphist-watch` y que exista
  `~/.local/bin/cliphist-watch.sh`; instala `xclip` + `cliphist`.
- **Glifos raros**: `fc-match monospace` debe devolver `JetBrainsMono Nerd Font`.
- **Carpetas sin colorear**: instala `papirus-icon-theme` y
  `papirus-folders-catppuccin-git` (AUR), luego ejecuta `~/.local/bin/apply-icons.sh`.
- **Volver al estado anterior**: ejecuta el desinstalador; los backups están en
  `~/.local/share/i3dots-state/backups/`.

---

## Estructura

```text
i3dots/
├── install.sh
├── uninstall.sh
├── LICENSE
├── README.md
├── packages/
│   ├── essential.txt       # Arch (pacman)
│   ├── aur.txt             # Arch (yay/paru)
│   ├── apt.txt             # Debian/Ubuntu/Pop!_OS
│   └── apt-extra.txt       # Debian/Ubuntu/Pop!_OS (opcionales)
├── scripts/
│   ├── common.sh
│   └── stow.sh
└── src/
    ├── i3/.config/i3/config
    ├── kitty/.config/kitty/kitty.conf
    ├── polybar/.config/polybar/{config.ini,launch.sh}
    ├── rofi/.config/rofi/config.rasi
    ├── dunst/.config/dunst/dunstrc
    ├── gtk-3.0/.config/gtk-3.0/settings.ini
    ├── gtk-4.0/.config/gtk-4.0/settings.ini
    ├── fontconfig/.config/fontconfig/fonts.conf
    ├── scripts/.local/bin/*.sh
    └── xinitrc/.xinitrc
```

---

Créditos: keybinds inspirados en
[Justus0405/i3wm-dotfiles](https://github.com/Justus0405/i3wm-dotfiles), paleta
[Catppuccin](https://catppuccin.com/) y fuente
[JetBrains Mono + Nerd Fonts](https://www.nerdfonts.com/).
Licencia [MIT](LICENSE). Copyright © 2026 Maurux01.
