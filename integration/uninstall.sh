#!/usr/bin/env bash
# Takes the widget host out of the lyne-dots shell. See docs/INSTALLER.md
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
dots="${LYNE_DOTS:-$HOME/.lyne-dots}" action=remove
while (($#)); do
    case "$1" in
    --dots) dots="${2:?--dots needs a folder}"; shift 2 ;;
    *) echo "usage: uninstall.sh [--dots DIR]" >&2; exit 2 ;;
    esac
done
exec python3 -I "$here/patch.py" "$action" "$dots"
