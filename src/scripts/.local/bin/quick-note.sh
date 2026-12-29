#!/usr/bin/env bash
# i3dots · abre una nota rápida en el editor/terminal.
set -euo pipefail

notes_dir="${XDG_DOCUMENTS_DIR:-$HOME/Documents}/notes"
mkdir -p -- "$notes_dir"
note="$notes_dir/inbox.md"

if [[ ! -f "$note" ]]; then
  printf '# Inbox\n\n' > "$note"
fi

term="${TERMINAL:-kitty}"
editor_cmd="${EDITOR:-nvim}"
timestamp="$(date '+%Y-%m-%d %H:%M')"

# Abre el inbox al final para captura rápida.
if command -v "$term" >/dev/null 2>&1; then
  exec "$term" --title "i3dots-note" -e "$editor_cmd" "+normal G$" "+startinsert" "$note"
fi

exec "${EDITOR:-vi}" "$note"
