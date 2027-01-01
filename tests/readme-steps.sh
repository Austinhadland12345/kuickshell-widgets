# Sourced by session.sh: the README's pictures, all with made-up content.
#   DOTS=copy OUT=dir tests/session.sh tests/readme-steps.sh
# then tests/readme-crop.sh dir
prepare() {
    python3 - "$SB/bin/curl" <<'P'
import datetime, json, re, sys
now = datetime.datetime.now().replace(minute=0, second=0, microsecond=0)
hour = [now + datetime.timedelta(hours=i) for i in range(48)]
day = [now.date() + datetime.timedelta(days=i) for i in range(7)]
temps = [21, 21.5, 22, 21, 19.5, 18, 17, 16, 15.5, 15, 14.5, 14]
data = {
    "current": {"time": now.isoformat(timespec="minutes"), "temperature_2m": 21, "apparent_temperature": 21.4, "relative_humidity_2m": 52,
                "weather_code": 2, "wind_speed_10m": 8, "is_day": 1, "uv_index": 4},
    "hourly": {"time": [h.isoformat(timespec="minutes") for h in hour], "temperature_2m": [temps[i % 12] for i in range(48)],
               "weather_code": [[2, 2, 1, 0][(i // 3) % 4] for i in range(48)], "precipitation_probability": [5] * 48,
               "is_day": [int(7 <= h.hour < 20) for h in hour]},
    "daily": {"time": [str(d) for d in day], "weather_code": [2, 61, 3, 0, 1, 2, 0], "temperature_2m_max": [23, 19, 18, 22, 24, 23, 25],
              "temperature_2m_min": [13, 12, 11, 12, 14, 13, 15], "precipitation_probability_max": [5, 70, 20, 0, 0, 5, 0],
              "wind_speed_10m_max": [12] * 7, "uv_index_max": [5] * 7, "sunrise": [f"{d}T07:00" for d in day], "sunset": [f"{d}T20:00" for d in day]}}
path = sys.argv[1]
text = open(path).read().replace("Smokeville", "Larkmere")
text = re.sub(r"'\{\"current\".*?\}'", lambda _: "'" + json.dumps(data) + "'", text, flags=re.S)
open(path, "w").write(text)
P
    mkdir -p "$SB/home/.local/wallpapers/themes"
    for t in $THEMES; do cp -rL "$HOME/.local/wallpapers/themes/$t" "$SB/home/.local/wallpapers/themes/"; done
    cp "$HOME/.local/wallpapers/themes/ocean/ocean.jpg" "$SB/home/photo.jpg"
}
SCREEN="$(ev 'Quickshell.screens[0].name')"
show_set() { ev 'const m = {}; "'"$1"'".split(",").forEach(i => m[i] = {}); StateService.set("desktopWidgets.screens", {["'"$SCREEN"'"]: m}); "ok"' >/dev/null; sleep "${2:-1.5}"; }
frames() { ev "DesktopWidgetsService.testStage.frames.map(f=>[f.widgetId, f.x, f.y+(DesktopWidgetsService.testStage.screen.height-DesktopWidgetsService.testStage.height), f.width, f.height].map(v=>typeof v==='number'?Math.round(v):v).join(' ')).join(';')" | tr ';' '\n'; }
theme() {
    ev "ThemeService.applyTheme('$1'); 'ok'" >/dev/null
    nested_env /usr/bin/awww img --transition-type none "$(ls "$SB/home/.local/wallpapers/themes/$1"/*.jpg | head -n1)"
    sleep 2
}
nested_env /usr/bin/awww-daemon >/dev/null 2>&1 &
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
ev 'DesktopWidgetsService.setOption("photo-frame", "path", "'"$SB"'/home/photo.jpg"); WeatherService.refresh(true); "ok"' >/dev/null
sleep 2
# Hyprland's own warnings about this odd session, and the pointer
nested dismissnotify >/dev/null
nested dispatch 'hl.dsp.cursor.move({ x = 1365, y = 767 })' >/dev/null
sleep 1
for t in $THEMES; do theme "$t"; shot "desktop-$t"; done
theme "${THEMES%% *}"
: >"$OUT/frames.txt"
for id in $(list 'DesktopWidgetsService.installedIds'); do
    show_set "$id"
    case "$id" in
    lyrics) ev 'LyricsService.lines = ["Lanterns on the water", "Folded out of blue", "Every little paper light", "Drifting back to you", "Morning finds the river"].map((text, i) => ({time: LyricsService.position - 9 + i * 4, text})); LyricsService.status = "synced"; "ok"' >/dev/null; sleep 0.6 ;;
    visualizer) ev 'CavaService.values = Array.from({length: 36}, (_, i) => 0.9 * Math.exp(-i / 14) * (0.6 + 0.4 * Math.sin(i * 1.7))); "ok"' >/dev/null; sleep 0.5 ;;
    network-speed) ev 'const s = SystemMonitorService, w = i => Math.abs(Math.sin(i * 0.5) * Math.sin(i * 0.17 + 1)); s.netDownHistory = Array.from({length: 60}, (_, i) => 3.2e6 * w(i) + 2e5); s.netUpHistory = Array.from({length: 60}, (_, i) => 7e5 * w(i + 9) + 6e4); s.netDown = 2.4e6; s.netUp = 4.1e5; "ok"' >/dev/null; sleep 0.3 ;;
    esac
    shot "one-$id"
    frames >>"$OUT/frames.txt"
done
show_set "clock,weather,notes,tasks,now-playing"
ev 'DesktopWidgetsService.editing = true; "ok"' >/dev/null; sleep 1; shot arrange
ev 'DesktopWidgetsService.editing = false; SettingsService.open("widgets"); "ok"' >/dev/null; sleep 2; shot settings
step "pictures" ev '"ok"'
