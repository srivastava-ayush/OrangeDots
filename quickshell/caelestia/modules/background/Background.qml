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

        // Material desktop widgets live in three vertical stacks (left, center
        // and right). Each stack lays its widgets out top-to-bottom so cards
        // never overlap; the shared tonal card lives in DesktopWidgetCard.
        Item {
            id: widgetLayer

            anchors.fill: parent
            z: 2

            // Match the taskbar's outer thickness and use it as the inset on all
            // four screen edges so widget padding is consistent everywhere.
            readonly property real edgeMargin: Tokens.sizes.bar.innerWidth + Math.max(Tokens.padding.small, Config.border.thickness) * 2
            readonly property real stackGap: Tokens.spacing.large

            function slotFor(id: string): var {
                switch (id) {
                case "clock":
                    return clockSlot;
                case "weather":
                    return weatherSlot;
                case "media":
                    return mediaSlot;
                case "vinyl":
                    return vinylSlot;
                case "battery":
                    return batterySlot;
                case "calendar":
                    return calendarSlot;
                default:
                    return null;
                }
            }

            function slotTargetX(slot: var): real {
                switch (slot.stack) {
                case "left":
                    return widgetLayer.edgeMargin;
                case "right":
                    return widgetLayer.width - slot.width - widgetLayer.edgeMargin;
                default:
                    return Math.round((widgetLayer.width - slot.width) / 2);
                }
            }

            function stackHeight(stack: string): real {
                let total = 0;
                let count = 0;
                for (const id of DesktopWidgets.order) {
                    const slot = widgetLayer.slotFor(id);
                    if (!slot || !slot.active || slot.stack !== stack)
                        continue;
                    total += slot.height;
                    count++;
                }
                if (count > 1)
                    total += widgetLayer.stackGap * (count - 1);
                return total;
            }

            function stackTop(stack: string): real {
                const total = widgetLayer.stackHeight(stack);
                const bottomTop = widgetLayer.height - widgetLayer.edgeMargin - total;
                switch (DesktopWidgets.stackAlignmentFor(stack)) {
                case "top":
                    return widgetLayer.edgeMargin;
                case "center": {
                    const centered = Math.round((widgetLayer.height - total) / 2);
                    return Math.max(widgetLayer.edgeMargin, Math.min(Math.max(widgetLayer.edgeMargin, bottomTop), centered));
                }
                default:
                    return Math.max(widgetLayer.edgeMargin, bottomTop);
                }
            }

            function slotTargetY(slot: var): real {
                let y = widgetLayer.stackTop(slot.stack);
                for (const id of DesktopWidgets.order) {
                    const other = widgetLayer.slotFor(id);
                    if (!other || !other.active || other.stack !== slot.stack)
                        continue;
                    if (other === slot)
                        break;
                    y += other.height + widgetLayer.stackGap;
                }
                return y;
            }

            function nearestStack(centerX: real): string {
                if (centerX < widgetLayer.width / 3)
                    return "left";
                if (centerX > widgetLayer.width * 2 / 3)
                    return "right";
                return "center";
            }

            function handleDrop(slot: var, centerX: real, centerY: real): void {
                const stack = widgetLayer.nearestStack(centerX);
                let beforeId = "";
                for (const id of DesktopWidgets.order) {
                    if (id === slot.widgetId)
                        continue;
                    const other = widgetLayer.slotFor(id);
                    if (!other || !other.active || other.stack !== stack)
                        continue;
                    if (centerY < other.y + other.height / 2) {
                        beforeId = id;
                        break;
                    }
                }
                DesktopWidgets.moveWidget(slot.widgetId, stack, beforeId);
            }

            DesktopWidgetSlot {
                id: clockSlot

                widgetId: "clock"
                stack: DesktopWidgets.clockStack
                targetX: widgetLayer.slotTargetX(clockSlot)
                targetY: widgetLayer.slotTargetY(clockSlot)
                asynchronous: true
                active: Config.background.desktopClock.enabled

                widget: Component {
                    DesktopClock {
                        wallpaper: behindClock
                        absX: clockSlot.x
                        absY: clockSlot.y
                    }
                }

                onDropRequested: (centerX, centerY) => widgetLayer.handleDrop(clockSlot, centerX, centerY)
            }

            DesktopWidgetSlot {
                id: weatherSlot

                widgetId: "weather"
                stack: DesktopWidgets.weatherStack
                targetX: widgetLayer.slotTargetX(weatherSlot)
                targetY: widgetLayer.slotTargetY(weatherSlot)
                asynchronous: true
                active: DesktopWidgets.weatherEnabled

                widget: Component {
                    DesktopWeather {
                        wallpaper: behindClock
                        absX: weatherSlot.x
                        absY: weatherSlot.y
                    }
                }

                onDropRequested: (centerX, centerY) => widgetLayer.handleDrop(weatherSlot, centerX, centerY)
            }

            DesktopWidgetSlot {
                id: mediaSlot

                widgetId: "media"
                stack: DesktopWidgets.mediaStack
                targetX: widgetLayer.slotTargetX(mediaSlot)
                targetY: widgetLayer.slotTargetY(mediaSlot)
                asynchronous: true
                active: DesktopWidgets.mediaEnabled && (!DesktopWidgets.mediaHideWhenIdle || Players.active !== null)

                widget: Component {
                    DesktopMedia {
                        wallpaper: behindClock
                        absX: mediaSlot.x
                        absY: mediaSlot.y
                    }
                }

                onDropRequested: (centerX, centerY) => widgetLayer.handleDrop(mediaSlot, centerX, centerY)
            }

            DesktopWidgetSlot {
                id: vinylSlot

                widgetId: "vinyl"
                stack: DesktopWidgets.vinylStack
                targetX: widgetLayer.slotTargetX(vinylSlot)
                targetY: widgetLayer.slotTargetY(vinylSlot)
                asynchronous: true
                interactive: true
                active: DesktopWidgets.vinylEnabled && (!DesktopWidgets.vinylHideWhenIdle || Players.active !== null)

                widget: Component {
                    DesktopVinyl {
                        wallpaper: behindClock
                        absX: vinylSlot.x
                        absY: vinylSlot.y
                    }
                }

                onDropRequested: (centerX, centerY) => widgetLayer.handleDrop(vinylSlot, centerX, centerY)
            }

            DesktopWidgetSlot {
                id: batterySlot

                widgetId: "battery"
                stack: DesktopWidgets.batteryStack
                targetX: widgetLayer.slotTargetX(batterySlot)
                targetY: widgetLayer.slotTargetY(batterySlot)
                asynchronous: true
                active: DesktopWidgets.batteryEnabled

                widget: Component {
                    DesktopBattery {
                        wallpaper: behindClock
                        absX: batterySlot.x
                        absY: batterySlot.y
                    }
                }

                onDropRequested: (centerX, centerY) => widgetLayer.handleDrop(batterySlot, centerX, centerY)
            }

            DesktopWidgetSlot {
                id: calendarSlot

                widgetId: "calendar"
                stack: DesktopWidgets.calendarStack
                targetX: widgetLayer.slotTargetX(calendarSlot)
                targetY: widgetLayer.slotTargetY(calendarSlot)
                asynchronous: true
                active: DesktopWidgets.calendarEnabled

                widget: Component {
                    DesktopCalendar {
                        wallpaper: behindClock
                        absX: calendarSlot.x
                        absY: calendarSlot.y
                    }
                }

                onDropRequested: (centerX, centerY) => widgetLayer.handleDrop(calendarSlot, centerX, centerY)
            }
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
                    text: qsTr("Drag into the left, center or right stack · double-click again or click outside to finish")
                    color: Colours.palette.m3inverseOnSurface
                    font: Tokens.font.label.medium
                }
            }
        }
    }
}
