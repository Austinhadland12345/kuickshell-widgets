// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted from the weather widget of iNiR, Copyright (C) 2025-2026 snowarch
pragma ComponentBehavior: Bound
import QtQuick
import qs.config
import qs.services
import qs.modules.desktopWidgets

DesktopWidget {
    id: root

    readonly property var now: WeatherService.current
    readonly property var today: WeatherService.daily[0] ?? null
    // Every other hour: five fit
    readonly property var hours: WeatherService.hourly.filter((h, i) => i % 2 === 0).slice(0, 5)

    function degrees(t: real): string {
        return Math.round(t) + "°";
    }

    onLiveChanged: if (live)
        WeatherService.refresh(false)

    Column {
        width: root.contentWidth
        spacing: Config.spacing

        WidgetText {
            visible: !root.now
            width: parent.width
            wrapMode: Text.WordWrap
            text: WeatherService.loading ? root.tr("Looking outside…") : root.tr("No weather yet. Set your city in Settings, Dashboard")
            color: root.inkMuted
        }

        Row {
            visible: root.now !== null
            width: parent.width
            spacing: Config.spacing * 1.5

            WidgetText {
                id: icon
                anchors.verticalCenter: parent.verticalCenter
                text: root.now ? WeatherService.icon(root.now.code, root.now.isDay) : ""
                size: Config.fontSizeNormal * 3
                color: root.accent
            }

            WidgetText {
                id: degrees
                anchors.verticalCenter: parent.verticalCenter
                text: root.now ? root.degrees(root.now.temp) : ""
                size: Config.fontSizeNormal * 3
                font.bold: true
                color: root.ink
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - icon.width - degrees.width - parent.spacing * 2
                spacing: Config.padding / 3

                WidgetText {
                    width: parent.width
                    text: root.now ? WeatherService.description(root.now.code) : ""
                    font.bold: true
                    color: root.ink
                }

                WidgetText {
                    width: parent.width
                    text: root.today ? "↑" + root.degrees(root.today.max) + "  ↓" + root.degrees(root.today.min) : ""
                    size: Config.fontSizeSmall
                    color: root.inkMuted
                }

                WidgetText {
                    width: parent.width
                    text: WeatherService.location
                    size: Config.fontSizeSmall
                    color: root.inkMuted
                }
            }
        }

        Row {
            id: hourRow
            visible: root.hours.length > 1

            Repeater {
                model: root.hours

                Column {
                    id: hour
                    required property var modelData
                    required property int index
                    width: root.contentWidth / root.hours.length
                    spacing: Config.padding / 3

                    WidgetText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: hour.index === 0 ? root.tr("Now") : Qt.formatTime(new Date(hour.modelData.date), "HH")
                        size: Config.fontSizeSmall
                        color: root.inkMuted
                    }

                    WidgetText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: WeatherService.icon(hour.modelData.code, hour.modelData.isDay)
                        size: Config.fontSizeIconSmall
                        color: root.accent
                    }

                    WidgetText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.degrees(hour.modelData.temp)
                        size: Config.fontSizeSmall
                        font.bold: true
                        color: root.ink
                    }
                }
            }
        }
    }
}
