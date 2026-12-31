pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components.controls
import qs.services
import qs.modules.settings.common

PageBase {
    id: root

    title: qsTr("Calendar widget")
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
            text: qsTr("Calendar widget")
        }

        ToggleRow {
            objectName: "desktopCalendarEnabled"
            first: true
            text: qsTr("Show calendar widget")
            subtext: qsTr("Display a mini month calendar on the wallpaper")
            checked: DesktopWidgets.calendarEnabled
            onToggled: DesktopWidgets.calendarEnabled = checked
        }

        SelectRow {
            objectName: "desktopCalendarStack"
            label: qsTr("Stack")
            subtext: qsTr("Which vertical stack holds the calendar card")
            enabled: DesktopWidgets.calendarEnabled
            opacity: enabled ? 1 : 0.5
            menuItems: root.stackItems
            active: root.stackItems[Math.max(0, root.stackValues.indexOf(DesktopWidgets.calendarStack))]
            onSelected: item => DesktopWidgets.calendarStack = root.stackValues[root.stackItems.indexOf(item)]
        }

        StepperRow {
            objectName: "desktopCalendarWidth"
            label: qsTr("Widget width (%)")
            subtext: qsTr("100% matches the calendar card width")
            enabled: DesktopWidgets.calendarEnabled
            opacity: enabled ? 1 : 0.5
            value: Math.round(DesktopWidgets.calendarWidth * 100)
            from: 50
            to: 200
            stepSize: 5
            onMoved: v => DesktopWidgets.calendarWidth = v / 100
        }

        StepperRow {
            objectName: "desktopCalendarScale"
            last: true
            label: qsTr("Widget size (%)")
            subtext: qsTr("Scales the calendar card independently")
            enabled: DesktopWidgets.calendarEnabled
            opacity: enabled ? 1 : 0.5
            value: Math.round(DesktopWidgets.calendarScale * 100)
            from: 50
            to: 200
            stepSize: 5
            onMoved: v => DesktopWidgets.calendarScale = v / 100
        }
    }
}
