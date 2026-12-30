pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Caelestia.Config
import qs.components
import qs.services

// Shared Material 3 tonal card behind the desktop widgets. Mirrors the desktop
// clock's optional background plate, including an optional blurred wallpaper
// fill and drop shadow, so every widget reads as one family.
Item {
    id: root

    required property Item wallpaper
    required property real absX
    required property real absY

    property real radius: Tokens.rounding.extraLargeIncreased
    property color color: Colours.palette.m3surfaceContainerHigh
    property real cardOpacity: DesktopWidgets.cardOpacity
    property bool showCard: DesktopWidgets.cardBackground
    property bool blur: DesktopWidgets.cardBlur
    property bool shadow: DesktopWidgets.cardShadow

    readonly property bool blurEnabled: root.showCard && root.blur && !GameMode.enabled

    layer.enabled: root.showCard && root.shadow
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: Colours.palette.m3shadow
        shadowOpacity: 0.35
        shadowBlur: 0.65
        shadowVerticalOffset: 4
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

        visible: root.showCard
        anchors.fill: parent
        radius: root.radius
        opacity: root.cardOpacity
        color: root.color

        layer.enabled: root.blurEnabled
    }
}
