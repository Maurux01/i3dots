#!/usr/bin/env bash
# Imprime el ícono de la distro para Polybar.
# Permite override: POLYBAR_OS_ICON="" ~/.config/polybar/launch.sh

if [[ -n "${POLYBAR_OS_ICON:-}" ]]; then
  printf '%s\n' "$POLYBAR_OS_ICON"
  exit 0
fi

id=""
id_like=""
if [[ -r /etc/os-release ]]; then
  # shellcheck disable=SC1091
  . /etc/os-release
  id="${ID:-}"
  id_like="${ID_LIKE:-}"
fi

case " ${id} ${id_like} " in
  *" arch "*)     icon='' ;;
  *" debian "*)   icon='' ;;
  *" ubuntu "*)   icon='' ;;
  *" fedora "*)   icon='' ;;
  *" manjaro "*)  icon='' ;;
  *" linuxmint "*|*" mint "*) icon='󰣭' ;;
  *" endeavouros "*) icon='' ;;
  *" pop "*)      icon='' ;;
  *" opensuse "*|*" suse "*) icon='' ;;
  *" nixos "*)    icon='' ;;
  *" kali "*)     icon='' ;;
  *" gentoo "*)   icon='' ;;
  *" void "*)     icon='' ;;
  *" alpine "*)   icon='' ;;
  *" rhel "*|*" centos "*|*" rocky "*|*" almalinux "*) icon='' ;;
  *)              icon='' ;;
esac

printf '%s\n' "$icon"
