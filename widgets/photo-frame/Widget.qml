// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted from the custom image widget of iNiR, Copyright (C) 2025-2026 snowarch
pragma ComponentBehavior: Bound
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.services
import qs.modules.desktopWidgets

DesktopWidget {
    id: root

    readonly property string folder: url(option("folder"))
    readonly property string picture: folder !== "" ? (files.count > 0 ? String(files.get(shown % files.count, "fileUrl")) : "") : url(option("path"))
    property int shown: 0

    // A path as typed (also with ~) to a file URL
    function url(path: var): string {
        const p = String(path ?? "").trim().replace(/^~(?=\/|$)/, Quickshell.env("HOME"));
        return p.startsWith("/") ? "file://" + p.split("/").map(encodeURIComponent).join("/") : "";
    }

    card: picture === "" || image.status !== Image.Ready
    cardWidth: 280
    inset: card ? Config.padding * 2 : 0

    FolderListModel {
        id: files
        folder: root.folder !== "" ? root.folder : "file:///var/empty"
        showDirs: false
        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.gif", "*.PNG", "*.JPG", "*.JPEG", "*.WEBP"]
        onCountChanged: root.shown = count > 0 ? Math.floor(Math.random() * count) : 0
    }

    Timer {
        running: root.live && root.folder !== "" && files.count > 1
        interval: Math.max(1, Number(root.option("minutes")) || 10) * 60000
        repeat: true
        onTriggered: root.shown++
    }

    Item {
        width: root.contentWidth
        height: root.card ? hint.implicitHeight + Config.fontSizeNormal * 2 : Math.round(width * 0.72)

        ClippingRectangle {
            anchors.fill: parent
            radius: Config.radiusLarge
            color: "transparent"

            Image {
                id: image
                anchors.fill: parent
                source: root.picture
                sourceSize: Qt.size(720, 720)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                autoTransform: true
            }
        }

        Column {
            id: hint
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            visible: root.card
            spacing: Config.spacing

            WidgetText {
                width: parent.width
                wrapMode: Text.WordWrap
                text: root.picture !== "" && image.status === Image.Error ? root.tr("This picture can't be opened") : root.tr("Choose a picture or a folder in Settings, Widgets")
                color: root.ink
            }

            WidgetButton {
                widget: root
                strong: true
                text: root.tr("Choose")
                onClicked: SettingsService.open("widgets")
            }
        }

        // A click moves the slideshow on
        TapHandler {
            enabled: root.folder !== "" && files.count > 1
            onTapped: root.shown++
        }
    }
}
