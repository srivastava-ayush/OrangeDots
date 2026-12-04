pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import qs.components
import qs.services

Item {
    id: root

    required property real centerScale
    // 0 = compact white clock above the media player, 1 = the regular large
    // two-tone lock clock. The lock surface animates this so the media clock
    // visibly morphs into the password-layer clock instead of cross-fading.
    property real morph: 1
    property real mediaScale: 1

    // headline.medium.scale(2.4) at the media layer equals headline.large
    // scaled by 2.1 (28/32 ratio), so the media clock keeps its original size.
    readonly property real hourScale: 2.1 * root.mediaScale + (7 * root.centerScale - 2.1 * root.mediaScale) * root.morph
    readonly property real minuteScale: 2.1 * root.mediaScale + ((GlobalConfig.services.useTwelveHourClock ? 3.8 : 7) * root.centerScale - 2.1 * root.mediaScale) * root.morph
    readonly property color hourColour: root.mix(Qt.rgba(1, 1, 1, 1), Colours.palette.m3primary, root.morph)
    readonly property color minuteColour: root.mix(Qt.rgba(1, 1, 1, 1), Colours.palette.m3secondary, root.morph)
    readonly property real dateLift: dateLabel.implicitHeight + Tokens.spacing.extraSmall

    function calcTopOff(metrics: TextMetrics): real {
        return metrics.tightBoundingRect.y - metrics.boundingRect.y;
    }

    function mix(a, b, t): color {
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, a.a + (b.a - a.a) * t);
    }

    implicitWidth: hours.implicitWidth + minutes.implicitWidth + Tokens.spacing.small
    implicitHeight: hourMetrics.tightBoundingRect.height

    // Only the media layer shows a date; it fades out as the clock grows into
    // the lock clock. It is positioned absolutely so the vanilla layout and its
    // object transforms are unaffected.
    StyledText {
        id: dateLabel

        anchors.horizontalCenter: parent.horizontalCenter
        y: -root.dateLift
        text: Qt.formatDateTime(Time.date, "dddd, d MMMM")
        color: Qt.rgba(1, 1, 1, 0.7 * (1 - root.morph))
        font: Tokens.font.label.builders.medium.scale(root.mediaScale).build()
    }

    StyledText {
        id: hours

        y: -root.calcTopOff(hourMetrics)
        text: Time.hourStr
        color: root.hourColour
        font: Tokens.font.headline.builders.large.scale(root.hourScale).width(30).build()

        TextMetrics {
            id: hourMetrics

            text: hours.text
            font: hours.font
        }
    }

    StyledText {
        id: minutes

        anchors.right: parent.right
        y: -root.calcTopOff(minuteMetrics)

        text: Time.minuteStr
        color: root.minuteColour
        font: Tokens.font.headline.builders.large.scale(root.minuteScale).width(30).build()

        TextMetrics {
            id: minuteMetrics

            text: minutes.text
            font: minutes.font
        }
    }

    Loader {
        anchors.left: minutes.left
        anchors.leftMargin: minuteMetrics.tightBoundingRect.x
        y: hourMetrics.tightBoundingRect.height - implicitHeight
        // Part of the lock clock only; the media layer shows a plain time.
        opacity: root.morph

        active: GlobalConfig.services.useTwelveHourClock
        asynchronous: true

        sourceComponent: StyledRect {
            color: Colours.tPalette.m3surfaceContainerHigh
            radius: Tokens.rounding.large

            implicitWidth: minuteMetrics.tightBoundingRect.width
            implicitHeight: amPmMetrics.tightBoundingRect.height + Tokens.padding.large * 2

            StyledText {
                id: amPm

                anchors.centerIn: parent
                width: amPmMetrics.tightBoundingRect.width
                height: amPmMetrics.tightBoundingRect.height
                transform: Translate {
                    x: -amPmMetrics.tightBoundingRect.x
                    y: -root.calcTopOff(amPmMetrics)
                }

                text: Time.amPmStr
                color: Colours.palette.m3onSurface
                font: Tokens.font.headline.builders.small.scale(2 * root.centerScale).width(30).build()

                TextMetrics {
                    id: amPmMetrics

                    text: amPm.text
                    font: amPm.font
                }
            }
        }
    }
}
