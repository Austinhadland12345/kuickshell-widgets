// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted from the system monitor widget of iNiR, Copyright (C) 2025-2026 snowarch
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
    }

    // Warm colors when something is close to its limit
    function level(share: real): color {
        return share >= 90 ? root.danger : share >= 70 ? root.warning : root.accent;
    }

    Column {
        width: root.contentWidth
        spacing: Config.spacing

        Item {
            width: parent.width
            height: Config.fontSizeNormal * 3.6

            Column {
                id: cpu

                WidgetText {
                    text: root.tr("Processor")
                    size: Config.fontSizeSmall
                    color: root.inkMuted
                }

                WidgetText {
                    text: SystemMonitorService.cpuUsage + "%"
                    size: Config.fontSizeNormal * 2.2
                    font.bold: true
                    color: root.ink
                }
            }

            Sparkline {
                anchors.left: cpu.right
                anchors.leftMargin: Config.spacing * 2
                anchors.right: parent.right
                height: parent.height
                values: SystemMonitorService.cpuHistory
                color: root.accent
            }
        }

        Meter {
            name: root.tr("Memory")
            share: SystemMonitorService.memUsage
        }

        Meter {
            visible: SystemMonitorService.gpuType !== "unknown" && !SystemMonitorService.gpuSleeping
            name: root.tr("Graphics")
            share: SystemMonitorService.gpuUsage
        }

        WidgetText {
            visible: SystemMonitorService.cpuTemp > 0
            text: root.tr("%1°C processor", SystemMonitorService.cpuTemp)
            size: Config.fontSizeSmall
            color: SystemMonitorService.cpuTemp >= 85 ? root.danger : root.inkMuted
        }
    }

    component Meter: Item {
        id: meter
        property string name
        property real share

        width: root.contentWidth
        height: label.height

        WidgetText {
            id: label
            width: Config.fontSizeSmall * 6
            text: meter.name
            size: Config.fontSizeSmall
            color: root.inkMuted
        }

        WidgetBar {
            widget: root
            anchors.left: label.right
            anchors.right: number.left
            anchors.rightMargin: Config.padding
            anchors.verticalCenter: parent.verticalCenter
            value: meter.share / 100
            fill: root.level(meter.share)
        }

        WidgetText {
            id: number
            anchors.right: parent.right
            width: Config.fontSizeSmall * 3
            horizontalAlignment: Text.AlignRight
            text: Math.round(meter.share) + "%"
            size: Config.fontSizeSmall
            font.bold: true
            color: root.ink
        }
    }
}
