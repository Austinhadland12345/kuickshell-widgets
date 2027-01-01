// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted from the Japanese typography widget of iNiR, Copyright (C) 2025-2026 snowarch
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import qs.config
import qs.modules.desktopWidgets

// Vertical lettering straight on the wallpaper; a new column starts at every
// space. A halo of the theme's background keeps it readable anywhere
DesktopWidget {
    id: root

    readonly property var columns: String(option("text") ?? "").trim().split(/\s+/).slice(0, 4).map(c => Array.from(c).slice(0, 10))
    readonly property int glyph: Config.fontSizeNormal * 4

    card: false
    cardWidth: letters.width + inset * 2

    Row {
        id: letters
        layoutDirection: Qt.RightToLeft
        spacing: Config.spacing

        layer.enabled: true
        layer.effect: MultiEffect {
            autoPaddingEnabled: true
            shadowEnabled: true
            shadowColor: root.surface
            shadowBlur: 0.5
            shadowHorizontalOffset: 0
            shadowVerticalOffset: 0
        }

        Repeater {
            model: root.columns

            Column {
                id: column
                required property var modelData

                Repeater {
                    model: column.modelData

                    Text {
                        required property string modelData
                        width: root.glyph * 1.15
                        height: root.glyph * 1.12
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        // Long marks lie down in vertical text
                        rotation: "ー〜…".includes(modelData) ? 90 : 0
                        text: modelData
                        textFormat: Text.PlainText
                        font.family: "Noto Serif CJK JP"
                        font.pixelSize: root.glyph
                        color: root.ink
                        style: Text.Outline
                        styleColor: Qt.alpha(root.surface, 0.55)
                    }
                }
            }
        }
    }
}
