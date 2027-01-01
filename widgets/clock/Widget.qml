// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted from the clock widget of iNiR, Copyright (C) 2025-2026 snowarch
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.modules.desktopWidgets

DesktopWidget {
    id: root

    readonly property bool digital: option("face") === "digital"
    readonly property bool seconds: option("seconds") === true
    readonly property date now: clock.date
    readonly property real dial: Config.fontSizeNormal * 8

    SystemClock {
        id: clock
        enabled: root.live
        precision: root.seconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    Row {
        width: root.contentWidth
        spacing: Config.spacing * 2

        Item {
            id: face
            visible: !root.digital
            width: root.dial
            height: root.dial

            Repeater {
                model: 12

                Item {
                    id: mark
                    required property int index
                    anchors.fill: parent
                    rotation: index * 30

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: mark.index % 3 === 0 ? 3 : 2
                        height: mark.index % 3 === 0 ? 10 : 6
                        radius: width / 2
                        color: mark.index % 3 === 0 ? root.ink : root.inkMuted
                        antialiasing: true
                    }
                }
            }

            Hand {
                angle: (root.now.getHours() % 12 + root.now.getMinutes() / 60) * 30
                length: 0.27
                thickness: 5
            }

            Hand {
                angle: (root.now.getMinutes() + (root.seconds ? root.now.getSeconds() / 60 : 0)) * 6
                length: 0.4
                thickness: 3
            }

            Hand {
                visible: root.seconds
                angle: root.now.getSeconds() * 6
                length: 0.42
                thickness: 1.5
                color: root.accent
            }

            Rectangle {
                anchors.centerIn: parent
                width: 8
                height: 8
                radius: 4
                color: root.accent
            }
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: root.contentWidth - (face.visible ? face.width + parent.spacing : 0)
            spacing: Config.padding / 2

            WidgetText {
                width: parent.width
                visible: root.digital
                text: Qt.formatTime(root.now, root.seconds ? "HH:mm:ss" : "HH:mm")
                size: Math.round(Config.fontSizeNormal * (root.seconds ? 3.2 : 4))
                font.bold: true
                color: root.ink
            }

            WidgetText {
                width: parent.width
                visible: !root.digital
                text: root.now.getDate()
                size: Config.fontSizeNormal * 3
                font.bold: true
                color: root.ink
            }

            WidgetText {
                width: parent.width
                text: I18n.capitalize(root.now.toLocaleDateString(I18n.locale, "dddd"))
                font.bold: true
                color: root.accentInk
            }

            WidgetText {
                width: parent.width
                text: root.now.toLocaleDateString(I18n.locale, root.digital ? I18n.trc("date format", "d MMMM yyyy") : I18n.trc("date format", "MMMM yyyy"))
                size: Config.fontSizeSmall
                color: root.inkMuted
            }
        }
    }

    component Hand: Item {
        id: hand
        property real angle
        property real length
        property real thickness
        property color color: root.ink

        anchors.fill: parent
        rotation: angle

        Rectangle {
            x: (parent.width - width) / 2
            y: parent.height / 2 - height + hand.thickness
            width: hand.thickness
            height: parent.height * hand.length + hand.thickness
            radius: width / 2
            color: hand.color
            antialiasing: true
        }
    }
}
