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
# The nested window is hidden and so never drawn. A headless output is: the
# shell runs on that one, at the size of a small laptop, and grim can read it
headless() {
    nested output create headless TEST >/dev/null
    nested eval 'hl.monitor({ output = "TEST", mode = "1366x768", position = "0x0", scale = 1 })'
    nested eval 'hl.monitor({ output = "WAYLAND-1", disabled = true })'
    sleep 1
    nested monitors -j | jq -r '.[] | "screen \(.name) \(.width)x\(.height)"'
}
shot() {
    rm -f "$OUT/$1.png"
    nested_env timeout 8 grim -o TEST "$OUT/$1.png" || echo "no shot: $1" >&2
}
ev() { XDG_RUNTIME_DIR="$SB/run" timeout 6 qs ipc -p "$SB/cfg/shell.qml" call smoke ev "$1" 2>&1 || echo "ERROR no answer"; }
pointer() { nested_env timeout 10 python3 -I "$repo/tests/input.py" "$@" || echo "pointer $*: failed" >&2; }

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
headless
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
