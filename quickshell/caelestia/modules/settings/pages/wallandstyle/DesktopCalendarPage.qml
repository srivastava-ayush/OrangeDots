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
            objectName: "desktopCalendarPosition"
            label: qsTr("Position")
            subtext: qsTr("Where the calendar card sits on the screen")
            enabled: DesktopWidgets.calendarEnabled
            opacity: enabled ? 1 : 0.5
            menuItems: root.positionItems
            active: root.positionItems[Math.max(0, root.positionValues.indexOf(DesktopWidgets.calendarPosition))]
            onSelected: item => DesktopWidgets.calendarPosition = root.positionValues[root.positionItems.indexOf(item)]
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
