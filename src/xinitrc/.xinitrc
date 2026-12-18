#!/usr/bin/env bash
# i3dots · usado solo por startx (si usas un display manager no hace falta).
set -euo pipefail
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"

exec i3
