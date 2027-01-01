# Sourced by session.sh: shots of every widget with made-up content
SCREEN="$(ev 'Quickshell.screens[0].name')"
show_set() { ev 'const m = {}; "'"$1"'".split(",").forEach(i => m[i] = {}); StateService.set("desktopWidgets.screens", {["'"$SCREEN"'"]: m}); "ok"' >/dev/null; sleep "${2:-2.5}"; }
ev 'StateService.set("general.language", "en"); "ok"' >/dev/null
nested dispatch 'hl.dsp.focus({ workspace = "7" })' >/dev/null
bus="$(tr '\0' '\n' </proc/"$(pgrep -n -f "qs -p $SB/cfg/shell.qml")"/environ | sed -n 's/^DBUS_SESSION_BUS_ADDRESS=//p')"
env -i PATH=/usr/bin XDG_RUNTIME_DIR="$SB/run" DBUS_SESSION_BUS_ADDRESS="$bus" python3 -I "$repo/tests/player.py" &
data="$SB/home/.local/share/kuickshell/data"; mkdir -p "$data"
printf '{"notes":["Ideas for the weekend:\\n- walk by the river\\n- try the new café"]}' >"$data/notes.json"
printf '{"tasks":[{"text":"Water the plants","done":false},{"text":"Back up photos","done":true},{"text":"Call the library","done":false}]}' >"$data/tasks.json"
python3 - "$data/screen-time.json" <<'P'
import datetime, json, sys
hours = [0] * 24
for h, m in zip(range(8, 19), (12, 35, 48, 50, 20, 15, 52, 44, 58, 40, 22)):
    hours[h] = m * 60
json.dump({"on": True, "days": {str(datetime.date.today()): {"hours": hours, "apps": {"kitty": 9300, "firefox": 7600, "org.kde.dolphin": 3100}}}}, open(sys.argv[1], "w"))
P
ev 'WeatherService.refresh(true); "ok"' >/dev/null
sleep 3
shot starter
pictures=("clock,quote,kanji,mascot,uptime" "lyrics,batteries,system-disk,network-speed,visualizer" "notes,tasks,timers,screen-time,photo-frame")
for i in 0 1 2; do show_set "${pictures[i]}"; [[ $i == 1 ]] && ev 'CavaService.values = Array.from({length: 36}, (_, i) => 0.9 * Math.exp(-i / 14) * (0.6 + 0.4 * Math.sin(i * 1.7))); "ok"' >/dev/null && sleep 0.5; shot "set$i"; done
step "pictures" ev '"ok"'
for theme in ${THEMES:-}; do ev "ThemeService.applyTheme('$theme'); 'ok'"; sleep 2; shot "theme-$theme"; done
