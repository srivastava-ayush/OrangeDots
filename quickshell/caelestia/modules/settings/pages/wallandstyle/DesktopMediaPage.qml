pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components.controls
import qs.services
import qs.modules.settings.common

PageBase {
    id: root

    title: qsTr("Media widget")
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
            text: qsTr("Media widget")
        }

        ToggleRow {
            objectName: "desktopMediaEnabled"
            first: true
            text: qsTr("Show media widget")
            subtext: qsTr("Display the currently playing track on the wallpaper")
            checked: DesktopWidgets.mediaEnabled
            onToggled: DesktopWidgets.mediaEnabled = checked
        }

        ToggleRow {
            objectName: "desktopMediaHideWhenIdle"
            text: qsTr("Hide when nothing is playing")
            subtext: qsTr("Show the card only while a player is active")
            checked: DesktopWidgets.mediaHideWhenIdle
            enabled: DesktopWidgets.mediaEnabled
            opacity: enabled ? 1 : 0.5
            onToggled: DesktopWidgets.mediaHideWhenIdle = checked
        }

        SelectRow {
            objectName: "desktopMediaStack"
            label: qsTr("Stack")
            subtext: qsTr("Which vertical stack holds the media card")
            enabled: DesktopWidgets.mediaEnabled
            opacity: enabled ? 1 : 0.5
            menuItems: root.stackItems
            active: root.stackItems[Math.max(0, root.stackValues.indexOf(DesktopWidgets.mediaStack))]
            onSelected: item => DesktopWidgets.mediaStack = root.stackValues[root.stackItems.indexOf(item)]
        }

        StepperRow {
            objectName: "desktopMediaWidth"
            label: qsTr("Widget width (%)")
            subtext: qsTr("100% matches the calendar card width")
            enabled: DesktopWidgets.mediaEnabled
            opacity: enabled ? 1 : 0.5
            value: Math.round(DesktopWidgets.mediaWidth * 100)
            from: 50
            to: 200
            stepSize: 5
            onMoved: v => DesktopWidgets.mediaWidth = v / 100
        }

        StepperRow {
            objectName: "desktopMediaScale"
            last: true
            label: qsTr("Widget size (%)")
            subtext: qsTr("Scales the media card independently")
            enabled: DesktopWidgets.mediaEnabled
            opacity: enabled ? 1 : 0.5
            value: Math.round(DesktopWidgets.mediaScale * 100)
            from: 50
            to: 200
            stepSize: 5
            onMoved: v => DesktopWidgets.mediaScale = v / 100
        }
    }
}
