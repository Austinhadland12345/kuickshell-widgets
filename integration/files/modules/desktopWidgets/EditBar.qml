pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../../components/"

// Shown while arranging the desktop: what can still be added, the starter
// layout, and the way out
Rectangle {
    id: root

    required property string screenName
    required property real maxWidth
    readonly property var hidden: DesktopWidgetsService.installedIds.filter(id => !DesktopWidgetsService.isShown(screenName, id))

    implicitWidth: Math.min(maxWidth, Config.fontSizeNormal * 62)
    implicitHeight: column.implicitHeight + Config.padding * 4
    radius: Config.radiusLarge
    color: Config.backgroundColor
    border.width: 1
    border.color: Config.surface1Color

    MouseArea {
        anchors.fill: parent
    }

    ColumnLayout {
        id: column
        anchors.fill: parent
        anchors.margins: Config.padding * 2
        spacing: Config.spacing

        RowLayout {
            Layout.fillWidth: true
            spacing: Config.spacing

            Text {
                Layout.fillWidth: true
                text: root.hidden.length > 0 ? I18n.tr("Drag to arrange, or add one:") : I18n.tr("Drag to arrange. Everything is on the desktop")
                font.family: Config.font
                font.pixelSize: Config.fontSizeNormal
                color: Config.textColor
                elide: Text.ElideRight
            }

            ActionButton {
                text: I18n.tr("Starter layout")
                size: Config.fontSizeNormal * 2
                onClicked: DesktopWidgetsService.resetLayout(root.screenName)
            }

            ActionButton {
                text: I18n.tr("Done")
                size: Config.fontSizeNormal * 2
                baseColor: Config.accentColor
                hoverColor: Qt.lighter(Config.accentColor, 1.1)
                textColor: Config.textReverseColor
                onClicked: DesktopWidgetsService.stopEditing()
            }
        }

        Flow {
            Layout.fillWidth: true
            visible: root.hidden.length > 0
            spacing: Config.padding

            Repeater {
                model: root.hidden

                ActionButton {
                    required property string modelData
                    readonly property var manifest: DesktopWidgetsService.manifest(modelData)
                    // md-plus
                    icon: "\u{f0415}"
                    iconSize: Config.fontSizeSmall
                    text: DesktopWidgetsService.tr(modelData, manifest?.name ?? modelData)
                    size: Config.fontSizeNormal * 2
                    onClicked: DesktopWidgetsService.show(root.screenName, modelData)
                }
            }
        }
    }
}
