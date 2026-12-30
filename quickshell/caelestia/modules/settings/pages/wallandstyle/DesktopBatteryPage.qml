pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components.controls
import qs.services
import qs.modules.settings.common

PageBase {
    id: root

    title: qsTr("Battery widget")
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
            text: qsTr("Battery widget")
        }

        ToggleRow {
            objectName: "desktopBatteryEnabled"
            first: true
            text: qsTr("Show battery widget")
            subtext: qsTr("Display charge level and power status on the wallpaper")
            checked: DesktopWidgets.batteryEnabled
            onToggled: DesktopWidgets.batteryEnabled = checked
        }

        SelectRow {
            objectName: "desktopBatteryPosition"
            label: qsTr("Position")
            subtext: qsTr("Where the battery card sits on the screen")
            enabled: DesktopWidgets.batteryEnabled
            opacity: enabled ? 1 : 0.5
            menuItems: root.positionItems
            active: root.positionItems[Math.max(0, root.positionValues.indexOf(DesktopWidgets.batteryPosition))]
            onSelected: item => DesktopWidgets.batteryPosition = root.positionValues[root.positionItems.indexOf(item)]
        }

        StepperRow {
            objectName: "desktopBatteryScale"
            last: true
            label: qsTr("Widget size (%)")
            subtext: qsTr("Scales the battery card independently")
            enabled: DesktopWidgets.batteryEnabled
            opacity: enabled ? 1 : 0.5
            value: Math.round(DesktopWidgets.batteryScale * 100)
            from: 50
            to: 200
            stepSize: 5
            onMoved: v => DesktopWidgets.batteryScale = v / 100
        }
    }
}
