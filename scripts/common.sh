#!/usr/bin/env bash
#
# i3dots · funciones compartidas por install.sh y uninstall.sh.
# Este archivo se sourcea después de activar `set -Eeuo pipefail`.
# No ejecuta nada por sí mismo: sólo define helpers.
#

# Paquetes Stow. Cada directorio de src/<paquete> replica rutas relativas a $HOME.
I3DOTS_PACKAGES=(
  i3 kitty polybar rofi dunst gtk-3.0 gtk-4.0 fontconfig
  scripts wallpapers xinitrc
)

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

# Muestra una ruta de $HOME como ~/...
pretty() {
  local path="$1" home="${TARGET_HOME:-$HOME}"
  printf '%s\n' "${path/#"$home"/\~}"
}

# Calcula los directorios de estado. Con --home se aísla todo dentro de DIR.
compute_state_paths() {
  local home_mode="${HOME_MODE:-0}"
  if (( home_mode )); then
    DATA_HOME="$TARGET_HOME/.local/share"
  else
    DATA_HOME="${XDG_DATA_HOME:-$TARGET_HOME/.local/share}"
  fi
  STATE_DIR="$DATA_HOME/i3dots-state"
  MANIFEST="$STATE_DIR/backups.manifest"
  LINKS_FILE="$STATE_DIR/links"
  DIRS_FILE="$STATE_DIR/dirs"
  BACKUPS_DIR="$STATE_DIR/backups"
}

# Devuelve la ruta relativa de `path` respecto a `base`.
relative_path() {
  local base="$1" path="$2"
  printf '%s\n' "${path#"$base"/}"
}

# Valida los paquetes presentes y devuelve la lista instalable.
available_packages() {
  local src_root="$1" pkg out=()
  for pkg in "${I3DOTS_PACKAGES[@]}"; do
    [[ -d "$src_root/$pkg" ]] && out+=("$pkg")
  done
  ((${#out[@]})) || return 1
  printf '%s\n' "${out[@]}"
}

# ¿Es `dest` un enlace creado por nosotros hacia el árbol de origen?
is_our_link() {
  local dest="$1" src_root="$2" target resolved=""
  [[ -L "$dest" ]] || return 1
  target="$(readlink -- "$dest" 2>/dev/null || true)"
  [[ -n "$target" ]] || return 1

  if command -v realpath >/dev/null 2>&1; then
    resolved="$(realpath -m -- "$dest" 2>/dev/null || true)"
  else
    local parent
    parent="$(cd -P -- "$(dirname -- "$dest")" 2>/dev/null && pwd -P)"
    resolved="$parent/$target"
  fi

  [[ "$target" == "$src_root/"* || "$resolved" == "$src_root/"* ]]
}

# Elige el gestor de enlaces. I3DOTS_LINKER permite forzar `manual` en pruebas.
detect_linker() {
  case "${I3DOTS_LINKER:-}" in
    stow|manual) printf '%s\n' "$I3DOTS_LINKER"; return 0 ;;
    "") ;;
    *) die "I3DOTS_LINKER debe ser 'stow' o 'manual' (recibido: $I3DOTS_LINKER)" ;;
  esac
  if command -v stow >/dev/null 2>&1; then
    printf '%s\n' stow
  else
    printf '%s\n' manual
  fi
}

# Registra todos los directorios ancestors que podrían haberse creado.
register_parent_dirs() {
  local dest="$1" parent
  parent="$(dirname -- "$dest")"
  while [[ "$parent" == "$TARGET_HOME/"* && "$parent" != "$TARGET_HOME" ]]; do
    printf '%s\n' "$parent" >> "$DIRS_TMP"
    parent="$(dirname -- "$parent")"
  done
}

# Reserva un backup con timestamp para un destino conflictivo.
prepare_backup_dir() {
  local stamp
  STAMP="$(date +%Y%m%d-%H%M%S)"
  BACKUP_ROOT="$BACKUPS_DIR/$STAMP"
  BACKUP_MANIFEST_TMP="$TMP_DIR/backups.manifest.new"
  BACKUP_RELS_TMP="$TMP_DIR/backups.rels"
  LINKS_TMP="$TMP_DIR/links.new"
  DIRS_TMP="$TMP_DIR/dirs.new"
  : > "$BACKUP_MANIFEST_TMP"
  : > "$BACKUP_RELS_TMP"
  : > "$LINKS_TMP"
  : > "$DIRS_TMP"
}

# Mueve un archivo/directorio existente al backup antes de enlazar.
backup_conflict() {
  local dest="$1" rel="$2" src_root="$3" backup
  [[ -e "$dest" || -L "$dest" ]] || return 0
  is_our_link "$dest" "$src_root" && return 0

  backup="$BACKUP_ROOT/$rel"
  info "respaldar: $(pretty "$dest")"
  if (( DRY_RUN )); then return 0; fi
  mkdir -p -- "$(dirname -- "$backup")"
  mv -- "$dest" "$backup"
  printf '%s\t%s\n' "$dest" "$backup" >> "$BACKUP_MANIFEST_TMP"
  printf '%s\n' "$rel" >> "$BACKUP_RELS_TMP"
}

# Fusiona un archivo nuevo con el estado anterior sin duplicar claves.
# `key=lines` deduplica por línea; `key=dest` deduplica por primera columna.
accumulate() {
  local incoming="$1" current="$2" output="$3" key="$4" tmp="$3.tmp"
  : > "$tmp"
  if [[ -f "$current" ]]; then
    cat -- "$current" "$incoming" >> "$tmp"
  else
    cat -- "$incoming" >> "$tmp"
  fi
  if [[ "$key" == "dest" ]]; then
    awk -F '\t' 'NF && !seen[$1]++' "$tmp" > "$output"
  else
    awk 'NF && !seen[$0]++' "$tmp" > "$output"
  fi
  rm -f -- "$tmp"
}

# Recarga i3 sólo si hay una sesión X activa.
i3_reload() {
  if command -v i3-msg >/dev/null 2>&1 && [[ -n "${DISPLAY:-}" ]]; then
    i3-msg reload >/dev/null 2>&1 || true
  fi
}
