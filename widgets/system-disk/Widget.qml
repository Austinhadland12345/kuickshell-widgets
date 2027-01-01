// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted from the SysInfoCard and DiskCard of almenscorner/dots
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import qs.components
import qs.modules.desktopWidgets

// What is in use, and on request the biggest folders of the home
DesktopWidget {
    id: root

    property var folders: []
    property bool looked: false

    Watcher {
        service: SystemMonitorService
        active: root.live
    }

    function level(share: real): color {
        return share >= 90 ? root.danger : share >= 75 ? root.warning : root.accent;
    }

    // Reading every file takes a while: only when asked, and gently
    Process {
        id: scan
        command: ["sh", "-c", 'nice -n 19 ionice -c 3 du -xd1 --block-size=1 -- "$HOME" 2>/dev/null | sort -rn | head -6', "sh"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.looked = true;
                root.folders = text.trim().split("\n").slice(1, 5).map(l => {
                    const [size, path] = l.split("\t");
                    return {
                        size: Number(size),
                        name: (path ?? "").split("/").pop()
                    };
                }).filter(f => f.name);
            }
        }
    }

    Column {
        width: root.contentWidth
        spacing: Config.spacing

        Level {
            name: root.tr("Processor")
            share: SystemMonitorService.cpuUsage
            detail: Math.round(share) + "%"
        }

        Level {
            name: root.tr("Memory")
            share: SystemMonitorService.memUsage
            detail: SystemMonitorService.formatBytes(SystemMonitorService.memUsed)
        }

        Level {
            visible: SystemMonitorService.swapTotal > 0
            name: root.tr("Swap")
            share: SystemMonitorService.swapTotal > 0 ? SystemMonitorService.swapUsed / SystemMonitorService.swapTotal * 100 : 0
            detail: SystemMonitorService.formatBytes(SystemMonitorService.swapUsed)
        }

        Repeater {
            model: SystemMonitorService.disks.slice(0, 3)

            Level {
                required property var modelData
                name: modelData.mount === "/" ? root.tr("Disk") : modelData.mount
                share: modelData.usage
                detail: root.tr("%1 free", SystemMonitorService.formatBytes(modelData.total - modelData.used))
            }
        }

        Repeater {
            model: root.folders

            Item {
                id: folder
                required property var modelData
                width: root.contentWidth
                height: folderName.height

                WidgetText {
                    id: folderName
                    anchors.left: parent.left
                    anchors.right: folderSize.left
                    // md-folder_outline
                    text: "\u{f0256}  " + folder.modelData.name
                    size: Config.fontSizeSmall
                    color: root.inkMuted
                }

                WidgetText {
                    id: folderSize
                    anchors.right: parent.right
                    text: SystemMonitorService.formatBytes(folder.modelData.size)
                    size: Config.fontSizeSmall
                    color: root.ink
                }
            }
        }

        WidgetButton {
            widget: root
            text: scan.running ? root.tr("Measuring…") : root.looked ? root.tr("Measure again") : root.tr("What fills my home folder?")
            enabled: !scan.running
            onClicked: scan.running = true
        }
    }

    component Level: Column {
        id: item
        property string name
        property string detail
        property real share

        width: root.contentWidth
        spacing: Config.padding / 2

        Item {
            width: parent.width
            height: nameText.height

            WidgetText {
                id: nameText
                anchors.left: parent.left
                anchors.right: detailText.left
                text: item.name
                size: Config.fontSizeSmall
                color: root.inkMuted
            }

            WidgetText {
                id: detailText
                anchors.right: parent.right
                text: item.detail
                size: Config.fontSizeSmall
                font.bold: true
                color: root.ink
            }
        }

        WidgetBar {
            widget: root
            width: parent.width
            value: item.share / 100
            fill: root.level(item.share)
        }
    }
}
