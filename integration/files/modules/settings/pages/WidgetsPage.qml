pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import "../rows/"
import "../../../components/"

// Desktop widgets: what each screen shows, each widget's options, and the
// ones that can be installed
ColumnLayout {
    id: root

    property int screenIndex: 0
    readonly property var screens: Quickshell.screens.map(s => s.name)
    readonly property string screenName: screens[Math.min(screenIndex, screens.length - 1)] ?? ""
    readonly property bool ready: DesktopWidgetsService.installedIds.length > 0
    // Id whose removal was asked once: the second click removes it
    property string confirming: ""

    spacing: Config.spacing * 3
    Component.onCompleted: DesktopWidgetsService.refresh()

    Timer {
        running: root.confirming !== ""
        interval: 4000
        onTriggered: root.confirming = ""
    }

    SettingsGroup {
        title: I18n.tr("Desktop")

        ToggleRow {
            label: I18n.tr("Show widgets on the desktop")
            description: I18n.tr("They sit on the wallpaper, behind the windows")
            path: "desktopWidgets.enabled"
            checked: DesktopWidgetsService.enabled
        }

        SettingRow {
            id: arrangeRow
            label: I18n.tr("Arrange")
            description: I18n.tr("Drag, resize, add and take away. Also by right-clicking a widget")
            enabled: DesktopWidgetsService.enabled && root.ready

            ActionButton {
                // md-cursor_move
                icon: "\u{f01be}"
                text: I18n.tr("Arrange")
                baseColor: arrangeRow.controlColor
                onClicked: DesktopWidgetsService.edit()
            }
        }

        SettingRow {
            visible: root.screens.length > 1
            label: I18n.tr("Screen")
            description: I18n.tr("Each screen has its own widgets")

            SegmentedControl {
                Layout.preferredWidth: Config.fontSizeNormal * 8 * root.screens.length
                options: root.screens.map(s => ({
                            label: s
                        }))
                currentIndex: root.screenIndex
                onSelected: index => root.screenIndex = index
            }
        }
    }

    SettingsGroup {
        title: I18n.tr("Installed")
        visible: root.ready

        Repeater {
            model: ScriptModel {
                values: DesktopWidgetsService.installedIds
            }

            SettingRow {
                id: row
                required property string modelData
                readonly property var manifest: DesktopWidgetsService.manifest(modelData) ?? {}
                readonly property bool shown: DesktopWidgetsService.isShown(root.screenName, modelData)

                label: DesktopWidgetsService.tr(modelData, manifest.name ?? modelData)
                description: [manifest.description, manifest.privacy].filter(t => t).map(t => DesktopWidgetsService.tr(modelData, t)).join(". ")
                belowVisible: shown && (manifest.options ?? []).length > 0

                ActionButton {
                    // md-delete_outline
                    icon: "\u{f09e7}"
                    text: root.confirming === row.modelData ? I18n.tr("Remove?") : ""
                    textColor: root.confirming === row.modelData ? Config.errorColor : Config.subtextColor
                    baseColor: row.controlColor
                    enabled: !DesktopWidgetsService.busy
                    onClicked: {
                        if (root.confirming !== row.modelData) {
                            root.confirming = row.modelData;
                            return;
                        }
                        root.confirming = "";
                        DesktopWidgetsService.run(["remove", row.modelData]);
                    }
                }

                QsSwitch {
                    checked: row.shown
                    onToggled: {
                        checked ? DesktopWidgetsService.show(root.screenName, row.modelData) : DesktopWidgetsService.hide(root.screenName, row.modelData);
                        checked = Qt.binding(() => row.shown);
                    }
                }

                below: ColumnLayout {
                    Layout.fillWidth: true
                    width: parent?.width ?? 0
                    spacing: Config.padding

                    Repeater {
                        model: row.manifest.options ?? []

                        WidgetOption {
                            required property var modelData
                            widgetId: row.modelData
                            option: modelData
                        }
                    }
                }
            }
        }
    }

    SettingsGroup {
        title: I18n.tr("More widgets")

        SettingRow {
            id: updateRow
            label: DesktopWidgetsService.busy ? I18n.tr("Working…") : root.ready ? I18n.tr("Update widgets") : I18n.tr("No widgets installed yet")
            description: DesktopWidgetsService.error !== "" ? DesktopWidgetsService.error : I18n.tr("Gets them from the Kuickshell widget repository on GitHub")
            descriptionColor: DesktopWidgetsService.error !== "" ? Config.errorColor : Config.subtextColor

            Spinner {
                running: DesktopWidgetsService.busy
                size: Config.fontSizeIconSmall
                color: Config.subtextColor
            }

            ActionButton {
                visible: !DesktopWidgetsService.busy
                // md-download
                icon: "\u{f01da}"
                text: root.ready ? I18n.tr("Update") : I18n.tr("Install all")
                baseColor: updateRow.controlColor
                onClicked: DesktopWidgetsService.run(root.ready ? ["update"] : ["install", "--default"])
            }
        }

        Repeater {
            model: ScriptModel {
                values: root.ready ? DesktopWidgetsService.availableIds : []
            }

            SettingRow {
                id: available
                required property string modelData
                readonly property var manifest: DesktopWidgetsService.manifest(modelData) ?? {}
                label: DesktopWidgetsService.tr(modelData, manifest.name ?? modelData)
                description: [manifest.description, manifest.privacy].filter(t => t).map(t => DesktopWidgetsService.tr(modelData, t)).join(". ")

                ActionButton {
                    icon: "\u{f01da}"
                    text: I18n.tr("Install")
                    baseColor: available.controlColor
                    enabled: !DesktopWidgetsService.busy
                    onClicked: DesktopWidgetsService.run(["install", available.modelData])
                }
            }
        }
    }

    // One option of a widget, as its manifest describes it
    component WidgetOption: RowLayout {
        id: optionRow

        required property string widgetId
        required property var option
        readonly property var value: DesktopWidgetsService.option(widgetId, option.key)

        function save(next: var): void {
            DesktopWidgetsService.setOption(widgetId, option.key, next);
        }

        Layout.fillWidth: true
        spacing: Config.spacing

        Text {
            Layout.fillWidth: true
            text: DesktopWidgetsService.tr(optionRow.widgetId, optionRow.option.label)
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            color: Config.subtextColor
            elide: Text.ElideRight
        }

        QsSwitch {
            visible: optionRow.option.type === "toggle"
            checked: optionRow.value === true
            onToggled: {
                optionRow.save(checked);
                checked = Qt.binding(() => optionRow.value === true);
            }
        }

        SegmentedControl {
            readonly property var choices: optionRow.option.choices ?? []
            visible: optionRow.option.type === "choice"
            Layout.preferredWidth: Config.fontSizeNormal * 7 * Math.max(1, choices.length)
            options: choices.map(c => ({
                        label: DesktopWidgetsService.tr(optionRow.widgetId, c.label)
                    }))
            currentIndex: Math.max(0, choices.findIndex(c => c.value === optionRow.value))
            onSelected: index => optionRow.save(choices[index].value)
        }

        QsTextField {
            id: field
            readonly property string saved: String(optionRow.value ?? "")
            visible: optionRow.option.type === "text" || optionRow.option.type === "file"
            Layout.preferredWidth: Config.fontSizeNormal * 18
            maximumLength: 400
            catchEscape: true
            text: saved
            onSavedChanged: if (!focused)
                text = saved
            onEditingFinished: if (text !== saved)
                optionRow.save(text)
            onEscapePressed: {
                text = saved;
                input.focus = false;
            }
        }

        ActionButton {
            visible: optionRow.option.type === "file"
            // md-folder_open
            icon: "\u{f0770}"
            size: Config.fontSizeNormal * 2
            onClicked: pickProc.running = true
        }

        Process {
            id: pickProc
            command: ["zenity", "--file-selection", "--title=" + DesktopWidgetsService.tr(optionRow.widgetId, optionRow.option.label)].concat(optionRow.option.folder ? ["--directory"] : ["--file-filter=Images | *.png *.jpg *.jpeg *.webp *.gif *.PNG *.JPG *.JPEG *.WEBP *.GIF"])
            stdout: StdioCollector {
                onStreamFinished: if (text.trim() !== "")
                    optionRow.save(text.trim())
            }
        }
    }
}
