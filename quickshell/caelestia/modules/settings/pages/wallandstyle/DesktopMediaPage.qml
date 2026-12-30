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

    readonly property var positionValues: ["top-left", "top-center", "top-right", "middle-left", "middle-center", "middle-right", "bottom-left", "bottom-center", "bottom-right"]
    readonly property list<MenuItem> positionItems: [
        MenuItem {
            text: qsTr("Top left")
        },
        MenuItem {
            text: qsTr("Top center")
        },
        MenuItem {
            text: qsTr("Top right")
        },
        MenuItem {
            text: qsTr("Middle left")
        },
        MenuItem {
            text: qsTr("Middle center")
        },
        MenuItem {
            text: qsTr("Middle right")
        },
        MenuItem {
            text: qsTr("Bottom left")
        },
        MenuItem {
            text: qsTr("Bottom center")
        },
        MenuItem {
            text: qsTr("Bottom right")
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
            objectName: "desktopMediaPosition"
            label: qsTr("Position")
            subtext: qsTr("Where the media card sits on the screen")
            enabled: DesktopWidgets.mediaEnabled
            opacity: enabled ? 1 : 0.5
            menuItems: root.positionItems
            active: root.positionItems[Math.max(0, root.positionValues.indexOf(DesktopWidgets.mediaPosition))]
            onSelected: item => DesktopWidgets.mediaPosition = root.positionValues[root.positionItems.indexOf(item)]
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
