// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted from the battery widget of iNiR, Copyright (C) 2025-2026 snowarch
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Services.UPower
import qs.config
import qs.services
import qs.modules.desktopWidgets

DesktopWidget {
    id: root

    // What holds a charge: the laptop's batteries, mice, headphones...
    readonly property var devices: UPower.devices.values.filter(d => d.ready && d.isPresent && d.type !== UPowerDeviceType.LinePower && d.type !== UPowerDeviceType.Ups && d.percentage > 0)

    function label(device: var, index: int): string {
        if (!device.isLaptopBattery)
            return device.model !== "" ? device.model : root.tr("Device");
        const laptops = devices.filter(d => d.isLaptopBattery);
        return laptops.length > 1 ? root.tr("Battery %1", laptops.indexOf(device) + 1) : root.tr("Battery");
    }

    Column {
        width: root.contentWidth
        spacing: Config.spacing * 1.5

        WidgetText {
            visible: root.devices.length === 0
            width: parent.width
            text: root.tr("Plugged in, no battery")
            color: root.inkMuted
        }

        Repeater {
            model: root.devices

            Column {
                id: row
                required property var modelData
                required property int index
                readonly property bool charging: modelData.state === UPowerDeviceState.Charging || modelData.state === UPowerDeviceState.FullyCharged
                readonly property color level: !charging && modelData.percentage <= 0.15 ? root.danger : !charging && modelData.percentage <= 0.3 ? root.warning : root.accent
                width: root.contentWidth
                spacing: Config.padding

                Item {
                    width: parent.width
                    height: name.height

                    WidgetText {
                        id: name
                        anchors.right: number.left
                        anchors.left: parent.left
                        // md-battery_charging / md-battery
                        text: (row.charging ? "\u{f0084}  " : "\u{f0079}  ") + root.label(row.modelData, row.index)
                        color: root.ink
                    }

                    WidgetText {
                        id: number
                        anchors.right: parent.right
                        text: Math.round(row.modelData.percentage * 100) + "%"
                        font.bold: true
                        color: root.ink
                    }
                }

                WidgetBar {
                    widget: root
                    width: parent.width
                    value: row.modelData.percentage
                    fill: row.level
                }
            }
        }

        WidgetText {
            visible: BatteryService.hasBattery && text !== ""
            width: parent.width
            text: BatteryService.timeText
            size: Config.fontSizeSmall
            color: root.inkMuted
        }
    }
}
