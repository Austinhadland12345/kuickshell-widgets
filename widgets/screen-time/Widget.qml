// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted from the screen time widget of iNiR, Copyright (C) 2025-2026 snowarch
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.modules.desktopWidgets

DesktopWidget {
    id: root

    property bool confirming: false
    readonly property bool on: service?.on ?? false
    readonly property date today: TimeService.today
    readonly property var day: service ? service.day(today) : null
    readonly property var apps: Object.entries(day?.apps ?? {}).sort((a, b) => b[1] - a[1]).slice(0, 3)
    readonly property int total: Object.values(day?.apps ?? {}).reduce((a, b) => a + b, 0)

    function spent(seconds: real): string {
        const h = Math.floor(seconds / 3600), m = Math.floor(seconds % 3600 / 60);
        return h > 0 ? root.tr("%1 h %2 min", h, m) : root.tr("%1 min", m);
    }

    function appName(id: string): string {
        return DesktopEntries.heuristicLookup(id)?.name ?? I18n.capitalize(id.split(".").pop());
    }

    Timer {
        running: root.confirming
        interval: 4000
        onTriggered: root.confirming = false
    }

    Column {
        width: root.contentWidth
        spacing: Config.spacing

        WidgetText {
            text: root.tr("Screen time today")
            size: Config.fontSizeSmall
            font.bold: true
            color: root.accentInk
        }

        WidgetText {
            visible: root.on
            text: root.spent(root.total)
            size: Config.fontSizeNormal * 2
            font.bold: true
            color: root.ink
        }

        WidgetText {
            visible: !root.on
            width: parent.width
            wrapMode: Text.WordWrap
            text: root.tr("Counts how long each app is in front. It stays on this computer, keeps two days, and never looks at window titles.")
            size: Config.fontSizeSmall
            color: root.inkMuted
        }

        Row {
            id: bars
            visible: root.on
            width: parent.width
            height: Config.fontSizeNormal * 2.5
            spacing: 2

            Repeater {
                model: 24

                Rectangle {
                    required property int index
                    readonly property real share: Math.min(1, (root.day?.hours[index] ?? 0) / 3600)
                    anchors.bottom: parent.bottom
                    width: (bars.width - bars.spacing * 23) / 24
                    height: Math.max(2, bars.height * share)
                    radius: 2
                    color: share > 0 ? root.accent : root.track
                }
            }
        }

        Repeater {
            model: root.on ? root.apps : []

            Column {
                id: app
                required property var modelData
                width: root.contentWidth
                spacing: Config.padding / 2

                Item {
                    width: parent.width
                    height: name.height

                    WidgetText {
                        id: name
                        anchors.left: parent.left
                        anchors.right: time.left
                        text: root.appName(app.modelData[0])
                        size: Config.fontSizeSmall
                        color: root.ink
                    }

                    WidgetText {
                        id: time
                        anchors.right: parent.right
                        text: root.spent(app.modelData[1])
                        size: Config.fontSizeSmall
                        color: root.inkMuted
                    }
                }

                WidgetBar {
                    widget: root
                    width: parent.width
                    implicitHeight: 3
                    value: app.modelData[1] / Math.max(1, root.total)
                }
            }
        }

        Row {
            spacing: Config.padding

            WidgetButton {
                widget: root
                size: Config.fontSizeSmall * 2
                strong: !root.on
                text: root.on ? root.tr("Turn off") : root.tr("Turn on")
                enabled: root.service?.ready ?? false
                onClicked: root.service.setOn(!root.on)
            }

            WidgetButton {
                widget: root
                visible: Object.keys(root.service?.days ?? {}).length > 0
                size: Config.fontSizeSmall * 2
                text: root.confirming ? root.tr("Erase it all?") : root.tr("Erase")
                ink: root.confirming ? root.danger : root.ink
                onClicked: {
                    if (root.confirming)
                        root.service.erase();
                    root.confirming = !root.confirming;
                }
            }
        }
    }
}
