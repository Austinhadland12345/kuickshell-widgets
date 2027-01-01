pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import "../../services/widgets.js" as Lib

// The widgets of one screen, on a layer between the wallpaper and the
// windows. Only the widgets take the pointer; while editing it comes to the
// front and takes everything
PanelWindow {
    id: root

    required property var services
    readonly property string screenName: screen?.name ?? ""
    readonly property bool editing: DesktopWidgetsService.editing
    readonly property int margin: Config.spacing * 2
    readonly property int gap: Config.spacing
    // Installed ones only: a shown widget may have been removed
    readonly property var ids: Object.keys(DesktopWidgetsService.shownOn(screenName)).filter(id => DesktopWidgetsService.installed[id])
    readonly property var frames: {
        ids;
        repeater.count;
        return Array.from(stage.children).filter(c => c.widgetId !== undefined);
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    WlrLayershell.namespace: "kuickshell_widgets"
    WlrLayershell.layer: editing ? WlrLayer.Top : WlrLayer.Bottom
    WlrLayershell.keyboardFocus: editing ? WlrKeyboardFocus.Exclusive : frames.some(f => f.wantsKeyboard) ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    mask: editing ? null : clickMask

    Region {
        id: clickMask
        regions: root.frames.map(f => f.region)
    }

    // ==================== LAYOUT ====================
    function layoutSoon(): void {
        layoutTimer.restart();
    }

    onWidthChanged: layoutSoon()
    onHeightChanged: layoutSoon()
    onFramesChanged: layoutSoon()

    Timer {
        id: layoutTimer
        interval: 30
        onTriggered: root.layout()
    }

    // Those with a saved place first, then the others around them
    function layout(): void {
        if (width <= 0 || frames.some(f => !f.loaded && !f.failed) || frames.some(f => f.dragging))
            return;
        const taken = [];
        const put = (f, x, y) => {
            f.x = x;
            f.y = y;
            f.placed = true;
            taken.push({
                x: x,
                y: y,
                w: f.width,
                h: f.height
            });
        };
        for (const f of frames.filter(f => f.entry.x !== undefined))
            put(f, Lib.fromShare(f.entry.x, f.width, stage.width), Lib.fromShare(f.entry.y, f.height, stage.height));
        for (const f of frames.filter(f => f.entry.x === undefined)) {
            const spot = Lib.findSpot(f.width, f.height, f.manifest.side ?? "left", taken, stage.width, stage.height, margin, gap);
            put(f, spot.x, spot.y);
            DesktopWidgetsService.reportPlaced(screenName, f.widgetId, Lib.toShare(spot.x, f.width, stage.width), Lib.toShare(spot.y, f.height, stage.height));
        }
    }

    function snapped(frame: var): var {
        const others = frames.filter(f => f !== frame);
        return {
            x: Lib.snap(frame.x, frame.width, stage.width, others.map(f => ({
                        from: f.x,
                        to: f.x + f.width
                    })), margin, gap, Config.spacing),
            y: Lib.snap(frame.y, frame.height, stage.height, others.map(f => ({
                        from: f.y,
                        to: f.y + f.height
                    })), margin, gap, Config.spacing)
        };
    }

    Item {
        anchors.fill: parent

        Rectangle {
            anchors.fill: parent
            color: Config.scrimColor
            opacity: root.editing ? 0.45 : 0
            visible: opacity > 0
            Behavior on opacity {
                NumberAnimation {
                    duration: Config.animDuration
                }
            }
        }

        Item {
            id: stage
            anchors.fill: parent
            focus: root.editing
            Keys.onEscapePressed: DesktopWidgetsService.stopEditing()

            Repeater {
                id: repeater
                model: ScriptModel {
                    values: root.ids
                }

                WidgetFrame {
                    required property string modelData
                    widgetId: modelData
                    stage: root
                }
            }
        }

        Loader {
            active: root.editing
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: root.margin
            z: 3
            sourceComponent: EditBar {
                screenName: root.screenName
                maxWidth: root.width - root.margin * 2
            }
        }
    }
}
