pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.modules.settings
import qs.services

RowLayout {
    id: root

    required property ScreenState screenState

    spacing: Tokens.spacing.small

    function takeFullScreenshot(): void {
        root.screenState.dashboard = false;
        screenshotTimer.restart();
    }

    ActionTile {
        objectName: "overviewQuickWallpaper"
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredWidth: 0
        icon: "wallpaper"
        text: qsTr("Wallpaper")
        onClicked: {
            root.screenState.dashboard = false;
            if (ShellState.wallpaperSwitcher)
                ShellState.wallpaperSwitcher.open();
            else
                Quickshell.execDetached(["orangeos", "shell", "wallpaperswitcher", "open"]);
        }
    }

    ActionTile {
        objectName: "overviewQuickScreenshot"
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredWidth: 0
        icon: "screenshot_monitor"
        text: qsTr("Screenshot")
        onClicked: root.takeFullScreenshot()
    }

    ActionTile {
        objectName: "overviewQuickSettings"
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredWidth: 0
        icon: "settings"
        text: qsTr("Settings")
        onClicked: {
            root.screenState.dashboard = false;
            SettingsWindows.openPage("appearance", []);
        }
    }

    Timer {
        id: screenshotTimer

        interval: 350
        repeat: false
        onTriggered: {
            const configHome = Quickshell.env("XDG_CONFIG_HOME") || `${Quickshell.env("HOME")}/.config`;
            Quickshell.execDetached(["bash", `${configHome}/hypr/scripts/screenshot.sh`]);
        }
    }

    component ActionTile: ButtonBase {
        id: tile

        required property string icon
        required property string text

        implicitWidth: 104
        implicitHeight: 76
        type: ButtonBase.Tonal
        defaultRadius: Tokens.rounding.extraLarge
        inactiveColour: Colours.tPalette.m3surfaceContainerHigh
        inactiveOnColour: Colours.palette.m3onSurface
        activeColour: Colours.palette.m3secondaryContainer
        activeOnColour: Colours.palette.m3onSecondaryContainer

        MaterialIcon {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 1
            text: tile.icon
            fontStyle: Tokens.font.icon.medium
            color: tile.disabled ? tile.disabledOnColour : Colours.palette.m3primary
        }

        StyledRect {
            id: tooltip

            z: 10
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.top
            anchors.bottomMargin: Tokens.spacing.small
            implicitWidth: tooltipLabel.implicitWidth + Tokens.padding.medium * 2
            implicitHeight: tooltipLabel.implicitHeight + Tokens.padding.extraSmall * 2
            radius: Tokens.rounding.full
            color: Colours.palette.m3inverseSurface
            opacity: tile.hovered ? 1 : 0
            visible: opacity > 0
            scale: tile.hovered ? 1 : 0.9

            Behavior on opacity {
                Anim {
                    type: Anim.FastEffects
                }
            }

            Behavior on scale {
                Anim {
                    type: Anim.FastEffects
                }
            }

            StyledText {
                id: tooltipLabel

                anchors.centerIn: parent
                text: tile.text
                font: Tokens.font.label.small
                color: Colours.palette.m3inverseOnSurface
            }
        }
    }
}
