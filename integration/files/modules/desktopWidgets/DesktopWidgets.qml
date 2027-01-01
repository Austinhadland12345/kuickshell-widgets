pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.services
// Also makes these folders importable by the widgets, which live elsewhere
import qs.components
import qs.modules.desktopWidgets

// The desktop widgets: a stage on each screen, and the service of each
// widget that has one (Service.qml), shared by the screens showing it
Scope {
    id: root

    property var services: ({})

    Instantiator {
        model: ScriptModel {
            values: DesktopWidgetsService.enabled ? DesktopWidgetsService.installedIds.filter(id => DesktopWidgetsService.installed[id].service && DesktopWidgetsService.shownAnywhere(id)) : []
        }

        delegate: LazyLoader {
            id: serviceLoader
            required property string modelData
            loading: true
            source: "file://" + DesktopWidgetsService.widgetsDir + "/" + modelData + "/Service.qml?" + DesktopWidgetsService.stamp
            onItemChanged: {
                const next = Object.assign({}, root.services);
                if (item)
                    next[modelData] = item;
                else
                    delete next[modelData];
                root.services = next;
            }
            Component.onDestruction: {
                const next = Object.assign({}, root.services);
                delete next[modelData];
                root.services = next;
            }
        }
    }

    Variants {
        model: DesktopWidgetsService.enabled && DesktopWidgetsService.installedIds.length > 0 ? Quickshell.screens : []

        WidgetStage {
            required property var modelData
            screen: modelData
            services: root.services
        }
    }
}
