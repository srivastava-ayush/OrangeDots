pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Caelestia.Config
import qs.components
import qs.components.containers
import qs.services

Variants {
    model: Screens.screens.filter(s => GlobalConfig.forScreen(s.name).background.enabled)

    StyledWindow {
        id: win

        required property ShellScreen modelData

        screen: modelData
        name: "background"
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: contentItem.Config.background.wallpaperEnabled ? WlrLayer.Background : WlrLayer.Bottom
        color: contentItem.Config.background.wallpaperEnabled ? "black" : "transparent"
        surfaceFormat.opaque: false

        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true

        ShellState.ComponentRef {
            screen: win.screen
            slot: "background"
            component: win
        }

        Item {
            id: behindClock

            anchors.fill: parent

            Loader {
                id: wallpaper

                asynchronous: true

                anchors.fill: parent
                active: Config.background.wallpaperEnabled

                sourceComponent: Wallpaper {}
            }

            Visualiser {
                anchors.fill: parent
                screen: win.modelData
                wallpaper: wallpaper
            }
        }

        // Clicking empty wallpaper exits arrange mode.
        MouseArea {
            anchors.fill: parent
            z: 1
            visible: DesktopWidgets.arranging
            enabled: visible
            acceptedButtons: Qt.LeftButton
            onClicked: DesktopWidgets.stopArrange()
        }

        // Material desktop widgets. Each widget is independently positioned and
        // scaled; the shared tonal card lives in DesktopWidgetCard.
        DesktopWidgetSlot {
            id: clockSlot

            widgetId: "clock"
            position: Config.background.desktopClock.position
            asynchronous: true
            active: Config.background.desktopClock.enabled

            widget: Component {
                DesktopClock {
                    wallpaper: behindClock
                    absX: clockSlot.x
                    absY: clockSlot.y
                }
            }

            onPositionCommitted: position => GlobalConfig.background.desktopClock.position = position
        }

        DesktopWidgetSlot {
            id: weatherSlot

            widgetId: "weather"
            position: DesktopWidgets.weatherPosition
            asynchronous: true
            active: DesktopWidgets.weatherEnabled

            widget: Component {
                DesktopWeather {
                    wallpaper: behindClock
                    absX: weatherSlot.x
                    absY: weatherSlot.y
                }
            }

            onPositionCommitted: position => DesktopWidgets.weatherPosition = position
        }

        DesktopWidgetSlot {
            id: mediaSlot

            widgetId: "media"
            position: DesktopWidgets.mediaPosition
            asynchronous: true
            active: DesktopWidgets.mediaEnabled && (!DesktopWidgets.mediaHideWhenIdle || Players.active !== null)

            widget: Component {
                DesktopMedia {
                    wallpaper: behindClock
                    absX: mediaSlot.x
                    absY: mediaSlot.y
                }
            }

            onPositionCommitted: position => DesktopWidgets.mediaPosition = position
        }

        DesktopWidgetSlot {
            id: batterySlot

            widgetId: "battery"
            position: DesktopWidgets.batteryPosition
            asynchronous: true
            active: DesktopWidgets.batteryEnabled

            widget: Component {
                DesktopBattery {
                    wallpaper: behindClock
                    absX: batterySlot.x
                    absY: batterySlot.y
                }
            }

            onPositionCommitted: position => DesktopWidgets.batteryPosition = position
        }

        DesktopWidgetSlot {
            id: calendarSlot

            widgetId: "calendar"
            position: DesktopWidgets.calendarPosition
            asynchronous: true
            active: DesktopWidgets.calendarEnabled

            widget: Component {
                DesktopCalendar {
                    wallpaper: behindClock
                    absX: calendarSlot.x
                    absY: calendarSlot.y
                }
            }

            onPositionCommitted: position => DesktopWidgets.calendarPosition = position
        }

        StyledRect {
            id: arrangeHint

            z: 40
            visible: DesktopWidgets.arranging
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Tokens.padding.extraLargeIncreased
            radius: Tokens.rounding.full
            color: Colours.palette.m3inverseSurface
            opacity: visible ? 0.96 : 0
            implicitWidth: hintRow.implicitWidth + Tokens.padding.largeIncreased * 2
            implicitHeight: hintRow.implicitHeight + Tokens.padding.small * 2

            Behavior on opacity {
                Anim {
                    type: Anim.DefaultEffects
                }
            }

            RowLayout {
                id: hintRow

                anchors.centerIn: parent
                spacing: Tokens.spacing.small

                MaterialIcon {
                    text: "open_with"
                    color: Colours.palette.m3inverseOnSurface
                    fontStyle: Tokens.font.icon.small
                }

                StyledText {
                    text: qsTr("Drag to move · double-click again or click outside to finish")
                    color: Colours.palette.m3inverseOnSurface
                    font: Tokens.font.label.medium
                }
            }
        }
    }
}
