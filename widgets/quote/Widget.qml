// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted from the Editorial widget of iNiR, Copyright (C) 2025-2026 snowarch
pragma ComponentBehavior: Bound
import QtQuick
import qs.config
import qs.modules.desktopWidgets

DesktopWidget {
    id: root

    cardWidth: 320

    Column {
        width: root.contentWidth
        spacing: Config.spacing

        WidgetText {
            visible: text !== ""
            width: parent.width
            text: root.tr(String(root.option("caption") ?? ""))
            size: Config.fontSizeSmall
            font.bold: true
            color: root.accentInk
        }

        WidgetText {
            width: parent.width
            height: Math.min(implicitHeight, Config.fontSizeNormal * 14)
            text: root.tr(String(root.option("text") ?? ""))
            wrapMode: Text.WordWrap
            maximumLineCount: 6
            size: Config.fontSizeNormal * 2
            lineHeight: 1.05
            font.bold: true
            color: root.ink
        }

        Rectangle {
            width: 48
            height: 3
            radius: 1.5
            color: root.accent
        }
    }
}
