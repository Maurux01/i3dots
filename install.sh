#!/usr/bin/env bash
#
# i3dots · instalador modular e idempotente.
#
# Modos de ejecución:
#   1) Clon local:        ./install.sh [opciones]
#   2) Un comando curl:   curl -fsSL https://raw.githubusercontent.com/Maurux01/i3dots/main/install.sh | bash
#
# Si viene por curl, clona el repo en ~/.local/share/i3dots (persistente),
# instala las dependencias del WM (pacman o apt-get, salvo --no-deps) y desde
# ahí enlaza los dotfiles con GNU Stow. Antes de enlazar reserva un backup con
# timestamp de cualquier archivo que ya exista en $HOME.
#
set -Eeuo pipefail

# -----------------------------------------------------------------------------
# Configurable en la cabecera (o con variables de entorno)
# -----------------------------------------------------------------------------
REPO="${I3DOTS_REPO:-Maurux01/i3dots}"
DOCS_REPO="$REPO"
REF="${I3DOTS_REF:-main}"
ARCHIVE_URL="${I3DOTS_ARCHIVE_URL:-https://github.com/${REPO}/archive/${REF}.tar.gz}"
MANAGED_MARKER=".i3dots-managed"

WALLPAPERS_REPO="${I3DOTS_WALLPAPERS_REPO:-Maurux01/wallapapers4rice}"
WALLPAPERS_REF="${I3DOTS_WALLPAPERS_REF:-main}"
WALLPAPERS_ARCHIVE_URL="${I3DOTS_WALLPAPERS_ARCHIVE_URL:-https://github.com/${WALLPAPERS_REPO}/archive/${WALLPAPERS_REF}.tar.gz}"

TARGET_HOME="${HOME}"
HOME_MODE=0
DEPS="ask"          # ask | yes | no
ADDONS_MODE="${I3DOTS_ADDONS:-ask}"   # ask | yes | no (complementos vía curl)
THEMES_MODE="${I3DOTS_THEMES:-ask}"   # ask | yes | no (temas GRUB/SDDM)
THEMES_FLAVOR="${I3DOTS_THEME_FLAVOR:-mocha}"
THEMES_ACCENT="${I3DOTS_THEME_ACCENT:-mauve}"
ICONS=1
DRY_RUN=0
ASSUME_YES=0
REMOTE=0
AUTO_SKIPPED_DEPS=0
TMP_DIR=""

# -----------------------------------------------------------------------------
# Logging mínimo (disponible antes de descargar scripts/common.sh)
# -----------------------------------------------------------------------------
if [[ -t 1 ]]; then
  C_RESET=$'\033[0m'; C_BOLD=$'\033[1m'; C_BLUE=$'\033[34m'
  C_GREEN=$'\033[32m'; C_YELLOW=$'\033[33m'; C_RED=$'\033[31m'
else
  C_RESET=''; C_BOLD=''; C_BLUE=''; C_GREEN=''; C_YELLOW=''; C_RED=''
fi

info() { printf '%s[*]%s %s\n' "$C_BLUE"   "$C_RESET" "$*"; }
ok()   { printf '%s[+]%s %s\n' "$C_GREEN"  "$C_RESET" "$*"; }
warn() { printf '%s[!]%s %s\n' "$C_YELLOW" "$C_RESET" "$*" >&2; }
die()  { printf '%s[x]%s %s\n' "$C_RED"    "$C_RESET" "$*" >&2; exit 1; }

confirm() {
  local question="$1" reply
  [[ $ASSUME_YES -eq 1 ]] && return 0
  [[ -t 0 ]] || return 1
  read -r -p "${question} [s/N] " reply || return 1
  [[ "$reply" =~ ^[sSyY] ]]
}

