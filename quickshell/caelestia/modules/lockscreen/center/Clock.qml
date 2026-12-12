pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import qs.components
import qs.components.effects
import qs.services

// iOS-style liquid-glass clock, kept deliberately simple: one font for both
// halves, so the hours and minutes are always the same height and share the
// same baseline. The glass fill is a gradient rectangle masked by the numerals
// themselves, and the whole row is scaled vertically once for the tall lock
// clock look — the item reports the stretched height, so it never overflows its
// slot in the lock column.
Item {
    id: root

    required property real centerScale

    readonly property real stretch: 1.16
    readonly property bool twelveHour: GlobalConfig.services.useTwelveHourClock
    readonly property font digitFont: Tokens.font.headline.builders.large.scale(7 * root.centerScale).width(30).build()

    implicitWidth: row.implicitWidth
    implicitHeight: Math.ceil(row.implicitHeight * root.stretch)
    // A font's text box is much taller than its capitals, so the numerals start
    // well below the top of this item. Anything stacked above the clock can use
    // this to tuck into that blank leading and sit right on the glass.
    readonly property real glyphTopInset: Math.round(row.implicitHeight * 0.18)

    Row {
        id: row

        anchors.centerIn: parent
        spacing: Tokens.spacing.small

        transform: Scale {
            origin.x: row.width / 2
            origin.y: row.height / 2
            yScale: root.stretch
        }

        // One half of the time. The text carries the shape (and keeps the clock
        // legible on its own); the gradient laid over it is masked by the same
        // glyphs, and both are the same size, which is what the mask samples
        // against.
        GlassDigits {
            value: Time.hourStr
            digitFont: root.digitFont
        }

        // Same font and glass fill as the digits, so the separator sits on the
        // same baseline and reads as part of the material.
        GlassDigits {
            value: ":"
            digitFont: root.digitFont
        }

        GlassDigits {
            value: Time.minuteStr
            digitFont: root.digitFont
        }
    }

    component GlassDigits: Item {
        id: digits

        required property string value
        required property font digitFont

        implicitWidth: shape.implicitWidth
        implicitHeight: shape.implicitHeight

        StyledText {
            id: shape

            anchors.fill: parent
            text: digits.value
            font: digits.digitFont
            color: Qt.rgba(1, 1, 1, 0.55)
            animate: false
            layer.enabled: true
        }

        Rectangle {
            anchors.fill: parent

            gradient: Gradient {
                orientation: Gradient.Vertical

                GradientStop {
                    position: 0
                    color: Qt.rgba(1, 1, 1, 0.9)
                }
                GradientStop {
                    position: 0.45
                    color: Qt.rgba(1, 1, 1, 0.55)
                }
                GradientStop {
                    position: 1
                    color: Qt.rgba(1, 1, 1, 0.16)
                }
            }

            layer.enabled: true
            layer.effect: Mask {
                maskSource: shape
            }
        }
    }

    Loader {
        x: root.implicitWidth + Tokens.spacing.extraSmall
        y: (root.implicitHeight - height) / 4

        active: root.twelveHour
        asynchronous: true

        sourceComponent: GlassRect {
            implicitWidth: amPmMetrics.tightBoundingRect.width + Tokens.padding.medium * 2
            implicitHeight: amPmMetrics.tightBoundingRect.height + Tokens.padding.small * 2

            StyledText {
                id: amPm

                anchors.centerIn: parent
                text: Time.amPmStr
                color: Qt.rgba(1, 1, 1, 0.9)
                animate: false
                font: Tokens.font.headline.builders.small.scale(1.6 * root.centerScale).width(30).build()

                TextMetrics {
                    id: amPmMetrics

                    text: amPm.text
                    font: amPm.font
                }
            }
        }
    }
}
