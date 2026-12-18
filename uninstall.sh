#!/usr/bin/env bash
#
# i3dots · desinstalador modular.
#
# Modos de ejecución:
#   1) Clon local:        ./uninstall.sh [opciones]
#   2) Un comando curl:   curl -fsSL https://raw.githubusercontent.com/Maurux01/i3dots/main/uninstall.sh | bash
#
# Desenlaza con GNU Stow (o con el registro manual), restaura los backups y
# elimina el checkout persistente sólo si fue creado por una instalación vía curl.
#
set -Eeuo pipefail

TARGET_HOME="${HOME}"
HOME_MODE=0
DRY_RUN=0
ASSUME_YES=0
PURGE=0
TMP_DIR=""

# Logging mínimo; se redefine al sourcear scripts/common.sh si está disponible.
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

usage() {
  cat <<EOF
${C_BOLD}i3dots${C_RESET} · desinstalador

Uso:
  ./uninstall.sh [opciones]
  curl -fsSL https://raw.githubusercontent.com/Maurux01/i3dots/main/uninstall.sh | bash -s -- [opciones]

Opciones:
  -h, --help       Muestra esta ayuda
  -n, --dry-run    Muestra qué haría sin tocar nada
  -y, --yes        No pide confirmación
      --purge      Borra también los backups (por defecto se conservan)
      --home DIR   Usa DIR como \$HOME (útil para pruebas)

Nota: si stdin no es interactivo (por ejemplo, al usar curl), la confirmación
se asume automáticamente; usa --dry-run para revisar antes.
EOF
}

while (($#)); do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    -n|--dry-run) DRY_RUN=1 ;;
    -y|--yes) ASSUME_YES=1 ;;
    --purge) PURGE=1 ;;
    --home) shift; (($#)) || die "--home necesita una ruta"; TARGET_HOME="$1"; HOME_MODE=1 ;;
    --) shift; break ;;
    *) die "Opción desconocida: $1 (usa --help)" ;;
  esac
  shift
done

[[ -d "$TARGET_HOME" ]] || die "El directorio de destino no existe: $TARGET_HOME"
TARGET_HOME="$(cd -- "$TARGET_HOME" && pwd -P)"

if (( HOME_MODE )); then
  DATA_HOME="$TARGET_HOME/.local/share"
else
  DATA_HOME="${XDG_DATA_HOME:-$TARGET_HOME/.local/share}"
fi
STATE_DIR="$DATA_HOME/i3dots-state"
CHECKOUT_DIR="$DATA_HOME/i3dots"

[[ -f "$STATE_DIR/links" || -f "$STATE_DIR/backups.manifest" ]] \
  || die "No hay registro de instalación en $STATE_DIR (¿ya se desinstaló?)"

INSTALL_MODE="$(cat "$STATE_DIR/install-mode" 2>/dev/null || printf 'local')"
LINKER="$(cat "$STATE_DIR/linker" 2>/dev/null || printf 'stow')"
RECORDED_CHECKOUT="$(cat "$STATE_DIR/checkout-dir" 2>/dev/null || printf '%s' "$CHECKOUT_DIR")"
[[ -n "$RECORDED_CHECKOUT" ]] || RECORDED_CHECKOUT="$CHECKOUT_DIR"
SRC_DIR="$RECORDED_CHECKOUT/src"

COMMON_LOADED=0
if [[ -f "$RECORDED_CHECKOUT/scripts/common.sh" ]]; then
  # shellcheck source=scripts/common.sh
  source "$RECORDED_CHECKOUT/scripts/common.sh"
  # shellcheck source=scripts/stow.sh
  source "$RECORDED_CHECKOUT/scripts/stow.sh"
  compute_state_paths
  COMMON_LOADED=1
fi

MANIFEST="$STATE_DIR/backups.manifest"
LINKS_FILE="$STATE_DIR/links"
DIRS_FILE="$STATE_DIR/dirs"

mapfile -t LINKS < <(cat -- "$LINKS_FILE" 2>/dev/null || true)
mapfile -t ENTRIES < <(cat -- "$MANIFEST" 2>/dev/null || true)

