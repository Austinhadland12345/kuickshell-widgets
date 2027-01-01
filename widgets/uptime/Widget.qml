// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted from the uptime widget of iNiR, Copyright (C) 2025-2026 snowarch
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import qs.modules.desktopWidgets

// Time since the computer started, and that stretch laid on today
DesktopWidget {
    id: root

    property real uptime: 0
    readonly property date now: clock.date
    readonly property date started: new Date(now.getTime() - uptime * 1000)
    readonly property real nowShare: (now.getHours() * 60 + now.getMinutes()) / 1440
    readonly property real fromShare: Math.max(0, nowShare - uptime / 86400)

    SystemClock {
        id: clock
        enabled: root.live
        precision: SystemClock.Minutes
        onDateChanged: file.reload()
    }

    FileView {
        id: file
        path: "/proc/uptime"
        onLoaded: root.uptime = parseFloat(text()) || 0
    }

    Column {
        width: root.contentWidth
        spacing: Config.spacing

        Row {
            spacing: Config.spacing

            WidgetText {
                // md-timer_outline
                text: "\u{f051b}"
                size: Config.fontSizeIconSmall
                color: root.accent
            }

            WidgetText {
                anchors.verticalCenter: parent.verticalCenter
                text: root.tr("On for")
                size: Config.fontSizeSmall
                color: root.inkMuted
            }
        }

        WidgetText {
            width: parent.width
            text: {
                const d = Math.floor(root.uptime / 86400), h = Math.floor(root.uptime % 86400 / 3600), m = Math.floor(root.uptime % 3600 / 60);
                return d > 0 ? root.tr("%1 d %2 h", d, h) : h > 0 ? root.tr("%1 h %2 min", h, m) : root.tr("%1 min", m);
            }
            size: Config.fontSizeNormal * 2
            font.bold: true
            color: root.ink
        }

        Rectangle {
            width: parent.width
            height: Config.padding
            radius: height / 2
            color: root.track

            Rectangle {
                x: parent.width * root.fromShare
                width: Math.max(height, parent.width * (root.nowShare - root.fromShare))
                height: parent.height
                radius: height / 2
                color: root.accent
            }
        }

        WidgetText {
            width: parent.width
            text: root.tr("Since %1", root.started.toLocaleString(I18n.locale, root.started.toDateString() === root.now.toDateString() ? "HH:mm" : "dddd HH:mm"))
            size: Config.fontSizeSmall
            color: root.inkMuted
        }
    }
}
