// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted from the ScreenTime service of iNiR, Copyright (C) 2025-2026 snowarch
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.modules.desktopWidgets

// Seconds each app was in front, today and yesterday. Off until turned on.
// Only the app's id is looked at, never the title of its window, and nothing
// leaves screen-time.json = { on, days: { "2026-01-31": { hours: [24], apps } } }
Scope {
    id: root

    readonly property bool ready: store.ready
    readonly property bool on: store.value?.on === true
    readonly property var days: store.value?.days ?? {}
    readonly property string app: on && !idle.isIdle && !LockService.locked ? String(ToplevelManager.activeToplevel?.appId ?? "") : ""

    property string _app: ""
    property real _since: 0

    function key(date: date): string {
        return Qt.formatDate(date, "yyyy-MM-dd");
    }

    function day(date: date): var {
        return days[key(date)] ?? {
            hours: new Array(24).fill(0),
            apps: {}
        };
    }

    function setOn(value: bool): void {
        _count();
        store.save({
            on: value,
            days: days
        });
    }

    function erase(): void {
        _since = Date.now();
        store.save({
            on: on,
            days: {}
        });
    }

    // Adds the time since the last look to the app that was in front
    function _count(): void {
        const now = new Date();
        const seconds = (now.getTime() - _since) / 1000;
        const app = _app;
        _app = root.app;
        _since = now.getTime();
        // A longer gap is the computer asleep, not someone reading
        if (app === "" || seconds < 1 || seconds > 180)
            return;
        const next = {};
        for (const d of [now, new Date(now.getTime() - 86400000)]) {
            if (days[key(d)])
                next[key(d)] = days[key(d)];
        }
        const mine = JSON.parse(JSON.stringify(day(now)));
        mine.hours[now.getHours()] = Math.min(3600, Math.round((mine.hours[now.getHours()] ?? 0) + seconds));
        mine.apps[app] = Math.round((mine.apps[app] ?? 0) + seconds);
        next[key(now)] = mine;
        store.save({
            on: on,
            days: next
        });
    }

    onAppChanged: _count()

    Timer {
        running: root.app !== ""
        interval: 60000
        repeat: true
        onTriggered: root._count()
    }

    IdleMonitor {
        id: idle
        enabled: root.on
        timeout: 120
        respectInhibitors: true
    }

    JsonStore {
        id: store
        name: "screen-time"
    }
}
