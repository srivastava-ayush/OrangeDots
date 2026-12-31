pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services
import qs.modules.settings.common

PageBase {
    id: root

    title: qsTr("Desktop widgets")
    isSubPage: true

    readonly property var stackAlignmentValues: ["top", "center", "bottom"]
    readonly property list<MenuItem> stackAlignmentItems: [
        MenuItem {
            text: qsTr("Top")
        },
        MenuItem {
            text: qsTr("Center")
        },
        MenuItem {
            text: qsTr("Bottom")
        }
    ]

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        SectionHeader {
            first: true
            text: qsTr("Widgets")
        }

        WidgetRow {
            objectName: "desktopClockWidgetRow"
            first: true
            icon: "schedule"
            text: qsTr("Clock")
            subtext: qsTr("Large Material 3 clock and date")
            checked: Config.background.desktopClock.enabled
            onToggled: checked => GlobalConfig.background.desktopClock.enabled = checked
            onNavigate: root.nState.openSubPage(6) // Desktop clock page
        }

        WidgetRow {
            objectName: "desktopVisualiserWidgetRow"
            icon: "graphic_eq"
            text: qsTr("Audio visualiser")
            subtext: qsTr("Draw music bars over the wallpaper")
            checked: Config.background.visualiser.enabled
            onToggled: checked => GlobalConfig.background.visualiser.enabled = checked
            onNavigate: root.nState.openSubPage(7) // Audio visualiser page
        }

        WidgetRow {
            objectName: "desktopWeatherWidgetRow"
            icon: "partly_cloudy_day"
            text: qsTr("Weather")
            subtext: qsTr("Current conditions and today's forecast")
            checked: DesktopWidgets.weatherEnabled
            onToggled: checked => DesktopWidgets.weatherEnabled = checked
            onNavigate: root.nState.openSubPage(8) // Weather widget page
        }

        WidgetRow {
            objectName: "desktopMediaWidgetRow"
            icon: "music_note"
            text: qsTr("Now playing")
            subtext: qsTr("Album art, track info and playback progress")
            checked: DesktopWidgets.mediaEnabled
            onToggled: checked => DesktopWidgets.mediaEnabled = checked
            onNavigate: root.nState.openSubPage(9) // Media widget page
        }

        WidgetRow {
            objectName: "desktopVinylWidgetRow"
            icon: "album"
            text: qsTr("Now playing vinyl")
            subtext: qsTr("Spinning album disc with hover playback controls")
            checked: DesktopWidgets.vinylEnabled
            onToggled: checked => DesktopWidgets.vinylEnabled = checked
            onNavigate: root.nState.openSubPage(12) // Vinyl widget page
        }

        WidgetRow {
            objectName: "desktopBatteryWidgetRow"
            icon: "battery_android_full"
            text: qsTr("Battery")
            subtext: qsTr("Charge ring and power status")
            checked: DesktopWidgets.batteryEnabled
            onToggled: checked => DesktopWidgets.batteryEnabled = checked
            onNavigate: root.nState.openSubPage(10) // Battery widget page
        }

        WidgetRow {
            objectName: "desktopCalendarWidgetRow"
            last: true
            icon: "calendar_month"
            text: qsTr("Mini calendar")
            subtext: qsTr("Compact month overview with today highlighted")
            checked: DesktopWidgets.calendarEnabled
            onToggled: checked => DesktopWidgets.calendarEnabled = checked
            onNavigate: root.nState.openSubPage(11) // Calendar widget page
        }

        SectionHeader {
            text: qsTr("Stack position")
        }

        SelectRow {
            objectName: "desktopLeftStackAlignment"
            first: true
            label: qsTr("Left stack")
            subtext: qsTr("Vertical alignment of the left widget stack")
            menuItems: root.stackAlignmentItems
            active: root.stackAlignmentItems[Math.max(0, root.stackAlignmentValues.indexOf(DesktopWidgets.leftStackAlignment))]
            onSelected: item => DesktopWidgets.leftStackAlignment = root.stackAlignmentValues[root.stackAlignmentItems.indexOf(item)]
        }

        SelectRow {
            objectName: "desktopCenterStackAlignment"
            label: qsTr("Center stack")
            subtext: qsTr("Vertical alignment of the center widget stack")
            menuItems: root.stackAlignmentItems
            active: root.stackAlignmentItems[Math.max(0, root.stackAlignmentValues.indexOf(DesktopWidgets.centerStackAlignment))]
            onSelected: item => DesktopWidgets.centerStackAlignment = root.stackAlignmentValues[root.stackAlignmentItems.indexOf(item)]
        }

        SelectRow {
            objectName: "desktopRightStackAlignment"
            last: true
            label: qsTr("Right stack")
            subtext: qsTr("Vertical alignment of the right widget stack")
            menuItems: root.stackAlignmentItems
            active: root.stackAlignmentItems[Math.max(0, root.stackAlignmentValues.indexOf(DesktopWidgets.rightStackAlignment))]
            onSelected: item => DesktopWidgets.rightStackAlignment = root.stackAlignmentValues[root.stackAlignmentItems.indexOf(item)]
        }

        SectionHeader {
            text: qsTr("Widget cards")
        }

        ToggleRow {
            objectName: "desktopWidgetCardBackground"
            first: true
            text: qsTr("Show card backgrounds")
            subtext: qsTr("Use tonal Material 3 cards behind new desktop widgets")
            checked: DesktopWidgets.cardBackground
            onToggled: DesktopWidgets.cardBackground = checked
        }

        SliderRow {
            objectName: "desktopWidgetCardOpacity"
            icon: "opacity"
            label: qsTr("Card opacity")
            valueLabel: `${Math.round(value * 100)}%`
            value: DesktopWidgets.cardOpacity
            enabled: DesktopWidgets.cardBackground
            opacity: enabled ? 1 : 0.5
            onMoved: v => DesktopWidgets.cardOpacity = v
        }

        ToggleRow {
            objectName: "desktopWidgetCardBlur"
            text: qsTr("Blur wallpaper behind cards")
            checked: DesktopWidgets.cardBlur
            enabled: DesktopWidgets.cardBackground
            opacity: enabled ? 1 : 0.5
            onToggled: DesktopWidgets.cardBlur = checked
        }

        ToggleRow {
            objectName: "desktopWidgetCardShadow"
            last: true
            text: qsTr("Card shadows")
            subtext: qsTr("Keep cards legible over busy wallpapers")
            checked: DesktopWidgets.cardShadow
            onToggled: DesktopWidgets.cardShadow = checked
        }
    }

    component WidgetRow: ConnectedRect {
        id: rowRoot

        property alias icon: iconLabel.text
        property alias text: label.text
        property alias subtext: subLabel.text
        property bool checked
        signal toggled(checked: bool)
        signal navigate

        Layout.fillWidth: true
        implicitHeight: row.implicitHeight + Tokens.padding.medium * 2

        StateLayer {
            id: stateLayer

            onClicked: rowRoot.navigate()
        }

        RowLayout {
            id: row

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.margins: Tokens.padding.largeIncreased

            spacing: Tokens.spacing.medium

            MaterialIcon {
                id: iconLabel

                color: Colours.palette.m3onSurfaceVariant
                fontStyle: Tokens.font.icon.medium
                fill: 1
            }

            Column {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    id: label

                    anchors.left: parent.left
                    anchors.right: parent.right

                    font: Tokens.font.body.small
                    elide: Text.ElideRight
                }

                StyledText {
                    id: subLabel

                    anchors.left: parent.left
                    anchors.right: parent.right

                    visible: text
                    color: Colours.palette.m3outline
                    font: Tokens.font.label.small
                    elide: Text.ElideRight
                }
            }

            StyledSwitch {
                id: toggle

                checked: rowRoot.checked
                onToggled: rowRoot.toggled(checked)
            }

            IconButton {
                type: IconButton.Text
                isRound: true
                icon: "chevron_right"
                onClicked: rowRoot.navigate()
            }
        }
    }
}
