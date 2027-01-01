// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 The Kuickshell contributors
pragma ComponentBehavior: Bound
import QtQuick
import qs.config
import qs.services
import qs.components
import qs.modules.desktopWidgets

DesktopWidget {
    id: root

    Watcher {
        service: SystemMonitorService
        active: root.live
        hold: "watch"
    }

    Column {
        width: root.contentWidth
        spacing: Config.spacing

        Row {
            width: parent.width

            Speed {
                // md-arrow_down
                icon: "\u{f0045}"
                name: root.tr("Download")
                value: SystemMonitorService.netDown
                tint: root.accent
            }

            Speed {
                // md-arrow_up
                icon: "\u{f005d}"
                name: root.tr("Upload")
                value: SystemMonitorService.netUp
                tint: root.success
            }
        }

        Sparkline {
            width: parent.width
            height: Config.fontSizeNormal * 3
            maxValue: 0
            minAutoMax: 50 * 1024
            values: SystemMonitorService.netDownHistory
            values2: SystemMonitorService.netUpHistory
            color: root.accent
            color2: root.success
        }
    }

    component Speed: Column {
        id: speed
        property string icon
        property string name
        property real value
        property color tint

        width: root.contentWidth / 2

        WidgetText {
            width: parent.width
            text: speed.name
            size: Config.fontSizeSmall
            color: root.inkMuted
        }

        Row {
            spacing: Config.padding

            WidgetText {
                anchors.verticalCenter: parent.verticalCenter
                text: speed.icon
                color: speed.tint
            }

            WidgetText {
                text: SystemMonitorService.formatSpeed(speed.value)
                size: Config.fontSizeLarge
                font.bold: true
                color: root.ink
            }
        }
    }
}
