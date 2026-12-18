#!/usr/bin/env bash
#
# i3dots · gestión de enlaces.
# Usa GNU Stow cuando está disponible; si no, crea symlinks absolutos y
# guarda un registro (dest<TAB>origen) para poder desinstalar sin Stow.
# Requiere las funciones de scripts/common.sh.
#

# Recorre el árbol de paquetes y escribe el registro de enlaces en $LINKS_TMP.
collect_links() {
  local src_root="$1" target_home="$2" file with_pkg pkg rel dest
  : > "$LINKS_TMP"
  while IFS= read -r -d '' file; do
    with_pkg="$(relative_path "$src_root" "$file")"
    pkg="${with_pkg%%/*}"
    rel="${with_pkg#"$pkg"/}"
    dest="$target_home/$rel"
    printf '%s\t%s\n' "$dest" "$file" >> "$LINKS_TMP"
    register_parent_dirs "$dest"
  done < <(find "$src_root" -mindepth 2 -type f -print0)
}

# Enlaza todos los paquetes. Idempotente: --restow replacement cualquier enlace previo.
link_all() {
  local src_root="$1" target_home="$2" linker="$3"
  local -a pkgs=()
  mapfile -t pkgs < <(available_packages "$src_root" || true)
  ((${#pkgs[@]})) || die "No se encontraron paquetes Stow en $src_root"

  collect_links "$src_root" "$target_home"

  info "enlazando ${#pkgs[@]} paquetes con $linker"
  if (( DRY_RUN )); then return 0; fi

  mkdir -p -- "$STATE_DIR"
  if [[ "$linker" == "stow" ]]; then
    stow --dir="$src_root" --target="$target_home" --restow --no-folding \
      "${pkgs[@]}" || die "stow no pudo enlazar los dotfiles"
  else
    local dest source
    while IFS=$'\t' read -r dest source; do
      mkdir -p -- "$(dirname -- "$dest")"
      ln -sfn -- "$source" "$dest" || die "No se pudo enlazar $dest"
    done < "$LINKS_TMP"
  fi
  ok "${#pkgs[@]} paquetes enlazados en $(pretty "$target_home")"
}

# Desenlaza los archivos gestionados. Funciona con o sin Stow instalado.
unlink_all() {
  local src_root="$1" target_home="$2" linker="$3"
  local -a pkgs=()
  mapfile -t pkgs < <(available_packages "$src_root" 2>/dev/null || true)

  if [[ "$linker" == "stow" && -d "$src_root" && ${#pkgs[@]} -gt 0 ]]; then
    stow --dir="$src_root" --target="$target_home" --delete --no-folding \
      "${pkgs[@]}" >/dev/null 2>&1 || true
  fi

  # Red de seguridad: elimina sólo enlaces que siguen apuntando a nuestro árbol.
  if [[ -f "$LINKS_FILE" ]]; then
    local dest source
    while IFS=$'\t' read -r dest source; do
      [[ -n "$dest" ]] || continue
      if [[ -L "$dest" ]]; then
        if is_our_link "$dest" "$src_root" || \
           [[ "$(readlink -- "$dest" 2>/dev/null || true)" == "$source" ]]; then
          rm -f -- "$dest"
        fi
      fi
    done < "$LINKS_FILE"
  fi
}
