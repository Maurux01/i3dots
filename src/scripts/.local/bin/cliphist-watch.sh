#!/usr/bin/env bash
# i3dots · guarda el portapapeles X11 en cliphist (texto e imágenes).
# Se lanza una sola vez desde i3 (exec_always); al recargar mata la instancia previa.
set -uo pipefail

for dependency in xclip cliphist; do
  if ! command -v "$dependency" >/dev/null 2>&1; then
    notify-send -u low "Portapapeles" "Falta instalar: $dependency" 2>/dev/null || true
    exit 1
  fi
done

# Evita duplicados cuando i3 ejecuta exec_always en un reload.
self=$$
while IFS= read -r pid; do
  [[ "$pid" == "$self" ]] && continue
  kill "$pid" 2>/dev/null || true
done < <(pgrep -f '[c]liphist-watch\.sh' || true)

interval="${CLIPHIST_X11_POLL:-1}"
last_sig=""

while true; do
  targets="$(xclip -selection clipboard -o -t TARGETS 2>/dev/null || true)"
  image_mime="$(printf '%s\n' "$targets" | grep -i '^image/' | head -n 1 || true)"
  if [[ -z "$image_mime" ]]; then
    # Algunas apps X11 anuncian "PNG"/"JPEG" en vez de "image/png".
    case "$targets" in
      *PNG*|*png*)   image_mime="image/png" ;;
      *JPEG*|*jpeg*) image_mime="image/jpeg" ;;
    esac
  fi

  if [[ -n "$targets" ]]; then
    if [[ -n "$image_mime" ]]; then
      # Se lee en streaming para no corromper binarios con variables de bash.
      hash="$(xclip -selection clipboard -o -t "$image_mime" 2>/dev/null | sha256sum | cut -d' ' -f1)"
      [[ -n "$hash" ]] && sig="img:${image_mime}:${hash}" || sig=""
      if [[ -n "$sig" && "$sig" != "$last_sig" ]]; then
        xclip -selection clipboard -o -t "$image_mime" 2>/dev/null \
          | CLIPBOARD_TYPE="$image_mime" cliphist store 2>/dev/null || true
      fi
    else
      data="$(xclip -selection clipboard -o 2>/dev/null || true)"
      sig="txt:$(printf '%s' "$data" | sha256sum | cut -d' ' -f1)"
      if [[ "$sig" != "$last_sig" ]]; then
        printf '%s' "$data" | cliphist store 2>/dev/null || true
      fi
    fi
    last_sig="$sig"
  else
    last_sig=""
  fi

  sleep "$interval"
done
