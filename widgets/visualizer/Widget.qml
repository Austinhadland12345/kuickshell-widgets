// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted from the background visualiser of Caelestia (caelestia-dots/shell)
pragma ComponentBehavior: Bound
import QtQuick
import qs.config
import qs.services
import qs.components
import qs.modules.desktopWidgets

// Mirrored spectrum straight on the wallpaper: bass in the middle. cava only
// runs while it can be seen, and it stops by itself in silence
DesktopWidget {
    id: root

    readonly property int half: 16
    readonly property int bands: 30
    property var levels: new Array(half).fill(0)
    property real _drawn: 0

    card: false
    cardWidth: 420

    Watcher {
        service: CavaService
        active: root.live
    }

    // cava sends 60 frames a second; 30 look the same here at half the work
    Connections {
        target: CavaService
        function onValuesChanged(): void {
            const now = Date.now();
            const values = CavaService.values;
            if (now - root._drawn < 30 && values.some(v => v > 0))
                return;
            root._drawn = now;
            root.levels = Array.from({
                length: root.half
            }, (_, k) => {
                const from = Math.floor(k * root.bands / root.half);
                return Math.pow(Math.max(...values.slice(from, Math.max(from + 1, Math.floor((k + 1) * root.bands / root.half)))), 0.6);
            });
        }
    }

    Row {
        id: bars
        readonly property real bar: (root.contentWidth - spacing * (root.half * 2 - 1)) / (root.half * 2)
        width: root.contentWidth
        height: Config.fontSizeNormal * 7
        spacing: 4

        Repeater {
            model: root.half * 2

            Rectangle {
                required property int index
                readonly property int band: index < root.half ? root.half - 1 - index : index - root.half
                anchors.bottom: parent.bottom
                width: bars.bar
                height: Math.max(width, bars.height * root.levels[band])
                radius: width / 2
                color: root.accent
                border.width: 1
                border.color: Qt.alpha(root.surface, 0.5)
            }
        }
    }
}
