#!/usr/bin/env bash
# i3dots · perfil de energía actual para Polybar.
set -euo pipefail
have() { command -v "$1" >/dev/null 2>&1; }
if ! have powerprofilesctl; then exit 0; fi
profile="$(powerprofilesctl get 2>/dev/null || true)"
case "$profile" in
  performance) echo "  perf " ;;
  balanced)    echo "  bal " ;;
  power-saver) echo "  save " ;;
  "")          exit 0 ;;
  *)           echo "  ${profile} " ;;
esac
