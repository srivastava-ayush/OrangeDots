pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components.controls
import qs.services
import qs.modules.settings.common

PageBase {
    id: root

    title: qsTr("Vinyl widget")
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
            text: qsTr("Vinyl widget")
        }

        ToggleRow {
            objectName: "desktopVinylEnabled"
            first: true
            text: qsTr("Show vinyl widget")
            subtext: qsTr("Display a spinning album disc with hover playback controls")
            checked: DesktopWidgets.vinylEnabled
            onToggled: DesktopWidgets.vinylEnabled = checked
        }

        ToggleRow {
            objectName: "desktopVinylHideWhenIdle"
            text: qsTr("Hide when nothing is playing")
            subtext: qsTr("Show the disc only while a player is active")
            checked: DesktopWidgets.vinylHideWhenIdle
            enabled: DesktopWidgets.vinylEnabled
            opacity: enabled ? 1 : 0.5
            onToggled: DesktopWidgets.vinylHideWhenIdle = checked
        }

        SelectRow {
            objectName: "desktopVinylStack"
            label: qsTr("Stack")
            subtext: qsTr("Which vertical stack holds the vinyl widget")
            enabled: DesktopWidgets.vinylEnabled
            opacity: enabled ? 1 : 0.5
            menuItems: root.stackItems
            active: root.stackItems[Math.max(0, root.stackValues.indexOf(DesktopWidgets.vinylStack))]
            onSelected: item => DesktopWidgets.vinylStack = root.stackValues[root.stackItems.indexOf(item)]
        }

        StepperRow {
            objectName: "desktopVinylWidth"
            label: qsTr("Widget width (%)")
            subtext: qsTr("100% matches the calendar card width")
            enabled: DesktopWidgets.vinylEnabled
            opacity: enabled ? 1 : 0.5
            value: Math.round(DesktopWidgets.vinylWidth * 100)
            from: 50
            to: 200
            stepSize: 5
            onMoved: v => DesktopWidgets.vinylWidth = v / 100
        }

        StepperRow {
            objectName: "desktopVinylScale"
            last: true
            label: qsTr("Widget size (%)")
            subtext: qsTr("Scales the vinyl widget independently")
            enabled: DesktopWidgets.vinylEnabled
            opacity: enabled ? 1 : 0.5
            value: Math.round(DesktopWidgets.vinylScale * 100)
            from: 50
            to: 200
            stepSize: 5
            onMoved: v => DesktopWidgets.vinylScale = v / 100
        }
    }
}
