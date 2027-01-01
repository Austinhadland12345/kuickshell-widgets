# Sourced by session.sh: every widget, arranging with a real pointer,
# typing, options, removal and update while the shell runs
SCREEN="$(ev 'Quickshell.screens[0].name')"
cli() { "$repo/bin/kuickshell-widgets" --home "$SB/home" --source "$repo" "$@" 2>/dev/null; }
frame() { ev "const f=DesktopWidgetsService.testStage.frames.find(f=>f.widgetId==='$1'); [f.x, f.y+(DesktopWidgetsService.testStage.screen.height-DesktopWidgetsService.testStage.height), f.width, f.height].map(Math.round).join(' ')"; }
show_only() { ev 'const m = {}; "'"$1"'".split(",").forEach(i => m[i] = {}); StateService.set("desktopWidgets.screens", {["'"$SCREEN"'"]: m}); "ok"' >/dev/null; sleep 1.5; }
clear_of_each_other='(() => { const s=DesktopWidgetsService.testStage, b=s.frames; return b.every((p,i)=>p.placed&&p.loaded&&p.x>=0&&p.y>=0&&p.x+p.width<=s.width&&p.y+p.height<=s.height&&b.every((q,j)=>i===j||p.x>=q.x+q.width||q.x>=p.x+p.width||p.y>=q.y+q.height||q.y>=p.y+p.height)); })()'

ev 'StateService.set("general.language", "en"); "ok"' >/dev/null
# The harness leaves windows of its own open: an empty workspace is a bare desktop
nested dispatch 'hl.dsp.focus({ workspace = "7" })' >/dev/null
check "starter › five, apart and on screen" ev_soon true "DesktopWidgetsService.testStage.frames.length === 5 && ($clear_of_each_other)"
shot starter
for id in $(list 'DesktopWidgetsService.installedIds'); do
    show_only "$id"
    step "$id › loads" ev "const f=DesktopWidgetsService.testStage.frames[0]; f && f.loaded && f.placed && f.live ? 'ok' : 'ERROR not shown: ' + (f ? [f.loaded, f.placed, f.live] : 'no frame')"
done

# Arranging: right click opens it, a drag moves and saves, Esc leaves
show_only "clock,notes,tasks"
read -r X Y BW BH < <(frame clock)
pointer click $((X + 20)) $((Y + 20)) right
check "arrange › right click" ev_soon true 'DesktopWidgetsService.editing'
sleep 0.5; shot arrange; sleep 0.3
pointer drag $((X + 60)) $((Y + 60)) $((X + 560)) $((Y + 260))
echo "after the drag: $(frame clock), $(ps -o pcpu=,stat= -p "$(pgrep -n -f "qs -p $SB/cfg/shell.qml")")"
check "arrange › dragged" ev_soon true "const f=DesktopWidgetsService.testStage.frames.find(f=>f.widgetId==='clock'); Math.abs(f.x-$((X + 500)))<12 && StateService.get('desktopWidgets.screens',{})['$SCREEN'].clock.x > 0.3"
read -r X Y BW BH < <(frame clock)
pointer click $((X + BW - 50)) $((Y + 20))
check "arrange › larger" ev_soon 1.25 "DesktopWidgetsService.sizeOf('$SCREEN','clock')"
sleep 0.5
read -r X Y BW BH < <(frame clock)
pointer click $((X + BW - 20)) $((Y + 20))
check "arrange › taken away" ev_soon false "DesktopWidgetsService.isShown('$SCREEN','clock')"
pointer key esc
check "arrange › Esc leaves" ev_soon false 'DesktopWidgetsService.editing'

# Typing into the two that take it, and what is on disk
read -r X Y BW BH < <(frame notes)
pointer click $((X + 60)) $((Y + 100))
pointer type "buy milk"
check "notes › saved" grep -q "buy milk" "$SB/home/.local/share/kuickshell/data/notes.json"
read -r X Y BW BH < <(frame tasks)
pointer click $((X + 80)) $((Y + BH - 30))
pointer type "water plants"
pointer key enter
check "tasks › saved" grep -q "water plants" "$SB/home/.local/share/kuickshell/data/tasks.json"
check "data › private" test "$(stat -c %a "$SB/home/.local/share/kuickshell/data")" = 700

# The bare desktop lets clicks through; the widgets take theirs
check "clicks › only the widgets" ev_soon true 'DesktopWidgetsService.testStage.mask !== null && DesktopWidgetsService.testStage.mask.regions.length === 2'
step "timers › a short countdown" ev "DesktopWidgetsService.show('$SCREEN','timers'); 'ok'"
sleep 1
step "timers › started" ev "const s=DesktopWidgetsService.testStage.services.timers; s.setLength(1); s.toggle(); s.running ? 'ok' : 'ERROR not running'"

# Covered by a window, they stop; on the bare desktop they go on
nested dispatch "hl.dsp.exec_cmd('/usr/bin/kitty --class cover -e sleep 30')" >/dev/null
check "covered › stops" ev_soon false "DesktopWidgetsService.liveOn('$SCREEN')"
nested dispatch 'hl.dsp.focus({ workspace = "8" })' >/dev/null
check "bare desktop › goes on" ev_soon true "DesktopWidgetsService.liveOn('$SCREEN')"

# Removal, update and themes while running
cli remove notes
check "remove › gone at once" ev_soon false "DesktopWidgetsService.testStage.frames.some(f=>f.widgetId==='notes')"
check "remove › the note stays" grep -q "buy milk" "$SB/home/.local/share/kuickshell/data/notes.json"
cli update
check "update › still loaded" ev_soon true 'DesktopWidgetsService.testStage.frames.every(f=>f.loaded)'
step "settings › page" ev 'SettingsService.open("widgets"); "ok"'
step "settings › closed" ev 'SettingsService.close(); "ok"'
step "off" ev 'StateService.set("desktopWidgets.enabled", false); "ok"'
check "off › no stage" ev_soon 0 'DesktopWidgetsService.testStage?.visible ? 1 : 0'
step "on" ev 'StateService.set("desktopWidgets.enabled", true); "ok"'
