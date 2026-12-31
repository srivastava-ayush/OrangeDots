pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services
import qs.utils

// Material 3 battery widget with a tonal circular progress ring, percentage and
// charge/power-profile status. Falls back to the active power profile on
// desktops without a laptop battery.
Item {
    id: root

    required property Item wallpaper
    required property real absX
    required property real absY

    property real widgetScale: DesktopWidgets.batteryScale
    property real widgetWidth: DesktopWidgets.batteryWidth
    readonly property bool hasCard: DesktopWidgets.cardBackground
    readonly property var device: UPower.displayDevice
    readonly property bool isLaptop: root.device.isLaptopBattery
    readonly property real percentage: root.device.percentage
    readonly property int percent: Math.round(root.percentage * 100)
    readonly property bool charging: [UPowerDeviceState.Charging, UPowerDeviceState.FullyCharged, UPowerDeviceState.PendingCharge].includes(root.device.state)
    readonly property bool full: root.device.state === UPowerDeviceState.FullyCharged
    readonly property bool low: root.isLaptop && UPower.onBattery && root.percentage <= 0.2
    readonly property string profileName: PowerProfile.toString(PowerProfiles.profile)
    readonly property string statusText: {
        if (!root.isLaptop)
            return qsTr("No battery detected");
        if (root.full)
            return qsTr("Fully charged");
        if (root.charging)
            return qsTr("Charging");
        if (!UPower.onBattery)
            return qsTr("Plugged in");
        return qsTr("On battery");
    }
    readonly property string detailText: {
        if (!root.isLaptop)
            return qsTr("Running on AC power");
        if (root.full)
            return qsTr("Ready to unplug");
        if (root.charging) {
            const d = root.duration(root.device.timeToFull);
            return d.length > 0 ? qsTr("%1 until full").arg(d) : qsTr("Estimating charge time");
        }
        const d = root.duration(root.device.timeToEmpty);
        return d.length > 0 ? qsTr("%1 remaining").arg(d) : qsTr("Estimating battery life");
    }
    readonly property color ink: root.hasCard ? Colours.palette.m3onSurface : Colours.palette.m3primary
    readonly property color inkMuted: root.hasCard ? Colours.palette.m3onSurfaceVariant : Colours.palette.m3secondary
    readonly property color accent: root.low ? Colours.palette.m3error : (root.hasCard ? Colours.palette.m3primary : Colours.palette.m3primaryContainer)
    readonly property color ringTrack: root.hasCard ? Colours.palette.m3secondaryContainer : Qt.alpha(Colours.palette.m3surfaceContainer, 0.72)

    function duration(seconds: int): string {
        if (!Number.isFinite(seconds) || seconds <= 0)
            return "";
        const hours = Math.floor(seconds / 3600);
        const mins = Math.floor((seconds % 3600) / 60);
        if (hours > 0)
            return `${hours}h ${mins}m`;
        return `${mins}m`;
    }

    implicitWidth: content.width
    implicitHeight: content.height * root.widgetScale

    DesktopWidgetCard {
        anchors.fill: parent
        wallpaper: root.wallpaper
        absX: root.absX
        absY: root.absY
        radius: Tokens.rounding.extraLargeIncreased * root.widgetScale
    }

    Item {
        id: content

        anchors.centerIn: parent
        width: DesktopWidgets.baseWidgetWidth * root.widgetWidth
        height: layout.implicitHeight + Tokens.padding.extraLarge * 2

        transform: Scale {
            origin.x: content.width / 2
            origin.y: content.height / 2
            xScale: root.widgetScale
            yScale: root.widgetScale
        }

        ColumnLayout {
            id: layout

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            width: DesktopWidgets.baseContentWidth * root.widgetWidth / root.widgetScale
            spacing: Tokens.spacing.medium

            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spacing.small

                MaterialIcon {
                    text: root.isLaptop ? "battery_android_full" : "power"
                    color: root.accent
                    fontStyle: Tokens.font.icon.small
                    fill: 1
                }

                StyledText {
                    Layout.fillWidth: true
                    text: root.isLaptop ? qsTr("BATTERY") : qsTr("POWER")
                    color: root.accent
                    font: Tokens.font.label.builders.small.weight(Font.Medium).build()
                    elide: Text.ElideRight
                }

                StyledText {
                    text: root.profileName
                    color: root.inkMuted
                    font: Tokens.font.label.small
                    elide: Text.ElideRight
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spacing.large

                Item {
                    Layout.preferredWidth: 72
                    Layout.preferredHeight: 72

                    CircularProgress {
                        anchors.fill: parent
                        value: root.isLaptop ? root.percentage : 1
                        strokeWidth: Tokens.padding.small
                        fgColour: root.accent
                        bgColour: root.ringTrack
                    }

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: root.isLaptop ? Icons.getBatteryIcon(root.percentage, root.charging) : "power"
                        color: root.accent
                        fontStyle: Tokens.font.icon.builders.large.scale(1.4).build()
                        fill: 1
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    StyledText {
                        Layout.fillWidth: true
                        text: root.isLaptop ? `${root.percent}%` : qsTr("Desktop")
                        color: root.ink
                        font: Tokens.font.headline.builders.medium.weight(Font.Medium).build()
                        elide: Text.ElideRight
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: root.statusText
                        color: root.inkMuted
                        font: Tokens.font.body.builders.medium.weight(Font.Medium).build()
                        elide: Text.ElideRight
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: root.detailText
                        color: root.inkMuted
                        font: Tokens.font.label.small
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }

    Behavior on widgetScale {
        Anim {}
    }

    Behavior on implicitWidth {
        Anim {
            type: Anim.StandardSmall
        }
    }

    Behavior on implicitHeight {
        Anim {
            type: Anim.StandardSmall
        }
    }
}
