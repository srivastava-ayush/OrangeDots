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
            objectName: "desktopWeatherPosition"
            label: qsTr("Position")
            subtext: qsTr("Where the weather card sits on the screen")
            enabled: DesktopWidgets.weatherEnabled
            opacity: enabled ? 1 : 0.5
            menuItems: root.positionItems
            active: root.positionItems[Math.max(0, root.positionValues.indexOf(DesktopWidgets.weatherPosition))]
            onSelected: item => DesktopWidgets.weatherPosition = root.positionValues[root.positionItems.indexOf(item)]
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
