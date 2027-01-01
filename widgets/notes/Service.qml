// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Quickshell
import qs.modules.desktopWidgets

// The notes, shared by every screen: notes.json = { notes: ["text", ...] }
Scope {
    id: root

    readonly property bool ready: store.ready
    readonly property var notes: Array.isArray(store.value?.notes) && store.value.notes.length > 0 ? store.value.notes.map(n => String(n)) : [""]

    function write(index: int, text: string): void {
        const next = notes.slice();
        if (index < 0 || index >= next.length || next[index] === text)
            return;
        next[index] = text;
        store.save({
            notes: next
        });
    }

    function add(): int {
        store.save({
            notes: notes.concat([""])
        });
        return notes.length - 1;
    }

    function remove(index: int): void {
        store.save({
            notes: notes.filter((n, i) => i !== index)
        });
    }

    JsonStore {
        id: store
        name: "notes"
    }
}
