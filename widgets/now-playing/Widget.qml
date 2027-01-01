// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted from the media controls widget of iNiR, Copyright (C) 2025-2026 snowarch
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Widgets
import qs.config
import qs.services
import qs.modules.desktopWidgets

DesktopWidget {
    id: root

    readonly property bool playing: MprisService.hasPlayer
    readonly property real coverSize: Config.fontSizeNormal * 7
    readonly property bool timed: playing && MprisService.positionSupported && MprisService.length > 0

    Row {
        width: root.contentWidth
        spacing: Config.spacing * 1.5

        ClippingRectangle {
            id: cover
            width: root.coverSize
            height: root.coverSize
            radius: Config.radius
            color: root.track

            WidgetText {
                anchors.centerIn: parent
                visible: art.status !== Image.Ready
                // md-music
                text: "\u{f075a}"
                size: Config.fontSizeNormal * 3
                color: root.accent
            }

            Image {
                id: art
                anchors.fill: parent
                source: root.playing ? MprisService.artUrl : ""
                sourceSize: Config.coverArtSize
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: root.contentWidth - cover.width - parent.spacing
            spacing: Config.padding

            WidgetText {
                width: parent.width
                text: root.playing ? MprisService.title : root.tr("Nothing playing")
                size: Config.fontSizeLarge
                font.bold: true
                color: root.ink
            }

            WidgetText {
                width: parent.width
                text: root.playing ? MprisService.artist : root.tr("Start some music and it shows here")
                wrapMode: root.playing ? Text.NoWrap : Text.WordWrap
                maximumLineCount: 2
                size: Config.fontSizeSmall
                color: root.inkMuted
            }

            WidgetBar {
                visible: root.timed
                widget: root
                width: parent.width
                value: root.timed ? MprisService.position / MprisService.length : 0

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -Config.padding
                    enabled: MprisService.canSeek
                    cursorShape: Qt.PointingHandCursor
                    onClicked: event => MprisService.setPosition(Math.max(0, Math.min(1, (event.x - Config.padding) / parent.width)) * MprisService.length)
                }
            }

            Row {
                visible: root.playing
                spacing: Config.spacing

                WidgetButton {
                    widget: root
                    icon: "\u{f04ae}"
                    enabled: MprisService.canPrevious
                    onClicked: MprisService.previous()
                }

                WidgetButton {
                    widget: root
                    strong: true
                    icon: MprisService.isPlaying ? "\u{f03e4}" : "\u{f040a}"
                    enabled: MprisService.canToggle
                    onClicked: MprisService.playPause()
                }

                WidgetButton {
                    widget: root
                    icon: "\u{f04ad}"
                    enabled: MprisService.canNext
                    onClicked: MprisService.next()
                }
            }
        }
    }
}
