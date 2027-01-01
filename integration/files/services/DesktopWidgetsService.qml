pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.services

// Desktop widgets (Kuickshell): what is installed, what each screen shows
// and where. The widgets themselves live outside the dotfiles, in
// ~/.local/share/kuickshell/widgets, put there by kuickshell-widgets
Singleton {
    id: root

    readonly property string baseDir: Quickshell.env("HOME") + "/.local/share/kuickshell"
    readonly property string widgetsDir: baseDir + "/widgets"
    readonly property string dataDir: baseDir + "/data"
    readonly property string commandPath: baseDir + "/bin/kuickshell-widgets"

    readonly property bool enabled: StateService.get("desktopWidgets.enabled", true)
    readonly property bool lockedInPlace: !editing
    property bool editing: false

    // ==================== INSTALLED ====================
    // id -> manifest, and the stamp of the last install: it goes in the
    // widgets' URLs so an update loads the new files
    property var installed: ({})
    property string stamp: ""
    // The repository's list as of the last install: id -> manifest
    property var catalog: ({})
    readonly property var installedIds: Object.keys(installed)
    readonly property var availableIds: Object.keys(catalog).filter(id => !installed[id])

    FileView {
        path: root.widgetsDir + "/installed.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const data = JSON.parse(text());
                root.installed = data.widgets ?? {};
                root.stamp = String(data.stamp ?? "");
            } catch (e) {
                console.warn("[Widgets] installed.json isn't valid: " + e);
            }
        }
        // Nothing installed is normal; the folder is looked at again when
        // Settings opens and after the command ran
        onLoadFailed: root.installed = {}
        id: installedFile
    }

    FileView {
        id: catalogFile
        path: root.baseDir + "/widgets.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const list = {};
                for (const w of JSON.parse(text()).widgets)
                    list[w.id] = w;
                root.catalog = list;
            } catch (e) {
                console.warn("[Widgets] widgets.json isn't valid: " + e);
            }
        }
    }

    function refresh(): void {
        installedFile.reload();
        catalogFile.reload();
    }

    function manifest(id: string): var {
        return installed[id] ?? catalog[id] ?? null;
    }

    // The widgets bring their own translations (manifest: i18n.<language>);
    // the shell's are the fallback, then English
    function tr(id: string, text: string, ...args): string {
        const own = manifest(id)?.i18n?.[I18n.language]?.[text];
        return own ? I18n._show(own, args) : I18n.translate(text, ...args);
    }

    // ==================== COMMAND ====================
    property bool busy: false
    property string error: ""

    function run(args: var): void {
        if (busy)
            return;
        busy = true;
        error = "";
        commandProc.command = [commandPath].concat(args);
        commandProc.running = true;
    }

    Process {
        id: commandProc
        stderr: StdioCollector {
            id: commandErr
        }
        onExited: code => {
            root.busy = false;
            root.error = code === 0 ? "" : commandErr.text.trim().split("\n").pop() || I18n.tr("The widget command didn't run");
            root.refresh();
        }
    }

    // ==================== SHOWN ====================
    // state: desktopWidgets.screens.<screen> = { <id>: { x, y, size } }, x
    // and y as shares of the free room (services/widgets.js). A screen that
    // was never changed has no entry: it gets the starter widgets, placed
    // by the stage
    readonly property var _screens: StateService.get("desktopWidgets.screens", {})
    // screen -> { id: { x, y } } as the stage laid them out (not reactive)
    property var _placed: ({})

    function shownOn(screen: string): var {
        const saved = _screens[screen];
        if (saved)
            return saved;
        const starter = {};
        for (const id of installedIds) {
            if (installed[id].starter)
                starter[id] = {};
        }
        return starter;
    }

    function isShown(screen: string, id: string): bool {
        return shownOn(screen)[id] !== undefined;
    }

    function shownAnywhere(id: string): bool {
        return Quickshell.screens.some(s => isShown(s.name, id));
    }

    function reportPlaced(screen: string, id: string, x: real, y: real): void {
        if (!_placed[screen])
            _placed[screen] = {};
        _placed[screen][id] = {
            x: x,
            y: y
        };
    }

    function _change(screen: string, edit: var): void {
        const all = JSON.parse(JSON.stringify(_screens));
        const mine = JSON.parse(JSON.stringify(shownOn(screen)));
        // The others stay where they are seen, also those never dragged
        for (const id in mine) {
            if (mine[id].x === undefined && _placed[screen]?.[id])
                Object.assign(mine[id], _placed[screen][id]);
        }
        edit(mine);
        all[screen] = mine;
        StateService.set("desktopWidgets.screens", all);
    }

    function show(screen: string, id: string): void {
        if (installed[id] && !isShown(screen, id))
            _change(screen, mine => mine[id] = {});
    }

    function hide(screen: string, id: string): void {
        if (isShown(screen, id))
            _change(screen, mine => delete mine[id]);
        delete _placed[screen]?.[id];
    }

    function move(screen: string, id: string, x: real, y: real): void {
        reportPlaced(screen, id, x, y);
        _change(screen, mine => {
            if (mine[id])
                Object.assign(mine[id], {
                    x: x,
                    y: y
                });
        });
    }

    // Small, normal, large
    readonly property var sizes: [0.85, 1, 1.25]

    function sizeOf(screen: string, id: string): real {
        const size = shownOn(screen)[id]?.size ?? 1;
        return sizes.includes(size) ? size : 1;
    }

    function cycleSize(screen: string, id: string): void {
        const next = sizes[(sizes.indexOf(sizeOf(screen, id)) + 1) % sizes.length];
        _change(screen, mine => {
            if (mine[id])
                mine[id].size = next;
        });
    }

    function resetLayout(screen: string): void {
        const all = JSON.parse(JSON.stringify(_screens));
        delete all[screen];
        _placed[screen] = {};
        StateService.set("desktopWidgets.screens", all);
    }

    // ==================== OPTIONS ====================
    // desktopWidgets.options.<id>.<key>; the manifest holds the defaults
    function option(id: string, key: string): var {
        const saved = StateService.get("desktopWidgets.options", {})[id]?.[key];
        return saved ?? manifest(id)?.options?.find(o => o.key === key)?.default;
    }

    function setOption(id: string, key: string, value: var): void {
        const all = JSON.parse(JSON.stringify(StateService.get("desktopWidgets.options", {})));
        if (!all[id])
            all[id] = {};
        all[id][key] = value;
        StateService.set("desktopWidgets.options", all);
    }

    // ==================== LIVE ====================
    // Screens whose active workspace has a tiled window: it covers the
    // desktop but for the gaps, so the widgets there stop updating
    readonly property var coveredScreens: {
        const names = [];
        for (const monitor of Hyprland.monitors.values) {
            const windows = monitor.activeWorkspace?.toplevels.values ?? [];
            if (windows.some(t => t.lastIpcObject?.floating !== true))
                names.push(monitor.name);
        }
        return names;
    }

    function liveOn(screen: string): bool {
        if (!enabled || LockService.locked || BarService.coveredOn(screen))
            return false;
        return editing || !coveredScreens.includes(screen);
    }

    // Floating is only known after a refresh
    Connections {
        target: Hyprland
        enabled: root.enabled
        function onRawEvent(event: HyprlandEvent): void {
            if (["openwindow", "closewindow", "movewindow", "changefloatingmode"].includes(event.name))
                windowsTimer.restart();
        }
    }

    Timer {
        id: windowsTimer
        interval: 150
        onTriggered: Hyprland.refreshToplevels()
    }

    Component.onCompleted: Hyprland.refreshToplevels()

    // ==================== EDITING ====================
    function edit(): void {
        if (!enabled || installedIds.length === 0)
            return;
        SettingsService.close();
        editing = true;
    }

    function stopEditing(): void {
        editing = false;
    }

    onEnabledChanged: if (!enabled)
        editing = false

    Connections {
        target: LockService
        function onLockedChanged(): void {
            if (LockService.locked)
                root.editing = false;
        }
    }

    IpcHandler {
        target: "widgets"

        function edit(): void {
            root.editing ? root.stopEditing() : root.edit();
        }

        function toggle(): void {
            StateService.set("desktopWidgets.enabled", !root.enabled);
        }
    }
}
