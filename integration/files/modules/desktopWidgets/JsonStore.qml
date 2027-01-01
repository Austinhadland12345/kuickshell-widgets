import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// A widget's own data: one JSON file in ~/.local/share/kuickshell/data,
// private to the user. Writes replace the file whole, and a file that can't
// be read is set aside before anything is written over it
Scope {
    id: root

    required property string name
    property var value: null
    property bool ready: false

    readonly property string path: DesktopWidgetsService.dataDir + "/" + name + ".json"

    signal loaded

    function save(next: var): void {
        value = next;
        if (ready)
            saveTimer.restart();
    }

    function flush(): void {
        if (!ready || !saveTimer.running)
            return;
        saveTimer.stop();
        file.setText(JSON.stringify(value, null, 1) + "\n");
    }

    function _ready(next: var): void {
        if (next !== null)
            value = next;
        ready = true;
        loaded();
    }

    Timer {
        id: saveTimer
        interval: 500
        onTriggered: {
            file.setText(JSON.stringify(root.value, null, 1) + "\n");
        }
    }

    Component.onDestruction: flush()

    Process {
        running: true
        command: ["install", "-d", "-m", "700", DesktopWidgetsService.dataDir]
        onExited: file.path = root.path
    }

    Process {
        id: asideProc
        command: ["mv", "-n", "--", root.path, root.path + ".damaged-" + Date.now()]
        onExited: root._ready(null)
    }

    FileView {
        id: file
        atomicWrites: true
        blockWrites: true
        printErrors: false
        onLoaded: {
            if (root.ready)
                return;
            let next = null;
            try {
                next = JSON.parse(text());
            } catch (e) {
                console.warn("[Widgets] " + root.name + ".json can't be read, setting it aside");
                asideProc.running = true;
                return;
            }
            root._ready(next);
        }
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                root._ready(null);
            else
                console.warn("[Widgets] " + root.name + ".json can't be opened; changes won't be saved");
        }
    }
}
