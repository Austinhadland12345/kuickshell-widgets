// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Quickshell
import qs.modules.desktopWidgets

// The tasks, shared by every screen: tasks.json = { tasks: [{ text, done }] }
Scope {
    id: root

    readonly property bool ready: store.ready
    readonly property var tasks: Array.isArray(store.value?.tasks) ? store.value.tasks.filter(t => typeof t?.text === "string") : []
    readonly property int left: tasks.filter(t => !t.done).length

    function _save(next: var): void {
        store.save({
            tasks: next
        });
    }

    function add(text: string): void {
        if (text.trim() !== "")
            _save(tasks.concat([
                {
                    text: text.trim(),
                    done: false
                }
            ]));
    }

    function toggle(index: int): void {
        _save(tasks.map((t, i) => i === index ? {
                text: t.text,
                done: !t.done
            } : t));
    }

    function remove(index: int): void {
        _save(tasks.filter((t, i) => i !== index));
    }

    function clearDone(): void {
        _save(tasks.filter(t => !t.done));
    }

    JsonStore {
        id: store
        name: "tasks"
    }
}
