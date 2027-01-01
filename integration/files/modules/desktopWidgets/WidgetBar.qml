import QtQuick
import qs.config

// Level from 0 to 1
Rectangle {
    id: root

    required property var widget
    property real value: 0
    property color fill: widget.accent

    implicitHeight: Config.padding
    radius: height / 2
    color: widget.track

    Rectangle {
        width: Math.max(root.value > 0 ? height : 0, parent.width * Math.max(0, Math.min(1, root.value)))
        height: parent.height
        radius: parent.radius
        color: root.fill

        Behavior on width {
            enabled: root.widget.live
            NumberAnimation {
                duration: Config.animDuration
                easing.type: Easing.OutCubic
            }
        }
    }
}
