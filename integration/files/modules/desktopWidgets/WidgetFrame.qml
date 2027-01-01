pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import "../../services/widgets.js" as Lib

// One widget on one screen: loads it, puts it in its place and, while
// editing, lets it be dragged, resized and taken away
Item {
    id: root

    required property string widgetId
    required property var stage
    readonly property string screenName: stage.screenName
    readonly property var entry: DesktopWidgetsService.shownOn(screenName)[widgetId] ?? {}
    readonly property var manifest: DesktopWidgetsService.installed[widgetId] ?? {}
    readonly property string folder: "file://" + DesktopWidgetsService.widgetsDir + "/" + widgetId + "/"
    readonly property bool live: DesktopWidgetsService.liveOn(screenName)
    readonly property bool editing: DesktopWidgetsService.editing
    readonly property var service: stage.services[widgetId] ?? null
    readonly property real zoom: DesktopWidgetsService.sizeOf(screenName, widgetId)
    readonly property bool loaded: loader.status === Loader.Ready
    readonly property bool failed: loader.status === Loader.Error
    readonly property bool wantsKeyboard: manifest.keyboard === true && hover.hovered && !editing
    readonly property bool dragging: dragArea.drag.active
    readonly property Region region: Region {
        item: root
    }

    function tr(text: string, ...args): string {
        const own = strings[text];
        return own ? I18n._show(own, args) : I18n.translate(text, ...args);
    }

    property var strings: ({})
    FileView {
        path: I18n.language === "en" ? "" : DesktopWidgetsService.widgetsDir + "/" + root.widgetId + "/i18n/" + I18n.language + ".json"
        printErrors: false
        onPathChanged: root.strings = {}
        onLoaded: {
            try {
                root.strings = JSON.parse(text());
            } catch (e) {
                console.warn("[Widgets] " + path + ": " + e);
            }
        }
    }

    width: Math.ceil((loader.item?.implicitWidth ?? 240) * zoom)
    height: Math.ceil((loader.item?.implicitHeight ?? 90) * zoom)
    z: dragging ? 2 : 1
    onWidthChanged: stage.layoutSoon()
    onHeightChanged: stage.layoutSoon()
    onLoadedChanged: stage.layoutSoon()
    onEntryChanged: stage.layoutSoon()

    // Hidden until it has been given a place
    property bool placed: false
    opacity: placed ? 1 : 0
    Behavior on opacity {
        NumberAnimation {
            duration: Config.animDuration
        }
    }

    HoverHandler {
        id: hover
    }

    Loader {
        id: loader
        transformOrigin: Item.TopLeft
        scale: root.zoom
        asynchronous: true
        enabled: !root.editing

        readonly property string url: root.folder + "Widget.qml?" + DesktopWidgetsService.stamp
        onUrlChanged: setSource(url, {
            host: root
        })
        Component.onCompleted: setSource(url, {
            host: root
        })
        onStatusChanged: if (status === Loader.Error)
            console.warn("[Widgets] " + root.widgetId + " didn't load")
    }

    // A widget that can't load says so instead of leaving a hole
    Rectangle {
        anchors.fill: parent
        visible: root.failed
        radius: Config.radiusLarge
        color: Config.backgroundColor

        WidgetText {
            anchors.fill: parent
            anchors.margins: Config.padding * 2
            wrapMode: Text.WordWrap
            size: Config.fontSizeSmall
            color: Config.textColor
            text: I18n.tr("%1 couldn't be loaded. Try updating the widgets in Settings", I18n.translate(root.manifest.name ?? root.widgetId))
        }
    }

    // Right click anywhere on a widget arranges them
    TapHandler {
        enabled: !root.editing
        acceptedButtons: Qt.RightButton
        onTapped: DesktopWidgetsService.edit()
    }

    Rectangle {
        anchors.fill: parent
        visible: root.editing
        radius: Config.radiusLarge
        color: Qt.alpha(Config.accentColor, dragArea.containsMouse || root.dragging ? 0.16 : 0)
        border.width: 2
        border.color: Qt.alpha(Config.accentColor, dragArea.containsMouse || root.dragging ? 1 : 0.55)
    }

    MouseArea {
        id: dragArea
        anchors.fill: parent
        enabled: root.editing
        visible: enabled
        hoverEnabled: true
        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        drag.target: root
        drag.threshold: 2
        drag.minimumX: 0
        drag.minimumY: 0
        drag.maximumX: root.stage.width - root.width
        drag.maximumY: root.stage.height - root.height
        drag.onActiveChanged: {
            if (drag.active)
                return;
            const spot = root.stage.snapped(root);
            DesktopWidgetsService.move(root.screenName, root.widgetId, Lib.toShare(spot.x, root.width, root.stage.width), Lib.toShare(spot.y, root.height, root.stage.height));
        }
    }

    Row {
        visible: root.editing && !root.dragging
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Config.padding
        spacing: Config.padding

        EditButton {
            // md-resize
            icon: "\u{f0a68}"
            onClicked: DesktopWidgetsService.cycleSize(root.screenName, root.widgetId)
        }

        EditButton {
            // md-close
            icon: "\u{f0156}"
            onClicked: DesktopWidgetsService.hide(root.screenName, root.widgetId)
        }
    }

    component EditButton: Rectangle {
        id: button
        property string icon
        signal clicked

        width: Config.fontSizeIcon + Config.padding
        height: width
        radius: width / 2
        color: buttonMouse.containsMouse ? Config.accentColor : Config.surface2Color

        WidgetText {
            anchors.centerIn: parent
            text: button.icon
            color: buttonMouse.containsMouse ? Config.textReverseColor : Config.textColor
        }

        MouseArea {
            id: buttonMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
        }
    }
}
