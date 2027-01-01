// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Quickshell
import qs.services
import qs.modules.desktopWidgets

// Countdown, stopwatch and focus timer. They are kept as moments in time,
// so they go on while the desktop is covered and after a restart of the shell
Scope {
    id: root

    readonly property var fresh: ({
            mode: "timer",
            timer: {
                length: 300,
                left: 300,
                end: 0
            },
            watch: {
                spent: 0,
                start: 0
            },
            focus: {
                rest: false,
                left: 1500,
                end: 0
            }
        })
    readonly property int focusLength: 25 * 60
    readonly property int restLength: 5 * 60
    readonly property var state: store.value?.timer && store.value?.watch && store.value?.focus ? store.value : fresh
    readonly property string mode: state.mode
    readonly property bool running: mode === "watch" ? state.watch.start > 0 : state[mode].end > 0
    readonly property bool ready: store.ready

    function _edit(change: var): void {
        const next = JSON.parse(JSON.stringify(state));
        change(next);
        store.save(next);
    }

    // Seconds to show at `now` (ms)
    function seconds(now: real): real {
        if (mode === "watch")
            return state.watch.spent + (state.watch.start > 0 ? (now - state.watch.start) / 1000 : 0);
        const t = state[mode];
        return t.end > 0 ? Math.max(0, (t.end - now) / 1000) : t.left;
    }

    function setMode(next: string): void {
        _edit(s => s.mode = next);
    }

    function toggle(): void {
        const now = Date.now();
        _edit(s => {
            if (s.mode === "watch") {
                s.watch = s.watch.start > 0 ? {
                    spent: s.watch.spent + (now - s.watch.start) / 1000,
                    start: 0
                } : {
                    spent: s.watch.spent,
                    start: now
                };
                return;
            }
            const t = s[s.mode];
            if (t.end > 0) {
                t.left = Math.max(1, (t.end - now) / 1000);
                t.end = 0;
            } else {
                t.end = now + t.left * 1000;
            }
        });
    }

    function reset(): void {
        _edit(s => {
            if (s.mode === "watch")
                s.watch = fresh.watch;
            else if (s.mode === "focus")
                s.focus = fresh.focus;
            else
                s.timer = {
                    length: s.timer.length,
                    left: s.timer.length,
                    end: 0
                };
        });
    }

    function setLength(minutes: int): void {
        const length = Math.max(1, Math.min(600, minutes)) * 60;
        _edit(s => s.timer = {
                length: length,
                left: length,
                end: 0
            });
    }

    function tr(text: string): string {
        return DesktopWidgetsService.tr("timers", text);
    }

    function _notify(title: string, body: string): void {
        Quickshell.execDetached(["notify-send", "-a", "Kuickshell", "-i", "alarm-symbolic", "--", title, body]);
    }

    // One alarm for the next of the two that end
    readonly property real nextEnd: {
        const ends = [state.timer.end, state.focus.end].filter(e => e > 0);
        return ends.length > 0 ? Math.min(...ends) : 0;
    }
    onNextEndChanged: alarm.arm()

    Timer {
        id: alarm
        function arm(): void {
            stop();
            if (root.nextEnd > 0) {
                interval = Math.max(20, Math.min(3600000, root.nextEnd - Date.now()));
                start();
            }
        }
        onTriggered: {
            const now = Date.now();
            if (now < root.nextEnd - 10) {
                arm();
                return;
            }
            const timer = root.state.timer.end > 0 && root.state.timer.end <= now + 10;
            const focus = root.state.focus.end > 0 && root.state.focus.end <= now + 10;
            const rested = root.state.focus.rest;
            root._edit(s => {
                if (timer) {
                    s.timer.end = 0;
                    s.timer.left = s.timer.length;
                }
                if (focus)
                    s.focus = {
                        rest: !rested,
                        left: rested ? root.focusLength : root.restLength,
                        end: 0
                    };
            });
            if (timer)
                root._notify(root.tr("Time's up"), root.tr("The countdown has ended"));
            if (focus)
                root._notify(rested ? root.tr("Break over") : root.tr("Time for a break"), rested ? root.tr("Start the next focus round when you're ready") : root.tr("Well done. Take five minutes"));
        }
    }

    JsonStore {
        id: store
        name: "timers"
    }
}
