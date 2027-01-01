// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted from the to-do widget of iNiR, Copyright (C) 2025-2026 snowarch
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import qs.config
import qs.components
import qs.modules.desktopWidgets

DesktopWidget {
    id: root

    readonly property var tasks: service?.tasks ?? []

    Column {
        width: root.contentWidth
        spacing: Config.spacing

        Item {
            width: parent.width
            height: Config.fontSizeSmall * 2

            WidgetText {
                anchors.verticalCenter: parent.verticalCenter
                text: root.tasks.length === 0 ? root.tr("Tasks") : (root.service?.left ?? 0) === 0 ? root.tr("All done") : root.tr("%1 to do", root.service.left)
                size: Config.fontSizeSmall
                font.bold: true
                color: root.accentInk
            }

            WidgetButton {
                visible: root.tasks.some(t => t.done)
                anchors.right: parent.right
                widget: root
                size: parent.height
                text: root.tr("Clear done")
                onClicked: root.service.clearDone()
            }
        }

        ListView {
            id: list
            width: parent.width
            height: Math.min(contentHeight, Config.fontSizeNormal * 12)
            visible: count > 0
            clip: true
            spacing: Config.padding / 2
            boundsBehavior: Flickable.StopAtBounds
            model: root.tasks
            ScrollBar.vertical: ScrollBar {}

            delegate: Item {
                id: row
                required property var modelData
                required property int index
                width: list.width
                height: Math.max(text.height, Config.fontSizeNormal * 2)

                HoverHandler {
                    id: rowHover
                }

                WidgetText {
                    id: tick
                    anchors.verticalCenter: parent.verticalCenter
                    // md-checkbox_marked_circle / md-checkbox_blank_circle_outline
                    text: row.modelData.done ? "\u{f0133}" : "\u{f0130}"
                    size: Config.fontSizeIconSmall
                    color: root.accent
                }

                WidgetText {
                    id: text
                    anchors.left: tick.right
                    anchors.leftMargin: Config.spacing
                    anchors.right: gone.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.text
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    font.strikeout: row.modelData.done
                    color: row.modelData.done ? root.inkMuted : root.ink
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.service.toggle(row.index)
                }

                WidgetButton {
                    id: gone
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    opacity: rowHover.hovered ? 1 : 0
                    widget: root
                    size: Config.fontSizeSmall * 2
                    // md-close
                    icon: "\u{f0156}"
                    onClicked: root.service.remove(row.index)
                }
            }
        }

        QsTextField {
            id: field
            width: parent.width
            color: root.track
            textColor: root.ink
            maximumLength: 300
            catchEscape: true
            enabled: root.service?.ready ?? false
            placeholder: root.tr("Add a task")
            onAccepted: {
                root.service.add(text);
                text = "";
            }
            onEscapePressed: {
                text = "";
                input.focus = false;
            }
        }
    }
}
