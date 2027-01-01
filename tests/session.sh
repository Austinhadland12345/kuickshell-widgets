#!/usr/bin/env bash
# session.sh SCENARIO...: the patched shell in lyne-dots' own nested sandbox
# (tests/qml/smoke.sh), with the widgets installed from this repository.
# A scenario is a bash file that uses its step/check/ev and our shot/pointer.
#   DOTS=dir   the patched lyne-dots checkout (never the live one)
#   OUT=dir    where shots go
set -uo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DOTS="$(realpath "${DOTS:?set DOTS to a patched copy of lyne-dots}")"
OUT="$(realpath -m "${OUT:-$(mktemp -d)}")"
[[ "$DOTS" != "$(realpath "$HOME/.lyne-dots")" ]] || { echo "use a copy, not the live dotfiles" >&2; exit 2; }
mkdir -p "$OUT"
# smoke.sh up to its main part, run from its own place
harness="$DOTS/tests/qml/.widgets-harness.sh"
sed '/^build_sandbox$/,$d' "$DOTS/tests/qml/smoke.sh" >"$harness"
# shellcheck disable=SC1090
source "$harness"
rm -f "$harness"

nested_env() { env -i PATH=/usr/bin HOME="$SB/home" XDG_RUNTIME_DIR="$SB/run" WAYLAND_DISPLAY="$NEST_WL" "$@"; }
# The nested session is hidden, so no screencopy reaches it: the widgets'
# stage draws itself to a file instead (no wallpaper behind it)
shot() {
    rm -f "$OUT/$1.png"
    ev "DesktopWidgetsService.testStage.frames[0].parent.parent.grabToImage(r => r.saveToFile('$OUT/$1.png')); 'ok'" >/dev/null
    for _ in {1..30}; do [[ -s "$OUT/$1.png" ]] && return 0; sleep 0.1; done
    echo "no shot: $1" >&2
}
pointer() { nested_env python3 -I "$repo/tests/input.py" "$@"; }

# The sandbox has no Bluetooth service to answer
ALLOWED="$OUT/allowed.txt"
{ cat "$DOTS/tests/qml/allowed.txt"; echo 'DBusObjectManagerInterface for "org.bluez"'; } >"$ALLOWED"
build_sandbox
"$repo/bin/kuickshell-widgets" --home "$SB/home" --source "$repo" install ${WIDGETS:---all} || exit 1
cp "$HOME"/.local/themes/*.json "$SB/home/.local/themes/" 2>/dev/null
# The sandbox's shell tells the tests where its stage is
rm "$SB/cfg/modules" && cp -r "$DOTS/quickshell/.config/quickshell/modules" "$SB/cfg/modules"
sed -i '0,/^    id: root$/s//    id: root\n    Component.onCompleted: DesktopWidgetsService.testStage = root/' "$SB/cfg/modules/desktopWidgets/WidgetStage.qml"
rm "$SB/cfg/services" && cp -r "$DOTS/quickshell/.config/quickshell/services" "$SB/cfg/services"
sed -i '0,/^    id: root$/s//    id: root\n    property var testStage/' "$SB/cfg/services/DesktopWidgetsService.qml"
declare -F prepare >/dev/null && prepare
for s in "$@"; do grep -q '^prepare()' "$s" && { source <(sed -n '/^prepare()/,/^}/p' "$s"); prepare; }; done
start_nested
start_shell
sleep 2
for s in "$@"; do source "$s"; done
echo
if ((${#FAILURES[@]})); then
    printf '%d of %d steps logged problems\n' "${#FAILURES[@]}" "$STEPS"
    printf '  %s\n' "${FAILURES[@]}"
    exit 1
fi
echo "$STEPS steps, no problems; shots in $OUT"