printf '%s\n' "Se van a procesar ${#LINKS[@]} enlaces y ${#ENTRIES[@]} backups:"
for entry in "${ENTRIES[@]}"; do
  IFS=$'\t' read -r dest backup <<< "$entry"
  if [[ -n "$backup" && ( -e "$backup" || -L "$backup" ) ]]; then
    printf '  restaurar  %s  <-  %s\n' "${dest/#$TARGET_HOME/\~}" "${backup/#$TARGET_HOME/\~}"
  elif [[ -n "$dest" && ( -e "$dest" || -L "$dest" ) ]]; then
    printf '  eliminar   %s\n' "${dest/#$TARGET_HOME/\~}"
  fi
done

if [[ $ASSUME_YES -ne 1 ]]; then
  if [[ -t 0 ]]; then
    read -r -p "¿Continuar? [s/N] " reply || die "Cancelado"
    [[ "$reply" =~ ^[sSyY] ]] || die "Cancelado"
  else
    warn "stdin no interactivo: asumiendo confirmación (usa --dry-run para revisar)"
  fi
fi

if (( DRY_RUN )); then
  ok "Simulación completada. No se tocó nada."
  exit 0
fi

# -----------------------------------------------------------------------------
# Desenlace
# -----------------------------------------------------------------------------
if (( COMMON_LOADED )); then
  unlink_all "$SRC_DIR" "$TARGET_HOME" "$LINKER"
else
  # Sin helpers disponibles: bastan las rutas absolutas guardadas en links.
  for entry in "${LINKS[@]}"; do
    IFS=$'\t' read -r dest source <<< "$entry"
    [[ -n "$dest" ]] || continue
    if [[ -L "$dest" ]]; then
      target="$(readlink -- "$dest" 2>/dev/null || true)"
      if [[ "$target" == "$source" || "$target" == */i3dots-state/../../i3dots/src/* || "$target" == *"/i3dots/src/"* ]]; then
        rm -f -- "$dest"
      fi
    fi
  done
fi

# -----------------------------------------------------------------------------
# Restauración de backups
# -----------------------------------------------------------------------------
restored=0
for entry in "${ENTRIES[@]}"; do
  IFS=$'\t' read -r dest backup <<< "$entry"
  [[ -n "$dest" ]] || continue
  if [[ -n "$backup" && ( -e "$backup" || -L "$backup" ) ]]; then
    mkdir -p -- "$(dirname -- "$dest")"
    mv -- "$backup" "$dest"
    rmdir -- "$(dirname -- "$backup")" 2>/dev/null || true
    ((restored+=1))
  fi
done

# Directorios creados por el instalador, de más profundo a más corto.
if [[ -f "$DIRS_FILE" ]]; then
  mapfile -t CREATED_DIRS < "$DIRS_FILE"
  for ((i=${#CREATED_DIRS[@]}-1; i>=0; i--)); do
    rmdir -- "${CREATED_DIRS[$i]}" 2>/dev/null || true
  done
fi

if [[ -d "$STATE_DIR/backups" ]]; then
  find "$STATE_DIR/backups" -mindepth 1 -depth -type d -empty -delete 2>/dev/null || true
fi

# -----------------------------------------------------------------------------
# Limpieza del estado y del checkout gestionado
# -----------------------------------------------------------------------------
rm -f -- "$MANIFEST" "$LINKS_FILE" "$DIRS_FILE" "$STATE_DIR/linker" \
         "$STATE_DIR/install-mode" "$STATE_DIR/last-install" \
         "$STATE_DIR/last-backup" "$STATE_DIR/checkout-dir"
rm -rf -- "$STATE_DIR/manifests"

if [[ "$INSTALL_MODE" == "remote" && -f "$RECORDED_CHECKOUT/.i3dots-managed" ]]; then
  info "Eliminando checkout gestionado: $RECORDED_CHECKOUT"
  rm -rf -- "$RECORDED_CHECKOUT"
fi

if (( PURGE )); then
  rm -rf -- "$STATE_DIR"
  info "Se borraron también los backups"
else
  info "Los backups se conservan en $STATE_DIR/backups"
fi

if command -v i3-msg >/dev/null 2>&1 && [[ -n "${DISPLAY:-}" ]]; then
  i3-msg reload >/dev/null 2>&1 || true
fi

ok "Desinstalación completada: ${restored} archivos restaurados."
