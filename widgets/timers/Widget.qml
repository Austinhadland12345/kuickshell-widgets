// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted from the timers widget of iNiR, Copyright (C) 2025-2026 snowarch
pragma ComponentBehavior: Bound
import QtQuick
import qs.config
import qs.components
import qs.modules.desktopWidgets

DesktopWidget {
    id: root

    readonly property var modes: ["timer", "watch", "focus"]
    readonly property string mode: service?.mode ?? "timer"
    readonly property bool running: service?.running ?? false
    property real now: Date.now()
    readonly property real seconds: service ? service.seconds(now) : 0

    function clock(s: real): string {
        const t = mode === "watch" ? Math.floor(s) : Math.ceil(s);
        const two = n => String(n).padStart(2, "0");
        const h = Math.floor(t / 3600);
        return (h > 0 ? h + ":" : "") + two(Math.floor(t % 3600 / 60)) + ":" + two(t % 60);
    }

    Timer {
        running: root.live && root.running
        interval: 1000
        repeat: true
        triggeredOnStart: true
        onTriggered: root.now = Date.now()
    }

    Connections {
        target: root.service
        function onStateChanged(): void {
            root.now = Date.now();
        }
    }

    Column {
        width: root.contentWidth
        spacing: Config.spacing

        SegmentedControl {
            width: parent.width
            currentIndex: root.modes.indexOf(root.mode)
            options: [
                {
                    label: root.tr("Timer")
                },
                {
                    label: root.tr("Watch")
                },
                {
                    label: root.tr("Focus")
                }
            ]
            onSelected: index => root.service?.setMode(root.modes[index])
        }

        WidgetText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: root.clock(root.seconds)
            size: Config.fontSizeNormal * 3.4
            font.bold: true
            color: root.ink
        }

        WidgetText {
            visible: root.mode === "focus"
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: root.service?.state.focus.rest ? root.tr("Break") : root.tr("Focus")
            size: Config.fontSizeSmall
            color: root.inkMuted
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.mode === "timer" && !root.running
            spacing: Config.padding

            Repeater {
                model: [1, 5, 10, 25]

                WidgetButton {
                    required property int modelData
                    widget: root
                    size: Config.fontSizeSmall * 2
                    text: root.tr("%1 min", modelData)
                    strong: root.service?.state.timer.length === modelData * 60
                    onClicked: root.service.setLength(modelData)
                }
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Config.spacing

            WidgetButton {
                widget: root
                strong: true
                icon: root.running ? "\u{f03e4}" : "\u{f040a}"
                text: root.running ? root.tr("Pause") : root.tr("Start")
                enabled: root.service?.ready ?? false
                onClicked: root.service.toggle()
            }

            WidgetButton {
                widget: root
                // md-restart
                icon: "\u{f0709}"
                enabled: root.service?.ready ?? false
                onClicked: root.service.reset()
            }
        }
    }
}
