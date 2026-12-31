pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components.controls
import qs.services
import qs.modules.settings.common

PageBase {
    id: root

    title: qsTr("Weather widget")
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
            text: qsTr("Weather widget")
        }

        ToggleRow {
            objectName: "desktopWeatherEnabled"
            first: true
            text: qsTr("Show weather widget")
            subtext: qsTr("Display current conditions on the wallpaper")
            checked: DesktopWidgets.weatherEnabled
            onToggled: DesktopWidgets.weatherEnabled = checked
        }

        SelectRow {
            objectName: "desktopWeatherStack"
            label: qsTr("Stack")
            subtext: qsTr("Which vertical stack holds the weather card")
            enabled: DesktopWidgets.weatherEnabled
            opacity: enabled ? 1 : 0.5
            menuItems: root.stackItems
            active: root.stackItems[Math.max(0, root.stackValues.indexOf(DesktopWidgets.weatherStack))]
            onSelected: item => DesktopWidgets.weatherStack = root.stackValues[root.stackItems.indexOf(item)]
        }

        StepperRow {
            objectName: "desktopWeatherWidth"
            label: qsTr("Widget width (%)")
            subtext: qsTr("100% matches the calendar card width")
            enabled: DesktopWidgets.weatherEnabled
            opacity: enabled ? 1 : 0.5
            value: Math.round(DesktopWidgets.weatherWidth * 100)
            from: 50
            to: 200
            stepSize: 5
            onMoved: v => DesktopWidgets.weatherWidth = v / 100
        }

        StepperRow {
            objectName: "desktopWeatherScale"
            label: qsTr("Widget size (%)")
            subtext: qsTr("Scales the weather card independently")
            enabled: DesktopWidgets.weatherEnabled
            opacity: enabled ? 1 : 0.5
            value: Math.round(DesktopWidgets.weatherScale * 100)
            from: 50
            to: 200
            stepSize: 5
            onMoved: v => DesktopWidgets.weatherScale = v / 100
        }

        TextFieldRow {
            objectName: "desktopWeatherLocation"
            last: true
            label: qsTr("Weather location")
            subtext: qsTr("City name, or latitude, longitude for an exact location")
            placeholderText: qsTr("London or 51.51, -0.13")
            maximumLength: 128
            value: GlobalConfig.services.weatherLocation
            onEditingFinished: value => GlobalConfig.services.weatherLocation = value.trim()
        }
    }
}
