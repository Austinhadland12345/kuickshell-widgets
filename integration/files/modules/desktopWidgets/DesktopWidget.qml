pragma ComponentBehavior: Bound
import QtQuick
import qs.config
import qs.services
import "../../services/widgets.js" as Lib

// What every widget is built on: the card, the theme's colors made readable
// on it, the widget's options and whether it should be running at all.
// See docs/WIDGETS.md in the kuickshell-widgets repository
Item {
    id: root

    // The WidgetFrame showing it: set by the frame before loading
    required property var host

    readonly property string widgetId: host.widgetId
    // On screen and not covered: timers, services and animations wait for it
    readonly property bool live: host.live
    readonly property bool editing: host.editing
    // The object of the widget's Service.qml, one for all the screens
    readonly property var service: host.service

    // Draws the card; false puts the widget straight on the wallpaper
    property bool card: true
    property int cardWidth: 300
    property real inset: Config.padding * 2 + Config.spacing / 2
    default property alias content: body.data
    readonly property real contentWidth: cardWidth - inset * 2

    // Behind the text even at the user's lowest opacity: see readable()
    readonly property real cardOpacity: Math.max(0.88, Config.backgroundOpacity)
    readonly property color surface: Config.backgroundColor
    readonly property color ink: _readable(Config.textColor, 4.5)
    readonly property color inkMuted: _readable(Config.subtextColor, 4.5)
    readonly property color accent: _readable(Config.accentColor, 3)
    // The accent when it colors text
    readonly property color accentInk: _readable(Config.accentColor, 4.5)
    readonly property color success: _readable(Config.successColor, 3)
    readonly property color warning: _readable(Config.warningColor, 3)
    readonly property color danger: _readable(Config.errorColor, 4.5)
    // Empty part of bars and rings, hovered buttons
    readonly property color track: Qt.alpha(ink, 0.14)
    readonly property color hover: Qt.alpha(ink, 0.1)

    function _readable(color: color, target: real): color {
        const c = Lib.readable(color, Config.textColor, surface, cardOpacity, target);
        return Qt.rgba(c.r, c.g, c.b, 1);
    }

    function option(key: string): var {
        return DesktopWidgetsService.option(widgetId, key);
    }

    function setOption(key: string, value: var): void {
        DesktopWidgetsService.setOption(widgetId, key, value);
    }

    // The widget's own translations (i18n/<language>.json in its folder),
    // then the shell's
    function tr(text: string, ...args): string {
        return host.tr(text, ...args);
    }

    implicitWidth: cardWidth
    implicitHeight: body.childrenRect.height + inset * 2

    Rectangle {
        anchors.fill: parent
        visible: root.card
        radius: Config.radiusLarge
        color: Qt.alpha(root.surface, root.cardOpacity)
        border.width: 1
        border.color: Qt.alpha(root.ink, 0.1)
    }

    Item {
        id: body
        x: root.inset
        y: root.inset
        width: root.width - root.inset * 2
        height: root.height - root.inset * 2
    }
}
