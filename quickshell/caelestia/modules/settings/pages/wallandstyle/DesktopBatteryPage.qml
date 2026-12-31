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
            objectName: "desktopBatteryStack"
            label: qsTr("Stack")
            subtext: qsTr("Which vertical stack holds the battery card")
            enabled: DesktopWidgets.batteryEnabled
            opacity: enabled ? 1 : 0.5
            menuItems: root.stackItems
            active: root.stackItems[Math.max(0, root.stackValues.indexOf(DesktopWidgets.batteryStack))]
            onSelected: item => DesktopWidgets.batteryStack = root.stackValues[root.stackItems.indexOf(item)]
        }

        StepperRow {
            objectName: "desktopBatteryWidth"
            label: qsTr("Widget width (%)")
            subtext: qsTr("100% matches the calendar card width")
            enabled: DesktopWidgets.batteryEnabled
            opacity: enabled ? 1 : 0.5
            value: Math.round(DesktopWidgets.batteryWidth * 100)
            from: 50
            to: 200
            stepSize: 5
            onMoved: v => DesktopWidgets.batteryWidth = v / 100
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
