// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted from the notes widget of iNiR, Copyright (C) 2025-2026 snowarch
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import qs.config
import qs.modules.desktopWidgets

DesktopWidget {
    id: root

    property int page: 0
    property bool confirming: false
    readonly property var notes: service?.notes ?? [""]
    readonly property int index: Math.max(0, Math.min(page, notes.length - 1))
    readonly property string saved: notes[index]

    // Typing changes the text first, so only what came from elsewhere (the
    // other page, another screen) is put back into the field
    onSavedChanged: if (input.text !== saved)
        input.text = saved
    onIndexChanged: confirming = false

    Timer {
        running: root.confirming
        interval: 4000
        onTriggered: root.confirming = false
    }

    Column {
        width: root.contentWidth
        spacing: Config.spacing

        Item {
            width: parent.width
            height: addButton.height

            WidgetText {
                anchors.verticalCenter: parent.verticalCenter
                text: root.notes.length > 1 ? root.tr("Note %1 of %2", root.index + 1, root.notes.length) : root.tr("Note")
                size: Config.fontSizeSmall
                font.bold: true
                color: root.accentInk
            }

            Row {
                anchors.right: parent.right
                spacing: Config.padding

                SmallButton {
                    visible: root.notes.length > 1
                    icon: "\u{f0141}"
                    onClicked: root.page = (root.index + root.notes.length - 1) % root.notes.length
                }

                SmallButton {
                    visible: root.notes.length > 1
                    icon: "\u{f0142}"
                    onClicked: root.page = (root.index + 1) % root.notes.length
                }

                SmallButton {
                    visible: root.notes.length > 1 || root.saved !== ""
                    // md-delete_outline
                    icon: "\u{f09e7}"
                    text: root.confirming ? root.tr("Delete?") : ""
                    ink: root.confirming ? root.danger : root.ink
                    onClicked: {
                        if (root.confirming)
                            root.service?.remove(root.index);
                        root.confirming = !root.confirming;
                    }
                }

                SmallButton {
                    id: addButton
                    // md-plus
                    icon: "\u{f0415}"
                    enabled: root.service?.ready ?? false
                    onClicked: root.page = root.service.add()
                }
            }
        }

        ScrollView {
            id: scroller
            width: parent.width
            height: Config.fontSizeNormal * 9
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

            TextArea {
                id: input
                width: scroller.width
                padding: 0
                background: null
                readOnly: !(root.service?.ready ?? false)
                text: ""
                textFormat: TextEdit.PlainText
                wrapMode: TextEdit.Wrap
                font.family: Config.font
                font.pixelSize: Config.fontSizeNormal
                color: root.ink
                selectionColor: Qt.alpha(root.accent, 0.4)
                selectedTextColor: root.ink
                placeholderText: root.tr("Write something…")
                placeholderTextColor: root.inkMuted
                onTextChanged: if (activeFocus)
                    root.service?.write(root.index, text)
                Keys.onEscapePressed: focus = false
                Component.onCompleted: text = root.saved
            }
        }
    }

    component SmallButton: WidgetButton {
        widget: root
        size: Config.fontSizeSmall * 2
    }
}
