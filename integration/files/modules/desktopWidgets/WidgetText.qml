import QtQuick
import qs.config

// Text of a widget; always plain: it may come from a player or a file
Text {
    property int size: Config.fontSizeNormal

    textFormat: Text.PlainText
    font.family: Config.font
    font.pixelSize: size
    elide: Text.ElideRight
}
