// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 The Kuickshell contributors. The idea of a desk
// companion comes from iNiR; the drawing and its moves are our own
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import Quickshell
import qs.config
import qs.services
import qs.modules.desktopWidgets

// A cat in the theme's colors: it blinks, naps late at night and hops when
// clicked. A picture of yours can take its place
DesktopWidget {
    id: root

    readonly property string picture: {
        const p = String(option("path") ?? "").trim().replace(/^~(?=\/|$)/, Quickshell.env("HOME"));
        return p.startsWith("/") ? "file://" + p.split("/").map(encodeURIComponent).join("/") : "";
    }
    readonly property bool own: picture !== "" && image.status !== Image.Error
    readonly property bool asleep: TimeService.hours >= 23 || TimeService.hours < 6
    property bool blinking: false
    readonly property color fur: accent
    readonly property color line: surface

    card: false
    cardWidth: 160
    inset: Config.padding

    Timer {
        running: root.live && !root.own && !root.asleep
        interval: root.blinking ? 140 : 3500
        repeat: true
        onTriggered: root.blinking = !root.blinking
    }

    Item {
        id: body
        width: root.contentWidth
        height: root.contentWidth

        AnimatedImage {
            id: image
            anchors.fill: parent
            visible: root.own
            source: root.picture
            playing: root.live
            fillMode: Image.PreserveAspectFit
        }

        // Drawn on a 100 x 100 sheet
        Item {
            visible: !root.own
            width: 100
            height: 100
            scale: body.width / 100
            transformOrigin: Item.TopLeft

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                // Tail
                ShapePath {
                    strokeColor: root.fur
                    strokeWidth: 9
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    PathSvg {
                        path: "M74 88 C96 90 96 66 84 62"
                    }
                }

                // Body, then head with ears
                ShapePath {
                    strokeColor: root.line
                    strokeWidth: 2
                    fillColor: root.fur
                    PathSvg {
                        path: "M26 96 C22 70 34 58 50 58 C66 58 78 70 74 96 Z"
                    }
                }
                ShapePath {
                    strokeColor: root.line
                    strokeWidth: 2
                    fillColor: root.fur
                    joinStyle: ShapePath.RoundJoin
                    PathSvg {
                        path: "M20 42 L22 12 L38 22 C46 20 54 20 62 22 L78 12 L80 42 C80 58 66 66 50 66 C34 66 20 58 20 42 Z"
                    }
                }

                // Nose and mouth
                ShapePath {
                    strokeColor: root.line
                    strokeWidth: 2.2
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    PathSvg {
                        path: "M43 52 Q46.5 56 50 52 Q53.5 56 57 52"
                    }
                }

                // Paws
                ShapePath {
                    strokeColor: root.line
                    strokeWidth: 2.2
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    PathSvg {
                        path: "M42 94 L42 84 M58 94 L58 84"
                    }
                }
            }

            Repeater {
                model: [35, 65]

                Rectangle {
                    required property int modelData
                    readonly property bool closed: root.asleep || root.blinking
                    x: modelData - width / 2
                    y: 42 - height / 2
                    width: 8
                    height: closed ? 2 : 11
                    radius: 4
                    color: root.line
                }
            }

            WidgetText {
                visible: root.asleep
                x: 80
                y: 2
                text: "z"
                size: 16
                font.bold: true
                color: root.ink
            }
        }

        SequentialAnimation {
            id: hop
            NumberAnimation {
                target: body
                property: "y"
                to: -Config.padding
                duration: Config.animDuration
                easing.type: Easing.OutQuad
            }
            NumberAnimation {
                target: body
                property: "y"
                to: 0
                duration: Config.animDurationLong
                easing.type: Easing.OutBounce
            }
        }

        TapHandler {
            onTapped: hop.restart()
        }
    }
}
