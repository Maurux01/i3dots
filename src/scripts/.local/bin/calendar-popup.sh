#!/usr/bin/env bash
# i3dots · muestra calendario del mes (notificación).
set -euo pipefail

notify() {
  if command -v notify-send >/dev/null 2>&1; then command notify-send "$@"
  elif command -v dunstify >/dev/null 2>&1; then command dunstify "$@"
  fi
}

if command -v cal >/dev/null 2>&1; then
  body="$(cal)"
elif command -v python3 >/dev/null 2>&1; then
  body="$(python3 - <<'PY'
import calendar, datetime
now=datetime.date.today()
print(calendar.month(now.year, now.month))
PY
)"
else
  body="$(date '+%A %d %B %Y')"
fi

notify -u low -t 8000 "Calendario" "$body"
