#!/usr/bin/env bash
# i3dots · abre el file manager disponible (preferencia configurable).
set -euo pipefail

if [[ -n "${FILEMANAGER:-}" ]] && command -v "$FILEMANAGER" >/dev/null 2>&1; then
  exec "$FILEMANAGER" "${1:-}"
fi

for fm in nemo thunar nautilus pcmanfm dolphin; do
  if command -v "$fm" >/dev/null 2>&1; then
    exec "$fm" "${1:-}"
  fi
done

if command -v notify-send >/dev/null 2>&1; then
  notify-send -u low "i3dots" "No se encontró file manager (instala nemo o thunar)" 2>/dev/null || true
elif command -v dunstify >/dev/null 2>&1; then
  dunstify -u low "i3dots" "No se encontró file manager (instala nemo o thunar)" 2>/dev/null || true
fi
echo "No se encontró file manager (nemo/thunar/nautilus/pcmanfm/dolphin)" >&2
exit 1
