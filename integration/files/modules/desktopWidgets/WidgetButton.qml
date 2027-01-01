import QtQuick
import qs.config

// Round button: an icon, or a pill with a text
Rectangle {
    id: root

    required property var widget
    property string icon: ""
    property string text: ""
    property bool strong: false
    property int size: Config.fontSizeIcon + Config.padding
    property color ink: strong ? Config.textReverseColor : widget.ink

    signal clicked

    implicitHeight: size
    implicitWidth: text === "" ? size : row.implicitWidth + Config.padding * 3
    radius: height / 2
    color: strong ? (mouse.containsMouse ? Qt.lighter(Config.accentColor, 1.1) : Config.accentColor) : mouse.containsMouse ? Qt.alpha(widget.ink, 0.18) : widget.hover
    opacity: enabled ? 1 : 0.4

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Config.padding

        WidgetText {
            visible: root.icon !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.icon
            size: Math.round(root.size * 0.5)
            color: root.ink
        }

        WidgetText {
            visible: root.text !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            size: Config.fontSizeSmall
            font.bold: true
            color: root.ink
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
