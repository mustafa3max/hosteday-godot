#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
addon_link="$root/addons/hosteday"
sdk_root="$(cd "$root/../../addons/hosteday" && pwd)"

if [ -e "$addon_link" ] || [ -L "$addon_link" ]; then
  if [ "$(readlink -f "$addon_link")" = "$sdk_root" ]; then
    echo "HosteDay SDK link is already configured."
    exit 0
  fi
  echo "Refusing to replace an existing path at $addon_link." >&2
  exit 1
fi

ln -s "../../../addons/hosteday" "$addon_link"
echo "Created HosteDay SDK symlink."