usage() {
  cat <<EOF
${C_BOLD}i3dots${C_RESET} · instalador de dotfiles i3

Uso:
  ./install.sh [opciones]
  curl -fsSL https://raw.githubusercontent.com/${REPO}/${REF}/install.sh | bash -s -- [opciones]

Opciones:
  -h, --help        Muestra esta ayuda
  -n, --dry-run     Simula la instalación sin escribir nada
  -y, --yes         No pide confirmaciones
      --deps        Fuerza la instalación de dependencias (pacman/apt-get)
      --no-deps     No instala paquetes (ni pregunta)
      --no-icons    No aplica iconos/carpetas Catppuccin (Papirus)
      --addons      Instala los complementos (shell-workflow, omninvim) sin preguntar
      --no-addons   No instala ni pregunta por los complementos
      --themes      Instala temas Catppuccin para GRUB/SDDM (usa wallpaper de i3dots)
      --no-themes   No instala ni pregunta por temas GRUB/SDDM
      --home DIR    Instala en DIR en lugar de \$HOME (útil para pruebas)
      --repo USER/REPO   Repositorio a descargar, o ruta local (por defecto ${REPO})
      --ref REF     Rama o tag a descargar (por defecto ${REF})
      --wallpapers-repo USER/REPO  Repo de wallpapers (por defecto ${WALLPAPERS_REPO})
      --wallpapers-ref REF         Rama/tag de wallpapers (por defecto ${WALLPAPERS_REF})

Variables de entorno:
  I3DOTS_REPO, I3DOTS_REF   Equivalen a --repo y --ref
  I3DOTS_ARCHIVE_URL        URL alternativa del .tar.gz (testing/forks)
  I3DOTS_LINKER             Fuerza 'stow' o 'manual' (por defecto se autodetecta)
  I3DOTS_WALLPAPERS_REPO, I3DOTS_WALLPAPERS_REF   Repo/ref de wallpapers
  I3DOTS_WALLPAPERS_ARCHIVE_URL                   URL alternativa del .tar.gz de wallpapers
  I3DOTS_ADDONS             ask | yes | no para los complementos (por defecto ask)
  I3DOTS_THEMES             ask | yes | no para temas GRUB/SDDM (por defecto ask)
  I3DOTS_THEME_FLAVOR       Catppuccin flavor para GRUB/SDDM (por defecto mocha)
  I3DOTS_THEME_ACCENT       Acento Catppuccin para SDDM (por defecto mauve)
  XDG_DATA_HOME             Dónde vive el estado y el checkout persistente
EOF
}

