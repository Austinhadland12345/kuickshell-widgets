// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted from the month calendar widget of iNiR, Copyright (C) 2025-2026 snowarch
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import qs.config
import qs.services
import qs.modules.desktopWidgets

DesktopWidget {
    id: root

    readonly property date today: TimeService.today
    // Months away from this one
    property int offset: 0
    readonly property date month: new Date(today.getFullYear(), today.getMonth() + offset, 1)
    readonly property real cell: contentWidth / 7
    readonly property real row: Config.fontSizeSmall * 2

    // Back to this month once nobody is looking
    onLiveChanged: offset = 0

    Column {
        width: root.contentWidth
        spacing: Config.padding / 2

        Item {
            width: parent.width
            height: back.height

            WidgetText {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - back.width * 2 - Config.padding * 2
                text: I18n.capitalize(root.month.toLocaleDateString(I18n.locale, I18n.trc("date format", "MMMM yyyy")))
                font.bold: true
                color: root.ink

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.offset = 0
                }
            }

            WidgetButton {
                id: back
                widget: root
                anchors.right: forward.left
                anchors.rightMargin: Config.padding
                size: Config.fontSizeSmall * 2
                icon: "\u{f0141}"
                onClicked: root.offset--
            }

            WidgetButton {
                id: forward
                widget: root
                anchors.right: parent.right
                size: Config.fontSizeSmall * 2
                icon: "\u{f0142}"
                onClicked: root.offset++
            }
        }

        DayOfWeekRow {
            width: parent.width
            height: root.row
            padding: 0
            spacing: 0
            locale: I18n.locale
            delegate: WidgetText {
                required property var model
                width: root.cell
                height: root.row
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: model.narrowName
                size: Config.fontSizeSmall
                color: root.inkMuted
            }
        }

        MonthGrid {
            width: parent.width
            height: root.row * 6
            padding: 0
            spacing: 0
            month: root.month.getMonth()
            year: root.month.getFullYear()
            locale: I18n.locale

            delegate: Item {
                id: day
                required property var model
                // The grid only sizes the days that exist when it is made, and a
                // widget loads piece by piece
                width: root.cell
                height: root.row
                readonly property bool inMonth: model.month === root.month.getMonth()
                readonly property bool isToday: model.day === root.today.getDate() && model.month === root.today.getMonth() && model.year === root.today.getFullYear()
                readonly property var holiday: HolidayService.holiday(model.year, model.month + 1, model.day)

                Rectangle {
                    anchors.centerIn: parent
                    visible: day.isToday
                    width: root.row
                    height: width
                    radius: width / 2
                    color: Config.accentColor
                }

                WidgetText {
                    anchors.centerIn: parent
                    text: day.model.day
                    size: Config.fontSizeSmall
                    font.bold: day.isToday || day.holiday !== null
                    color: day.isToday ? Config.textReverseColor : day.holiday ? root.danger : root.ink
                    opacity: day.inMonth ? 1 : 0.35
                }
            }
        }
    }
}
