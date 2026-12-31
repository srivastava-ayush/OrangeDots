pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components.controls
import qs.services
import qs.modules.settings.common

PageBase {
    id: root

    title: qsTr("Desktop clock")
    isSubPage: true

    readonly property var stackValues: ["left", "center", "right"]
    readonly property list<MenuItem> stackItems: [
        MenuItem {
            text: qsTr("Left stack")
        },
        MenuItem {
            text: qsTr("Center stack")
        },
        MenuItem {
            text: qsTr("Right stack")
        }
    ]

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        SectionHeader {
            first: true
            text: qsTr("Desktop clock")
        }

        ToggleRow {
            objectName: "desktopClockEnabled"
            first: true
            text: qsTr("Show desktop clock")
            subtext: qsTr("Overlay a large clock on the wallpaper")
            checked: Config.background.desktopClock.enabled
            onToggled: GlobalConfig.background.desktopClock.enabled = checked
        }

        SelectRow {
            objectName: "desktopClockStack"
            label: qsTr("Stack")
            subtext: qsTr("Which vertical stack holds the clock")
            menuItems: root.stackItems
            active: root.stackItems[Math.max(0, root.stackValues.indexOf(DesktopWidgets.clockStack))]
            onSelected: item => DesktopWidgets.clockStack = root.stackValues[root.stackItems.indexOf(item)]
        }

        StepperRow {
            objectName: "desktopClockScale"
            label: qsTr("Clock size (%)")
            subtext: qsTr("Scales the clock without changing other desktop elements")
            enabled: Config.background.desktopClock.enabled
            opacity: enabled ? 1 : 0.5
            value: Math.round(Config.background.desktopClock.scale * 100)
            from: 50
            to: 200
            stepSize: 5
            onMoved: v => GlobalConfig.background.desktopClock.scale = v / 100
        }

        StepperRow {
            objectName: "desktopClockWidth"
            label: qsTr("Widget width (%)")
            subtext: qsTr("100% matches the calendar card width")
            enabled: Config.background.desktopClock.enabled
            opacity: enabled ? 1 : 0.5
            value: Math.round(DesktopWidgets.clockWidth * 100)
            from: 50
            to: 200
            stepSize: 5
            onMoved: v => DesktopWidgets.clockWidth = v / 100
        }

        ToggleRow {
            objectName: "desktopClockInvert"
            last: true
            text: qsTr("Invert text colours")
            subtext: qsTr("Use dark text on bright wallpapers")
            checked: Config.background.desktopClock.invertColors
            onToggled: GlobalConfig.background.desktopClock.invertColors = checked
        }

        SectionHeader {
            text: qsTr("Clock background")
        }

        ToggleRow {
            objectName: "desktopClockBackground"
            first: true
            text: qsTr("Show background")
            subtext: qsTr("Place a translucent card behind the clock")
            checked: Config.background.desktopClock.background.enabled
            onToggled: GlobalConfig.background.desktopClock.background.enabled = checked
        }

        SliderRow {
            objectName: "desktopClockBackgroundOpacity"
            icon: "opacity"
            label: qsTr("Background opacity")
            valueLabel: `${Math.round(value * 100)}%`
            value: Config.background.desktopClock.background.opacity
            enabled: Config.background.desktopClock.background.enabled
            onMoved: v => GlobalConfig.background.desktopClock.background.opacity = v
        }

        ToggleRow {
            objectName: "desktopClockBackgroundBlur"
            last: true
            text: qsTr("Blur wallpaper behind clock")
            checked: Config.background.desktopClock.background.blur
            enabled: Config.background.desktopClock.background.enabled
            opacity: enabled ? 1 : 0.5
            onToggled: GlobalConfig.background.desktopClock.background.blur = checked
        }

        SectionHeader {
            text: qsTr("Clock shadow")
        }

        ToggleRow {
            objectName: "desktopClockShadow"
            first: true
            text: qsTr("Show shadow")
            subtext: qsTr("Keep the clock readable over busy wallpapers")
            checked: Config.background.desktopClock.shadow.enabled
            onToggled: GlobalConfig.background.desktopClock.shadow.enabled = checked
        }

        SliderRow {
            objectName: "desktopClockShadowOpacity"
            icon: "opacity"
            label: qsTr("Shadow opacity")
            valueLabel: `${Math.round(value * 100)}%`
            value: Config.background.desktopClock.shadow.opacity
            enabled: Config.background.desktopClock.shadow.enabled
            onMoved: v => GlobalConfig.background.desktopClock.shadow.opacity = v
        }

        SliderRow {
            objectName: "desktopClockShadowBlur"
            last: true
            icon: "blur_on"
            label: qsTr("Shadow blur")
            valueLabel: `${Math.round(value * 100)}%`
            value: Config.background.desktopClock.shadow.blur
            enabled: Config.background.desktopClock.shadow.enabled
            onMoved: v => GlobalConfig.background.desktopClock.shadow.blur = v
        }
    }
}
