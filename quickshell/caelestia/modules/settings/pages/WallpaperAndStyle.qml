pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Components
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.components.images
import qs.services
import qs.modules.settings.common

PageBase {
    id: root

    // Lock screen background: the live screen capture blurred at lock time, or
    // the desktop wallpaper. Mapped to GlobalConfig.lock.useWallpaper.
    readonly property list<MenuItem> lockBackgroundItems: [
        MenuItem {
            icon: "blur_on"
            text: qsTr("Active screen blur")
        },
        MenuItem {
            icon: "wallpaper"
            text: qsTr("Desktop wallpaper")
        }
    ]

    title: qsTr("Desktop & style")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.large

        StyledClippingRect {
            id: wallWrapper

            Layout.alignment: Qt.AlignHCenter
            implicitWidth: {
                const screen = root.nState.screen;
                return implicitHeight / screen.height * screen.width;
            }
            implicitHeight: {
                const screen = root.nState.screen;
                const cWidth = root.cappedWidth;
                return Math.min(Math.round(cWidth * 0.4), cWidth / screen.width * screen.height);
            }

            color: Colours.tPalette.m3surfaceContainer
            radius: Tokens.rounding.large

            Loader {
                anchors.centerIn: parent
                opacity: Config.background.wallpaperEnabled ? 0 : 1
                active: opacity > 0

                sourceComponent: ColumnLayout {
                    spacing: Tokens.spacing.extraSmall

                    MaterialIcon {
                        Layout.alignment: Qt.AlignHCenter
                        text: "hide_image"
                        color: Colours.palette.m3onSurfaceVariant
                        fontStyle: Tokens.font.icon.extraLarge
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: qsTr("Wallpaper disabled")
                        color: Colours.palette.m3onSurfaceVariant
                        font: Tokens.font.body.large
                    }
                }

                Behavior on opacity {
                    Anim {
                        type: Anim.SlowEffects
                    }
                }
            }

            Item {
                anchors.fill: parent
                opacity: Config.background.wallpaperEnabled ? 1 : 0

                Behavior on opacity {
                    Anim {
                        type: Anim.SlowEffects
                    }
                }

                Loader {
                    id: wallIndicatorLoader

                    anchors.centerIn: parent

                    opacity: 0
                    active: opacity > 0

                    sourceComponent: StyledRect {
                        implicitWidth: wallLoadingIndicator.implicitSize + Tokens.padding.largeIncreased * 2
                        implicitHeight: wallLoadingIndicator.implicitSize + Tokens.padding.largeIncreased * 2

                        color: Colours.palette.m3primaryContainer
                        radius: Tokens.rounding.full

                        LoadingIndicator {
                            id: wallLoadingIndicator

                            anchors.centerIn: parent
                            containsIcon: true
                            implicitSize: Math.min(wallWrapper.implicitWidth, wallWrapper.implicitHeight) * 0.4
                        }
                    }

                    Behavior on opacity {
                        Anim {
                            type: Anim.DefaultEffects
                        }
                    }
                }

                Timer {
                    id: wallLoadDebounceTimer

                    interval: 100
                    onTriggered: {
                        if (wallImg.status !== Image.Ready)
                            wallIndicatorLoader.opacity = 1;
                    }
                }

                FadeImage {
                    id: wallImg

                    anchors.fill: parent
                    source: Wallpapers.current
                    preventInit: wallIndicatorLoader.opacity > 0
                    fadeOutAnim: Anim.DefaultEffects
                    fadeInAnim: Anim.SlowEffects

                    onSourceChanged: wallLoadDebounceTimer.restart()

                    onStatusChanged: {
                        if (status === Image.Ready) {
                            wallLoadDebounceTimer.stop();
                            wallIndicatorLoader.opacity = 0;
                        }
                    }
                }
            }
        }

        ButtonRow {
            Layout.alignment: Qt.AlignHCenter
            spacing: Tokens.spacing.small

            IconTextButton {
                icon: "wallpaper"
                text: qsTr("Wallpapers")
                font: Tokens.font.body.large
                isRound: true
                shapeMorph: true
                type: IconTextButton.Tonal
                horizontalPadding: Tokens.padding.extraLarge
                verticalPadding: Tokens.padding.medium
                onClicked: root.nState.openSubPage(1) // Wallpaper page
            }

            IconTextButton {
                icon: "palette"
                objectName: "shellColorsSettings"
                text: qsTr("Shell Colors")
                font: Tokens.font.body.large
                isRound: true
                shapeMorph: true
                type: IconTextButton.Tonal
                horizontalPadding: Tokens.padding.extraLarge
                verticalPadding: Tokens.padding.medium
                onClicked: root.nState.openSubPage(3) // Shell Colors page
            }
        }

        SectionHeader {
            text: qsTr("Appearance")
        }

        NavRow {
            objectName: "interfaceSettings"
            first: true
            icon: "tune"
            text: qsTr("Interface")
            subtext: qsTr("Rounding, spacing, fonts, animation")
            onClicked: root.nState.openSubPage(4) // Interface page
        }

        NavRow {
            objectName: "desktopSettings"
            last: true
            icon: "desktop_windows"
            text: qsTr("Desktop widgets")
            subtext: qsTr("Clock, weather, media, battery and calendar widgets")
            onClicked: root.nState.openSubPage(5) // Desktop widgets page
        }

        SectionHeader {
            text: qsTr("Lock screen")
        }

        SelectRow {
            objectName: "lockBackgroundSource"

            first: true
            menuOnTop: true
            label: qsTr("Background")
            subtext: Config.lock.useWallpaper ? qsTr("Uses the desktop wallpaper") : qsTr("Blurs a capture of the screen taken when locking")
            menuItems: root.lockBackgroundItems
            active: root.lockBackgroundItems[Config.lock.useWallpaper ? 1 : 0]
            onSelected: item => GlobalConfig.lock.useWallpaper = root.lockBackgroundItems.indexOf(item) === 1
        }

        SliderRow {
            objectName: "lockBackgroundBlur"

            last: true
            icon: "blur_on"
            label: qsTr("Background blur")
            valueLabel: `${Math.round(LockScreenConfig.blurStrength * 100)}%`
            value: LockScreenConfig.blurStrength
            onMoved: value => LockScreenConfig.backgroundBlur = value
        }
    }
}
