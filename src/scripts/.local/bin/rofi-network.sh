#!/usr/bin/env bash
# i3dots · menú rápido de red/Bluetooth (rofi + nmcli/bluetoothctl).
set -euo pipefail

need() { command -v "$1" >/dev/null 2>&1 || { echo "Falta: $1" >&2; exit 1; }; }
need rofi
need nmcli

notify() {
  if command -v notify-send >/dev/null 2>&1; then command notify-send "$@" 2>/dev/null || true
  elif command -v dunstify >/dev/null 2>&1; then command dunstify "$@" 2>/dev/null || true
  fi
}

wifi_state="$(nmcli -t -f WIFI g 2>/dev/null || echo unknown)"
bt_state="no disponible"
if command -v bluetoothctl >/dev/null 2>&1; then
  bt_state="$(bluetoothctl show 2>/dev/null | awk -F': ' '/Powered:/{print $2; exit}')"
  [[ -n "$bt_state" ]] || bt_state="unknown"
fi

build_menu() {
  printf '%s\0icon\x1f%s\n' "Wi-Fi: ${wifi_state} (toggle)" "network-wireless"
  printf '%s\0icon\x1f%s\n' "Bluetooth: ${bt_state} (toggle)" "bluetooth"
  printf '%s\0icon\x1f%s\n' "Abrir nmtui (terminal)" "utilities-terminal"
  printf '%s\0icon\x1f%s\n' "Abrir editor de conexiones" "preferences-system-network"
  printf '%s\0icon\x1f%s\n' "Escanear redes Wi-Fi" "view-refresh"
  nmcli -t -f IN-USE,SSID,SECURITY,SIGNAL dev wifi list --rescan no 2>/dev/null | head -15 | while IFS=: read -r inuse ssid sec signal; do
    [[ -n "$ssid" ]] || continue
    mark=" "; [[ "$inuse" == "*" ]] && mark="*"
    icon="network-wireless"
    printf '%s\t%s\0icon\x1f%s\n' "$mark $ssid" "${signal}% ${sec}" "$icon"
  done
}

choice="$(build_menu | rofi -dmenu -i -show-icons -p ' 󰖩 red ' -display-columns 2 -display-column-separator $'\t' -theme-str 'element-icon { size: 24px; }' | cut -f1)"
[[ -n "$choice" ]] || exit 0

case "$choice" in
  "Wi-Fi: enabled (toggle)"|"Wi-Fi: disabled (toggle)"|"Wi-Fi: ${wifi_state} (toggle)")
    if [[ "$wifi_state" == "enabled" ]]; then nmcli radio wifi off; notify -u low "Wi-Fi" "Desactivado"; else nmcli radio wifi on; notify -u low "Wi-Fi" "Activado"; fi ;;
  "Bluetooth: yes (toggle)"|"Bluetooth: no (toggle)"|"Bluetooth: ${bt_state} (toggle)")
    if command -v bluetoothctl >/dev/null 2>&1; then
      if [[ "$bt_state" == "yes" ]]; then bluetoothctl power off >/dev/null && notify -u low "Bluetooth" "Desactivado"; else bluetoothctl power on >/dev/null && notify -u low "Bluetooth" "Activado"; fi
    else
      notify -u low "Bluetooth" "bluetoothctl no disponible"
    fi ;;
  "Abrir nmtui (terminal)")
    exec "${TERMINAL:-kitty}" -e nmtui ;;
  "Abrir editor de conexiones")
    exec nm-connection-editor ;;
  "Escanear redes Wi-Fi")
    nmcli dev wifi rescan >/dev/null 2>&1 || true
    exec "$0" ;;
  " "*|"*"*)
    ssid="${choice#* }"
    ssid="${ssid# }"
    [[ -n "$ssid" ]] || exit 0
    if nmcli -t -f NAME connection show | grep -Fxq "$ssid"; then
      nmcli connection up "$ssid" && notify -u low "Wi-Fi" "Conectado a $ssid" || notify -u low "Wi-Fi" "No se pudo conectar a $ssid"
    else
      pass="$(rofi -dmenu -password -p "password para $ssid" || true)"
      [[ -n "$pass" ]] || exit 0
      nmcli dev wifi connect "$ssid" password "$pass" && notify -u low "Wi-Fi" "Conectado a $ssid" || notify -u low "Wi-Fi" "No se pudo conectar a $ssid"
    fi ;;
esac