while (($#)); do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    -n|--dry-run) DRY_RUN=1 ;;
    -y|--yes) ASSUME_YES=1; ADDONS_MODE="yes" ;;
    --deps) DEPS="yes" ;;
    --no-deps) DEPS="no" ;;
    --no-icons) ICONS=0 ;;
    --addons) ADDONS_MODE="yes" ;;
    --no-addons) ADDONS_MODE="no" ;;
    --themes) THEMES_MODE="yes" ;;
    --no-themes) THEMES_MODE="no" ;;
    --home) shift; (($#)) || die "--home necesita una ruta"; TARGET_HOME="$1"; HOME_MODE=1 ;;
    --repo) shift; (($#)) || die "--repo necesita USER/REPO"; REPO="$1"
            ARCHIVE_URL="https://github.com/${REPO}/archive/${REF}.tar.gz" ;;
    --ref) shift; (($#)) || die "--ref necesita una rama o tag"; REF="$1"
           ARCHIVE_URL="https://github.com/${REPO}/archive/${REF}.tar.gz" ;;
    --wallpapers-repo) shift; (($#)) || die "--wallpapers-repo necesita USER/REPO"; WALLPAPERS_REPO="$1"
            WALLPAPERS_ARCHIVE_URL="https://github.com/${WALLPAPERS_REPO}/archive/${WALLPAPERS_REF}.tar.gz" ;;
    --wallpapers-ref) shift; (($#)) || die "--wallpapers-ref necesita una rama o tag"; WALLPAPERS_REF="$1"
           WALLPAPERS_ARCHIVE_URL="https://github.com/${WALLPAPERS_REPO}/archive/${WALLPAPERS_REF}.tar.gz" ;;
    --) shift; break ;;
    *) die "Opción desconocida: $1 (usa --help)" ;;
  esac
  shift
done

[[ -d "$REPO" ]] && DOCS_REPO="Maurux01/i3dots"

[[ -d "$TARGET_HOME" ]] || die "El directorio de destino no existe: $TARGET_HOME"
TARGET_HOME="$(cd -- "$TARGET_HOME" && pwd -P)"

if (( HOME_MODE )); then
  DATA_HOME="$TARGET_HOME/.local/share"
else
  DATA_HOME="${XDG_DATA_HOME:-$TARGET_HOME/.local/share}"
fi
CHECKOUT_DIR="$DATA_HOME/i3dots"

TMP_DIR="$(mktemp -d)"
cleanup() { [[ -n "$TMP_DIR" && -d "$TMP_DIR" ]] && rm -rf -- "$TMP_DIR"; }
trap cleanup EXIT

# -----------------------------------------------------------------------------
# Detección de ejecución remota y obtención del checkout persistente
# -----------------------------------------------------------------------------
SOURCE_PATH="${BASH_SOURCE[0]-}"
if [[ -z "$SOURCE_PATH" || "$SOURCE_PATH" == "bash" || "$SOURCE_PATH" == "-" || \
      "$SOURCE_PATH" == "/dev/stdin" || ! -f "$SOURCE_PATH" ]]; then
  REMOTE=1
fi

fetch_remote_repo() {
  local extracted="" dir clone_url="$REPO"
  [[ -d "$clone_url" ]] || clone_url="https://github.com/${REPO}.git"
  if [[ -d "$CHECKOUT_DIR/.git" ]]; then
    info "Reutilizando checkout existente en $CHECKOUT_DIR"
  else
    if [[ -e "$CHECKOUT_DIR" ]] && [[ -z "$(find "$CHECKOUT_DIR" -mindepth 1 -print -quit 2>/dev/null)" ]]; then
      rmdir -- "$CHECKOUT_DIR" 2>/dev/null || true
    fi
    [[ ! -e "$CHECKOUT_DIR" ]] || die "$CHECKOUT_DIR existe y no es un checkout de i3dots"

    mkdir -p -- "$(dirname -- "$CHECKOUT_DIR")"
    if command -v git >/dev/null 2>&1; then
      info "Clonando ${REPO}@${REF} en $CHECKOUT_DIR"
      git clone --depth 1 --branch "$REF" "$clone_url" "$CHECKOUT_DIR" \
        || die "No se pudo clonar ${REPO}@${REF}"
    else
      info "git no disponible: descargando archivo de ${REPO}@${REF}"
      command -v curl >/dev/null 2>&1 || die "Necesitas git o curl para la instalación por pipe"
      command -v tar  >/dev/null 2>&1 || die "Necesitas tar para la instalación por pipe"
      curl -fsSL --retry 3 "$ARCHIVE_URL" -o "$TMP_DIR/i3dots.tar.gz" \
        || die "No se pudo descargar $ARCHIVE_URL"
      mkdir -p -- "$TMP_DIR/unpack"
      tar -xzf "$TMP_DIR/i3dots.tar.gz" -C "$TMP_DIR/unpack" \
        || die "No se pudo descomprimir el archivo descargado"
      extracted="$(find "$TMP_DIR/unpack" -mindepth 1 -maxdepth 2 -type d \
        \( -name 'i3dots-*' -o -name src \) -print -quit)"
      [[ -n "$extracted" ]] || die "No encontré el contenido del repo en el archivo"
      dir="$extracted"
      [[ "$(basename -- "$dir")" == "src" ]] && dir="$(dirname -- "$dir")"
      mv -- "$dir" "$CHECKOUT_DIR"
    fi
  fi
  [[ -d "$CHECKOUT_DIR/src" ]] || die "Falta src/ en $CHECKOUT_DIR"
  printf 'checkout gestionado por i3dots: %s\n' "$(date -Is)" > "$CHECKOUT_DIR/$MANAGED_MARKER"
}

if (( REMOTE )) && [[ "$DEPS" == "ask" ]]; then
  DEPS="yes"
fi

if (( REMOTE )); then
  fetch_remote_repo
  REPO_ROOT="$CHECKOUT_DIR"
  INSTALL_MODE="remote"
else
  SCRIPT_DIR="$(cd -- "$(dirname -- "$SOURCE_PATH")" && pwd -P)"
  REPO_ROOT="$SCRIPT_DIR"
  [[ -f "$REPO_ROOT/install.sh" && -d "$REPO_ROOT/src" ]] \
    || die "Ejecuta install.sh desde la raíz del repo"
  INSTALL_MODE="local"
  if [[ "$REPO_ROOT" == "$CHECKOUT_DIR" && -f "$REPO_ROOT/$MANAGED_MARKER" ]]; then
    INSTALL_MODE="remote"
  fi
  info "Instalando desde $REPO_ROOT"
fi

[[ -f "$REPO_ROOT/scripts/common.sh" ]] || die "Falta scripts/common.sh en $REPO_ROOT"
# shellcheck source=scripts/common.sh
source "$REPO_ROOT/scripts/common.sh"
# shellcheck source=scripts/stow.sh
source "$REPO_ROOT/scripts/stow.sh"

compute_state_paths
SRC_DIR="$REPO_ROOT/src"
if command -v pacman >/dev/null 2>&1; then
  PM=pacman
  PKGS_FILE="$REPO_ROOT/packages/essential.txt"
  EXTRA_FILE="$REPO_ROOT/packages/aur.txt"
elif command -v apt-get >/dev/null 2>&1; then
  PM=apt
  PKGS_FILE="$REPO_ROOT/packages/apt.txt"
  EXTRA_FILE="$REPO_ROOT/packages/apt-extra.txt"
else
  PM=unknown
  PKGS_FILE="$REPO_ROOT/packages/essential.txt"
  EXTRA_FILE="$REPO_ROOT/packages/aur.txt"
fi
[[ -f "$PKGS_FILE" ]] || warn "No encontré el listado de paquetes; se omitirán las dependencias"

LINKER="$(detect_linker)"
STAMP="$(date +%Y%m%d-%H%M%S)"

# -----------------------------------------------------------------------------
# Dependencias opcionales
# -----------------------------------------------------------------------------
package_names() {
  local file="$1"
  [[ -f "$file" ]] || return 0
  grep -Ev '^[[:space:]]*(#|$)' "$file" | awk '{print $1}' | awk 'NF' || true
}

aur_helper() {
  local helper
  for helper in paru yay trizen; do
    command -v "$helper" >/dev/null 2>&1 && { printf '%s\n' "$helper"; return 0; }
  done
  return 1
}

wallpaper_target_dir() {
  printf '%s\n' "${XDG_CONFIG_HOME:-$TARGET_HOME/.config}/wallpapers"
}

sync_wallpapers() {
  local dest extracted dir
  dest="$(wallpaper_target_dir)"

  if (( DRY_RUN )); then
    info "[simulación] wallpapers desde ${WALLPAPERS_REPO}@${WALLPAPERS_REF} -> $dest"
    return 0
  fi

  command -v curl >/dev/null 2>&1 || { warn "curl no disponible; no se descargaron wallpapers"; return 0; }
  command -v tar  >/dev/null 2>&1 || { warn "tar no disponible; no se descargaron wallpapers"; return 0; }

  mkdir -p -- "$dest"
  info "Descargando wallpapers desde ${WALLPAPERS_REPO}@${WALLPAPERS_REF}"
  curl -fsSL --retry 3 "$WALLPAPERS_ARCHIVE_URL" -o "$TMP_DIR/wallpapers.tar.gz" \
    || { warn "No se pudo descargar wallpapers desde $WALLPAPERS_ARCHIVE_URL"; return 0; }

  mkdir -p -- "$TMP_DIR/wallpapers-unpack"
  tar -xzf "$TMP_DIR/wallpapers.tar.gz" -C "$TMP_DIR/wallpapers-unpack" \
    || { warn "No se pudo descomprimir el archivo de wallpapers"; return 0; }

  extracted="$(find "$TMP_DIR/wallpapers-unpack" -mindepth 1 -maxdepth 1 -type d -print -quit)"
  [[ -n "$extracted" ]] || { warn "No se encontró contenido en el archivo de wallpapers"; return 0; }
  dir="$extracted/wallpapers"
  [[ -d "$dir" ]] || dir="$extracted"

  if command -v rsync >/dev/null 2>&1; then
    rsync -a --delete --exclude '.git/' --exclude '.gitignore' "$dir"/ "$dest"/
  else
    find "$dest" -mindepth 1 -maxdepth 1 -exec rm -rf -- {} +
    cp -a "$dir"/. "$dest"/
    rm -f -- "$dest/.gitignore"
  fi

  local count=0
  count="$(find "$dest" -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) | wc -l | tr -d ' ')"
  ok "Wallpapers sincronizados en $(pretty "$dest") (${count} archivos)"
}

# -----------------------------------------------------------------------------
# Complementos opcionales instalados por curl (shell-workflow, omninvim).
# Se baja el repo completo porque sus scripts leen archivos junto a ellos y
# hacen read: por eso se ejecutan con /dev/tty en lugar de usar stdin (que en
# una instalación por curl ya es el propio install.sh).
# -----------------------------------------------------------------------------
ADDONS=(
  "shell-workflow|Maurux01/shell-workflow|install.sh|--no-sudo --skip-tools --yes --only=tmux,starship,cava,fastfetch,bashrc,randomizer"
  "omninvim|Maurux01/omninvim|script.sh|--no-sudo"
)

addon_tty_ok() { (: < /dev/tty) 2>/dev/null; }

install_addon() {
  local name="$1" repo="$2" script="$3" flags="$4" reply dir unpack extracted tty_in=/dev/null
  local -a addon_flags=() addon_env=(HOME="$TARGET_HOME")

  if [[ "$ADDONS_MODE" == "no" ]]; then
    info "$name: omitido (--no-addons)"
    return 0
  fi
  if [[ "$ADDONS_MODE" == "ask" ]]; then
    if ! addon_tty_ok; then
      warn "Sin terminal: $name omitido (usa --addons o I3DOTS_ADDONS=yes)"
      return 0
    fi
    printf '¿Instalar %s? [s/N] ' "$name" > /dev/tty || return 0
    IFS= read -r reply < /dev/tty || reply=""
    if [[ ! "$reply" =~ ^[sSyY] ]]; then
      info "$name: omitido"
      return 0
    fi
  fi

  if (( DRY_RUN )); then
    info "[simulación] $name desde https://github.com/${repo} (${script}) ${flags}"
    return 0
  fi
  command -v curl >/dev/null 2>&1 || { warn "curl no disponible; $name omitido"; return 0; }
  command -v tar  >/dev/null 2>&1 || { warn "tar no disponible; $name omitido"; return 0; }
  if addon_tty_ok; then
    tty_in=/dev/tty
  fi

  dir="$TMP_DIR/addon-$name"
  unpack="$dir/unpack"
  mkdir -p -- "$unpack"
  info "Descargando $name desde ${repo}"
  curl -fsSL --retry 3 "https://github.com/${repo}/archive/refs/heads/main.tar.gz" \
    -o "$dir/src.tar.gz" || { warn "No se pudo descargar $name"; return 0; }
  tar -xzf "$dir/src.tar.gz" -C "$unpack" \
    || { warn "No se pudo descomprimir $name"; return 0; }
  extracted="$(find "$unpack" -mindepth 1 -maxdepth 1 -type d -print -quit)"
  if [[ -z "$extracted" || ! -f "$extracted/$script" ]]; then
    warn "No encontré $script en el archivo de $name"
    return 0
  fi

  if [[ -n "$flags" ]]; then
    read -ra addon_flags <<< "$flags"
  fi
  addon_env+=("PATH=$TARGET_HOME/.local/bin:$PATH")
  if (( HOME_MODE )); then
    addon_env+=(XDG_CONFIG_HOME="$TARGET_HOME/.config" XDG_DATA_HOME="$TARGET_HOME/.local/share")
  fi
  if env "${addon_env[@]}" bash "$extracted/$script" "${addon_flags[@]}" < "$tty_in"; then
    ok "$name instalado"
  else
    warn "$name terminó con errores; continúo con i3dots"
  fi
}

install_dependencies() {
  if [[ "$DEPS" == "ask" && $ASSUME_YES -eq 0 && ! -t 0 ]]; then
    warn "stdin no interactivo: no se instalarán paquetes. Usa --deps o --no-deps."
    DEPS="no"
    AUTO_SKIPPED_DEPS=1
  fi
  if [[ "$DEPS" == "no" ]]; then
    if (( AUTO_SKIPPED_DEPS )); then
      info "Paquetes: omitidos (stdin no interactivo)"
    else
      info "Paquetes: omitidos (--no-deps)"
    fi
    return 0
  fi
  if [[ "$PM" == "unknown" ]]; then
    warn "No se detectó pacman ni apt-get; instala las dependencias manualmente (ver README.md)"
    return 0
  fi
  if [[ "$DEPS" != "yes" ]] && ! confirm "¿Instalar los paquetes esenciales y opcionales con $PM?"; then
    info "Paquetes: omitidos"
    return 0
  fi

  local -a essential=() extra=() sudo_cmd=()
  mapfile -t essential < <(package_names "$PKGS_FILE")
  mapfile -t extra < <(package_names "$EXTRA_FILE")

  if [[ "$(id -u)" -eq 0 ]]; then
    sudo_cmd=()
  elif command -v sudo >/dev/null 2>&1; then
    sudo_cmd=(sudo)
  else
    warn "No hay sudo; instala los paquetes manualmente (ver README.md)"
    return 0
  fi

  if ((${#essential[@]})); then
    info "Instalando paquetes esenciales (${#essential[@]}) con $PM"
    if (( DRY_RUN )); then
      if [[ "$PM" == "pacman" ]]; then
        info "[simulación] ${sudo_cmd[@]} pacman -S --needed --noconfirm ${essential[*]}"
      else
        info "[simulación] ${sudo_cmd[@]} apt-get update && ${sudo_cmd[@]} apt-get install -y --no-install-recommends ${essential[*]}"
      fi
    elif [[ "$PM" == "pacman" ]]; then
      "${sudo_cmd[@]}" pacman -S --needed --noconfirm "${essential[@]}" \
        || warn "pacman terminó con errores; continúo con los dotfiles"
    else
      "${sudo_cmd[@]}" apt-get update || warn "apt-get update falló; continúo con los dotfiles"
      "${sudo_cmd[@]}" apt-get install -y --no-install-recommends "${essential[@]}" \
        || warn "apt-get terminó con errores; continúo con los dotfiles"
    fi
  fi

  if ((${#extra[@]})); then
    local helper=""
    if [[ "$PM" == "pacman" ]]; then
      helper="$(aur_helper || true)"
      if [[ -z "$helper" ]]; then
        warn "No hay helper AUR (paru/yay). Instala manualmente: ${extra[*]}"
      else
        info "Instalando paquetes AUR/opcionales con $helper (${#extra[@]})"
        if (( DRY_RUN )); then
          info "[simulación] $helper -S --needed --noconfirm ${extra[*]}"
        else
          "$helper" -S --needed --noconfirm "${extra[@]}" \
            || warn "$helper terminó con errores; continúo con los dotfiles"
        fi
      fi
    else
      info "Instalando extras opcionales con apt (${#extra[@]})"
      if (( DRY_RUN )); then
        info "[simulación] ${sudo_cmd[@]} apt-get install -y --no-install-recommends ${extra[*]}"
      else
        "${sudo_cmd[@]}" apt-get install -y --no-install-recommends "${extra[@]}" \
          || warn "apt-get terminó con errores; continúo con los dotfiles"
      fi
    fi
  fi
}

info "Destino: $TARGET_HOME · enlaces: $LINKER"
install_dependencies
sync_wallpapers

for addon_entry in "${ADDONS[@]}"; do
  IFS='|' read -r addon_name addon_repo addon_script addon_flags <<< "$addon_entry"
  install_addon "$addon_name" "$addon_repo" "$addon_script" "$addon_flags"
done

if (( DRY_RUN )); then
  BACKUP_ROOT="$BACKUPS_DIR/$STAMP"
  BACKUP_MANIFEST_TMP="$TMP_DIR/backups.manifest.new"
  BACKUP_RELS_TMP="$TMP_DIR/backups.rels"
  LINKS_TMP="$TMP_DIR/links.new"
  DIRS_TMP="$TMP_DIR/dirs.new"
  : > "$BACKUP_MANIFEST_TMP"; : > "$BACKUP_RELS_TMP"
  : > "$LINKS_TMP"; : > "$DIRS_TMP"
  collect_links "$SRC_DIR" "$TARGET_HOME"
  local_dest="" local_rel=""
  while IFS=$'\t' read -r local_dest _; do
    local_rel="$(relative_path "$TARGET_HOME" "$local_dest")"
    backup_conflict "$local_dest" "$local_rel" "$SRC_DIR"
  done < "$LINKS_TMP"
  ok "Simulación completada. No se modificó $TARGET_HOME"
  exit 0
fi

# -----------------------------------------------------------------------------
# Backup de conflictos y enlazado
# -----------------------------------------------------------------------------
mkdir -p -- "$STATE_DIR"
prepare_backup_dir
collect_links "$SRC_DIR" "$TARGET_HOME"

while IFS=$'\t' read -r dest _; do
  rel="$(relative_path "$TARGET_HOME" "$dest")"
  backup_conflict "$dest" "$rel" "$SRC_DIR"
done < "$LINKS_TMP"

link_all "$SRC_DIR" "$TARGET_HOME" "$LINKER"

# Persistencia del estado (acumulativo e idempotente).
mkdir -p -- "$STATE_DIR/manifests"
cp -- "$BACKUP_MANIFEST_TMP" "$STATE_DIR/manifests/${STAMP}.backups"
cp -- "$LINKS_TMP"           "$STATE_DIR/manifests/${STAMP}.links"
cp -- "$DIRS_TMP"            "$STATE_DIR/manifests/${STAMP}.dirs"

accumulate "$BACKUP_MANIFEST_TMP" "$MANIFEST"   "$MANIFEST"   dest
accumulate "$LINKS_TMP"           "$LINKS_FILE" "$LINKS_FILE" lines
accumulate "$DIRS_TMP"            "$DIRS_FILE"  "$DIRS_FILE"  lines

printf '%s\n' "$INSTALL_MODE" > "$STATE_DIR/install-mode"
printf '%s\n' "$LINKER"       > "$STATE_DIR/linker"
printf '%s\n' "$STAMP"        > "$STATE_DIR/last-install"
printf '%s\n' "$BACKUP_ROOT"  > "$STATE_DIR/last-backup"
printf '%s\n' "$REPO_ROOT"    > "$STATE_DIR/checkout-dir"

  # Sólo se aplica al HOME real: gsettings actúa sobre el usuario de la sesión.
if (( ICONS )) && [[ "$TARGET_HOME" == "$HOME" && -f "$TARGET_HOME/.local/bin/apply-icons.sh" ]]; then
  info "Aplicando iconos y carpetas Catppuccin (Papirus)..."
  bash "$TARGET_HOME/.local/bin/apply-icons.sh" || warn "No se pudieron aplicar los iconos; ver README.md"
fi

local_wallpaper="$(find "$(wallpaper_target_dir)" -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) | sort | head -n 1 || true)"
if [[ -n "$local_wallpaper" ]] && command -v feh >/dev/null 2>&1 && [[ -n "${DISPLAY:-}" ]]; then
  feh --bg-fill "$local_wallpaper" >/dev/null 2>&1 || true
fi

install_boot_themes() {
  local script="$TARGET_HOME/.local/bin/apply-boot-themes.sh"
  [[ -f "$script" ]] || return 0
  [[ "$TARGET_HOME" == "$HOME" ]] || return 0

  local mode="$THEMES_MODE"
  if [[ "$mode" == "ask" && $ASSUME_YES -eq 0 && ! -t 0 ]]; then
    warn "stdin no interactivo: omito temas GRUB/SDDM (usa --themes)."
    mode="no"
  fi
  if [[ "$mode" == "ask" ]]; then
    if confirm "¿Instalar tema Catppuccin ($THEMES_FLAVOR/$THEMES_ACCENT) para GRUB/SDDM usando el wallpaper actual?"; then
      mode="yes"
    else
      mode="no"
    fi
  fi
  [[ "$mode" == "yes" ]] || { info "Temas GRUB/SDDM: omitidos"; return 0; }

  local wp=""
  local state_file="${XDG_STATE_HOME:-$HOME/.local/state}/i3dots/current-wallpaper"
  if [[ -f "$state_file" ]]; then
    local cur; cur="$(cat -- "$state_file" 2>/dev/null || true)"
    [[ -n "$cur" && -f "$(wallpaper_target_dir)/$cur" ]] && wp="$(wallpaper_target_dir)/$cur"
  fi
  [[ -n "$wp" ]] || wp="$local_wallpaper"
  if [[ -z "$wp" ]]; then
    warn "No hay wallpaper disponible para el tema; omito"
    return 0
  fi

  bash "$script" --wallpaper "$wp" --flavor "$THEMES_FLAVOR" --accent "$THEMES_ACCENT"     || warn "No se pudieron aplicar temas GRUB/SDDM completamente"
}

install_boot_themes

i3_reload

cat <<EOF

${C_BOLD}${C_GREEN}Listo.${C_RESET} i3dots quedó instalado en $TARGET_HOME

  Estado:      $STATE_DIR
  Backups:     $BACKUP_ROOT
  Desinstalar: curl -fsSL https://raw.githubusercontent.com/${DOCS_REPO}/${REF}/uninstall.sh | bash

Siguiente paso: ejecuta 'i3-msg restart' o cierra sesión y vuelve a entrar.
EOF
