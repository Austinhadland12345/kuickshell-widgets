// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted from the lyrics widget of iNiR, Copyright (C) 2025-2026 snowarch
pragma ComponentBehavior: Bound
import QtQuick
import qs.config
import qs.services
import qs.components
import qs.modules.desktopWidgets

// Three lines around the one being sung
DesktopWidget {
    id: root

    readonly property string status: MprisService.hasPlayer ? LyricsService.status : "idle"
    readonly property int current: LyricsService.currentIndex

    cardWidth: 360

    Watcher {
        service: LyricsService
        active: root.live
    }

    Column {
        width: root.contentWidth
        spacing: Config.padding

        WidgetText {
            width: parent.width
            text: MprisService.hasPlayer ? MprisService.title + " · " + MprisService.artist : root.tr("Lyrics")
            size: Config.fontSizeSmall
            color: root.inkMuted
        }

        Item {
            width: parent.width
            height: Config.fontSizeLarge * 7.5

            WidgetText {
                anchors.fill: parent
                visible: root.status !== "synced" && root.status !== "plain"
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.WordWrap
                size: Config.fontSizeLarge
                color: root.ink
                text: root.status === "loading" ? root.tr("Looking for the lyrics…") : root.status === "instrumental" ? root.tr("Instrumental") : root.status === "none" ? root.tr("No lyrics for this song") : root.status === "error" ? root.tr("The lyrics couldn't be reached") : root.tr("Play a song to see its lyrics")
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                visible: root.status === "synced"
                spacing: Config.padding

                Repeater {
                    model: [-1, 0, 1]

                    WidgetText {
                        required property int modelData
                        readonly property bool now: modelData === 0
                        width: parent?.width ?? 0
                        text: LyricsService.lines[root.current + modelData]?.text ?? (now ? "♪" : "")
                        wrapMode: Text.WordWrap
                        maximumLineCount: now ? 3 : 1
                        size: now ? Config.fontSizeLarge : Config.fontSizeNormal
                        font.bold: now
                        color: now ? root.accentInk : root.inkMuted
                    }
                }
            }

            // Lyrics without times can't be followed: read them by scrolling
            Flickable {
                anchors.fill: parent
                visible: root.status === "plain"
                clip: true
                contentHeight: plain.height

                WidgetText {
                    id: plain
                    width: parent.width
                    wrapMode: Text.WordWrap
                    text: root.status === "plain" ? LyricsService.lines.map(l => l.text).join("\n") : ""
                    color: root.ink
                }
            }
        }
    }
}
