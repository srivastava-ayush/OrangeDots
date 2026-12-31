pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.services

// Material 3 style digital clock: a large tonal numeral pair, a compact AM/PM
// chip, and the date tucked underneath, all sitting on an optional tonal card.
Item {
    id: root

    required property Item wallpaper
    required property real absX
    required property real absY

    property real clockScale: Config.background.desktopClock.scale
    property real widgetWidth: DesktopWidgets.clockWidth
    readonly property bool bgEnabled: Config.background.desktopClock.background.enabled
    readonly property bool blurEnabled: bgEnabled && Config.background.desktopClock.background.blur && !GameMode.enabled
    readonly property bool invertColors: Config.background.desktopClock.invertColors
    readonly property bool useLightSet: Colours.light ? !invertColors : invertColors
    readonly property color safePrimary: useLightSet ? Colours.palette.m3primaryContainer : Colours.palette.m3primary
    readonly property color safeSecondary: useLightSet ? Colours.palette.m3secondaryContainer : Colours.palette.m3secondary
    readonly property color safeTertiary: useLightSet ? Colours.palette.m3tertiaryContainer : Colours.palette.m3tertiary

    // Text over the wallpaper needs the shell's contrast-safe accents, while
    // text on the tonal card uses the Material surface roles directly.
    readonly property color primaryInk: bgEnabled ? Colours.palette.m3onSurface : safePrimary
    readonly property color secondaryInk: bgEnabled ? Colours.palette.m3onSurfaceVariant : safeSecondary
    readonly property color accentInk: bgEnabled ? Colours.palette.m3primary : safeTertiary
    readonly property color chipBg: bgEnabled ? Colours.palette.m3secondaryContainer : Qt.alpha(Colours.palette.m3surfaceContainer, 0.72)
    readonly property color chipInk: bgEnabled ? Colours.palette.m3onSecondaryContainer : safeSecondary

    implicitWidth: DesktopWidgets.baseWidgetWidth * root.widgetWidth
    implicitHeight: layout.implicitHeight + (Tokens.padding.largeIncreased * 2 * root.clockScale)

    Item {
        id: clockContainer

        anchors.fill: parent

        layer.enabled: Config.background.desktopClock.shadow.enabled
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Colours.palette.m3shadow
            shadowOpacity: Config.background.desktopClock.shadow.opacity
            shadowBlur: Config.background.desktopClock.shadow.blur
        }

        Loader {
            asynchronous: true
            anchors.fill: parent
            active: root.blurEnabled

            sourceComponent: MultiEffect {
                source: ShaderEffectSource {
                    sourceItem: root.wallpaper
                    sourceRect: Qt.rect(root.absX, root.absY, root.width, root.height)
                }
                maskSource: backgroundPlate
                maskEnabled: true
                blurEnabled: true
                blur: 1
                blurMax: 64
                autoPaddingEnabled: false
            }
        }

        StyledRect {
            id: backgroundPlate

            visible: root.bgEnabled
            anchors.fill: parent
            radius: Tokens.rounding.extraLargeIncreased * root.clockScale
            opacity: Config.background.desktopClock.background.opacity
            color: Colours.palette.m3surfaceContainerHigh

            layer.enabled: root.blurEnabled
        }

        ColumnLayout {
            id: layout

            anchors.centerIn: parent
            spacing: Tokens.spacing.extraSmall * root.clockScale

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: Tokens.spacing.small * root.clockScale

                StyledText {
                    text: Time.hourStr
                    font: Tokens.font.clock.size(Tokens.font.headline.medium.pointSize * 2.8 * root.clockScale).weight(Font.Medium).build()
                    color: root.primaryInk
                }

                StyledText {
                    text: ":"
                    font: Tokens.font.clock.size(Tokens.font.headline.medium.pointSize * 2.8 * root.clockScale).weight(Font.Medium).build()
                    color: root.primaryInk
                    opacity: 0.55
                }

                StyledText {
                    text: Time.minuteStr
                    font: Tokens.font.clock.size(Tokens.font.headline.medium.pointSize * 2.8 * root.clockScale).weight(Font.Medium).build()
                    color: root.primaryInk
                }

                Loader {
                    asynchronous: true
                    Layout.alignment: Qt.AlignTop
                    Layout.topMargin: Tokens.padding.medium * root.clockScale

                    active: GlobalConfig.services.useTwelveHourClock
                    visible: active

                    sourceComponent: StyledRect {
                        radius: Tokens.rounding.full
                        color: root.chipBg
                        implicitWidth: amPm.implicitWidth + Tokens.padding.medium * 1.5 * root.clockScale
                        implicitHeight: amPm.implicitHeight + Tokens.padding.extraSmall * 2 * root.clockScale

                        StyledText {
                            id: amPm

                            anchors.centerIn: parent
                            text: Time.amPmStr
                            font: Tokens.font.clock.size(Tokens.font.label.medium.pointSize * root.clockScale).weight(Font.DemiBold).build()
                            color: root.chipInk
                        }
                    }
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: Tokens.spacing.small * root.clockScale

                MaterialIcon {
                    Layout.alignment: Qt.AlignVCenter
                    text: "calendar_month"
                    color: root.accentInk
                    fontStyle: Tokens.font.icon.builders.small.scale(1.1 * root.clockScale).build()
                }

                StyledText {
                    text: Time.format("dddd, d MMMM")
                    font: Tokens.font.clock.size(Tokens.font.title.small.pointSize * 1.15 * root.clockScale).weight(Font.Medium).build()
                    color: root.secondaryInk
                }
            }
        }
    }

    Behavior on clockScale {
        Anim {}
    }

    Behavior on implicitWidth {
        Anim {
            type: Anim.StandardSmall
        }
    }

    Behavior on implicitHeight {
        Anim {
            type: Anim.StandardSmall
        }
    }
}
