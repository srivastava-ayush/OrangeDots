pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Quickshell.Widgets
import M3Shapes
import Caelestia.Config
import qs.components
import qs.services

// Decorative Material You weather backdrop. Translucent sky washes keep the
// shell surface and foreground text readable while the sun/moon, clouds and
// precipitation give the card its Google Weather-style atmosphere.
ClippingRectangle {
    id: root

    required property bool isDay
    property bool cloudy: false
    property int code: -1
    property real daylight: isDay ? 1 : 0

    readonly property bool rainy: (code >= 51 && code <= 67) || (code >= 80 && code <= 82) || code >= 95
    readonly property bool snowy: (code >= 71 && code <= 77) || code === 85 || code === 86

    radius: Tokens.rounding.extraLarge
    color: "transparent"

    Behavior on daylight {
        Anim { type: Anim.SlowEffects }
    }

    // ---- Night -----------------------------------------------------------
    Item {
        anchors.fill: parent
        opacity: 1 - root.daylight

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.alpha("#12245c", Colours.light ? 0.30 : 0.66) }
                GradientStop { position: 0.55; color: Qt.alpha("#2f4b98", Colours.light ? 0.20 : 0.46) }
                GradientStop { position: 1; color: Qt.alpha("#684b9c", Colours.light ? 0.16 : 0.34) }
            }
        }

        // Soft moon halo in the top-right corner.
        Shape {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: -96
            anchors.rightMargin: -88
            width: 250
            height: 250
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: 0
                strokeColor: "transparent"
                fillGradient: RadialGradient {
                    centerX: 125
                    centerY: 125
                    centerRadius: 125
                    focalX: 125
                    focalY: 125

                    GradientStop { position: 0; color: Qt.alpha("#cfe0ff", Colours.light ? 0.38 : 0.28) }
                    GradientStop { position: 0.55; color: Qt.alpha("#9fb8ff", Colours.light ? 0.14 : 0.10) }
                    GradientStop { position: 1; color: Qt.alpha("#9fb8ff", 0) }
                }

                PathAngleArc {
                    centerX: 125
                    centerY: 125
                    radiusX: 125
                    radiusY: 125
                    startAngle: 0
                    sweepAngle: 360
                }
            }
        }

        MaterialIcon {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.rightMargin: -18
            anchors.topMargin: -20
            text: "bedtime"
            fill: 1
            fontStyle: Tokens.font.icon.builders.extraLarge.scale(2.1).build()
            color: Qt.alpha("#dbe7ff", Colours.light ? 0.34 : 0.44)
        }

        Repeater {
            model: [
                Qt.point(0.12, 0.16), Qt.point(0.28, 0.08), Qt.point(0.43, 0.20),
                Qt.point(0.58, 0.12), Qt.point(0.72, 0.34), Qt.point(0.16, 0.42),
                Qt.point(0.34, 0.56), Qt.point(0.88, 0.60), Qt.point(0.10, 0.72),
                Qt.point(0.48, 0.76), Qt.point(0.94, 0.22), Qt.point(0.64, 0.52)
            ]

            Rectangle {
                required property point modelData
                x: root.width * modelData.x
                y: root.height * modelData.y
                width: 2
                height: 2
                radius: 1
                color: Qt.alpha("#eef4ff", Colours.light ? 0.48 : 0.64)
            }
        }
    }

    // ---- Day -------------------------------------------------------------
    Item {
        anchors.fill: parent
        opacity: root.daylight

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.alpha("#2f8fe0", Colours.light ? 0.34 : 0.46) }
                GradientStop { position: 0.52; color: Qt.alpha("#8fd0ff", Colours.light ? 0.20 : 0.25) }
                GradientStop { position: 1; color: Qt.alpha("#e6f6ff", Colours.light ? 0.34 : 0.26) }
            }
        }

        // Warm sun halo peeking out of the top-right corner.
        Shape {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: -92
            anchors.rightMargin: -84
            width: 250
            height: 250
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: 0
                strokeColor: "transparent"
                fillGradient: RadialGradient {
                    centerX: 125
                    centerY: 125
                    centerRadius: 125
                    focalX: 125
                    focalY: 125

                    GradientStop { position: 0; color: Qt.alpha("#fff0a0", Colours.light ? 0.88 : 0.72) }
                    GradientStop { position: 0.5; color: Qt.alpha("#ffd54a", Colours.light ? 0.48 : 0.36) }
                    GradientStop { position: 1; color: Qt.alpha("#ffd166", 0) }
                }

                PathAngleArc {
                    centerX: 125
                    centerY: 125
                    radiusX: 125
                    radiusY: 125
                    startAngle: 0
                    sweepAngle: 360
                }
            }
        }

        MaterialShape {
            x: root.width - 82
            y: -54
            implicitSize: 124
            shape: MaterialShape.Sunny
            color: Qt.alpha("#ffe57a", Colours.light ? 0.62 : 0.48)
        }

        // Bright blueish-white light pooling near the bottom edge.
        Shape {
            id: horizonGlow

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            width: root.width
            height: root.height * 0.72
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: 0
                strokeColor: "transparent"
                fillGradient: RadialGradient {
                    centerX: horizonGlow.width / 2
                    centerY: horizonGlow.height
                    centerRadius: horizonGlow.width / 2
                    focalX: centerX
                    focalY: centerY

                    GradientStop { position: 0; color: Qt.alpha("#eef9ff", Colours.light ? 0.34 : 0.26) }
                    GradientStop { position: 0.55; color: Qt.alpha("#d6f0ff", Colours.light ? 0.16 : 0.12) }
                    GradientStop { position: 1; color: Qt.alpha("#d6f0ff", 0) }
                }

                PathAngleArc {
                    centerX: horizonGlow.width / 2
                    centerY: horizonGlow.height
                    radiusX: horizonGlow.width / 2
                    radiusY: horizonGlow.height
                    startAngle: 0
                    sweepAngle: 360
                }
            }
        }
    }

    // ---- Shared clouds ---------------------------------------------------
    MaterialIcon {
        x: root.width * 0.54
        y: root.height * 0.14
        text: "cloud"
        fill: 1
        fontStyle: Tokens.font.icon.builders.extraLarge.scale(3).build()
        color: Qt.alpha(Colours.light ? "#ffffff" : "#f2f7ff", root.cloudy ? (Colours.light ? 0.58 : 0.28) : (Colours.light ? 0.32 : 0.16))
    }

    MaterialIcon {
        x: root.width * 0.26
        y: root.height * 0.44
        text: "cloud"
        fill: 1
        fontStyle: Tokens.font.icon.builders.extraLarge.scale(1.9).build()
        color: Qt.alpha(Colours.light ? "#ffffff" : "#f2f7ff", root.cloudy ? (Colours.light ? 0.42 : 0.22) : (Colours.light ? 0.23 : 0.11))
    }

    // ---- Rain / snow accents --------------------------------------------
    Item {
        anchors.fill: parent
        visible: root.rainy || root.snowy
        opacity: root.daylight ? 0.9 : 0.7

        Repeater {
            model: root.rainy ? [
                Qt.point(0.14, 0.18), Qt.point(0.30, 0.30), Qt.point(0.46, 0.16),
                Qt.point(0.62, 0.34), Qt.point(0.78, 0.20), Qt.point(0.90, 0.38),
                Qt.point(0.22, 0.58), Qt.point(0.54, 0.66), Qt.point(0.82, 0.62)
            ] : []

            Rectangle {
                required property point modelData
                x: root.width * modelData.x
                y: root.height * modelData.y
                width: 2
                height: 16
                radius: 1
                rotation: 18
                color: Qt.alpha("#d8efff", Colours.light ? 0.42 : 0.30)
            }
        }

        Repeater {
            model: root.snowy ? [
                Qt.point(0.12, 0.22), Qt.point(0.28, 0.14), Qt.point(0.44, 0.30),
                Qt.point(0.60, 0.18), Qt.point(0.76, 0.34), Qt.point(0.90, 0.16),
                Qt.point(0.20, 0.62), Qt.point(0.50, 0.72), Qt.point(0.82, 0.58)
            ] : []

            Rectangle {
                required property point modelData
                x: root.width * modelData.x
                y: root.height * modelData.y
                width: 4
                height: 4
                radius: 2
                color: Qt.alpha("#f2f8ff", Colours.light ? 0.62 : 0.46)
            }
        }
    }
}
