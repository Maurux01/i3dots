#!/usr/bin/env bash
# Lanza polybar en cada monitor conectado (evita duplicados en reload).
set -euo pipefail

pkill -x polybar 2>/dev/null || true
while pgrep -x polybar >/dev/null 2>&1; do
  sleep 0.1
done

LOG="${XDG_CACHE_HOME:-$HOME/.cache}/polybar.log"
mkdir -p -- "$(dirname -- "$LOG")"

detect_os_icon() {
  local id="" id_like=""
  if [[ -r /etc/os-release ]]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    id="${ID:-}"
    id_like="${ID_LIKE:-}"
  fi

  case " ${id} ${id_like} " in
    *" arch "*)     printf '' ;;
    *" debian "*)   printf '' ;;
    *" ubuntu "*)   printf '' ;;
    *" fedora "*)   printf '' ;;
    *" manjaro "*)  printf '' ;;
    *" linuxmint "*|*" mint "*) printf '󰣭' ;;
    *" endeavouros "*) printf '' ;;
    *" pop "*)      printf '' ;;
    *" opensuse "*|*" suse "*) printf '' ;;
    *" nixos "*)    printf '' ;;
    *" kali "*)     printf '' ;;
    *" gentoo "*)   printf '' ;;
    *" void "*)     printf '' ;;
    *" alpine "*)   printf '' ;;
    *" rhel "*|*" centos "*|*" rocky "*|*" almalinux "*) printf '' ;;
    *)              printf '' ;;
  esac
}

export POLYBAR_OS_ICON
POLYBAR_OS_ICON="$(detect_os_icon)"

mapfile -t monitors < <(xrandr --query 2>/dev/null | awk '/ connected/{print $1}')
if [[ ${#monitors[@]} -eq 0 ]]; then
  printf 'polybar: no hay monitores conectados; usando detección automática\n' >>"$LOG"
  POLYBAR_MODULES_RIGHT="pulseaudio cpu memory filesystem battery systray" polybar main >>"$LOG" 2>&1 &
  disown
  exit 0
fi

primary=$(xrandr --query 2>/dev/null | awk '/ connected primary/{print $1; exit}')
[[ -n "$primary" ]] || primary="${monitors[0]}"

for m in "${monitors[@]}"; do
  modules_right="pulseaudio cpu memory filesystem battery"
  # El systray solo puede vivir en una barra para evitar duplicados/conflictos.
  if [[ "$m" == "$primary" ]]; then
    modules_right="pulseaudio cpu memory filesystem battery systray"
  fi
  MONITOR="$m" POLYBAR_MODULES_RIGHT="$modules_right" polybar main >>"$LOG" 2>&1 &
  disown
done
