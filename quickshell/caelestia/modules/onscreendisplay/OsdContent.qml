pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services
import qs.utils

Item {
    id: root

    required property Brightness.Monitor monitor
    required property ScreenState screenState

    required property real volume
    required property bool muted
    required property real sourceVolume
    required property bool sourceMuted
    required property real brightness

    implicitWidth: layout.implicitWidth + Tokens.padding.large + layout.anchors.horizontalCenterOffset * 2
    implicitHeight: layout.implicitHeight + Tokens.padding.large * 2 + layout.anchors.verticalCenterOffset * 2

    readonly property bool atBottom: Config.osd.position === "center-bottom"
    // Bottom placement lays the sliders out horizontally, so each one takes the
    // other axis's token size.
    readonly property int sliderWidth: atBottom ? Tokens.sizes.osd.sliderHeight : Tokens.sizes.osd.sliderWidth
    readonly property int sliderHeight: atBottom ? Tokens.sizes.osd.sliderWidth : Tokens.sizes.osd.sliderHeight

    GridLayout {
        id: layout

        anchors.centerIn: parent
        anchors.horizontalCenterOffset: atBottom ? 0 : CUtils.clamp(Tokens.padding.large - Config.border.thickness, 0, Tokens.padding.large) / 2
        anchors.verticalCenterOffset: atBottom ? CUtils.clamp(Tokens.padding.large - Config.border.thickness, 0, Tokens.padding.large) / 2 : 0
        columns: atBottom ? 3 : 1
        rowSpacing: Tokens.spacing.medium
        columnSpacing: Tokens.spacing.medium

        // Speaker volume
        CustomMouseArea {
            function onWheel(event: WheelEvent) {
                if (event.angleDelta.y > 0)
                    Audio.incrementVolume();
                else if (event.angleDelta.y < 0)
                    Audio.decrementVolume();
            }

            implicitWidth: root.sliderWidth
            implicitHeight: root.sliderHeight

            FilledSlider {
                anchors.fill: parent

                orientation: root.atBottom ? Qt.Horizontal : Qt.Vertical
                icon: Icons.getVolumeIcon(value, root.muted)
                value: root.volume
                to: GlobalConfig.services.maxVolume
                onMoved: Audio.setVolume(value)
            }
        }

        // Microphone volume
        WrappedLoader {
            shouldBeActive: Config.osd.enableMicrophone && (!Config.osd.enableBrightness || !root.screenState.session)

            sourceComponent: CustomMouseArea {
                function onWheel(event: WheelEvent) {
                    if (event.angleDelta.y > 0)
                        Audio.incrementSourceVolume();
                    else if (event.angleDelta.y < 0)
                        Audio.decrementSourceVolume();
                }

                implicitWidth: root.sliderWidth
                implicitHeight: root.sliderHeight

                FilledSlider {
                    anchors.fill: parent

                    orientation: root.atBottom ? Qt.Horizontal : Qt.Vertical
                    icon: Icons.getMicVolumeIcon(value, root.sourceMuted)
                    value: root.sourceVolume
                    to: GlobalConfig.services.maxVolume
                    onMoved: Audio.setSourceVolume(value)
                }
            }
        }

        // Brightness
        WrappedLoader {
            shouldBeActive: Config.osd.enableBrightness

            sourceComponent: CustomMouseArea {
                function onWheel(event: WheelEvent) {
                    const monitor = root.monitor;
                    if (!monitor)
                        return;
                    if (event.angleDelta.y > 0)
                        monitor.setBrightness(monitor.brightness + GlobalConfig.services.brightnessIncrement);
                    else if (event.angleDelta.y < 0)
                        monitor.setBrightness(monitor.brightness - GlobalConfig.services.brightnessIncrement);
                }

                implicitWidth: root.sliderWidth
                implicitHeight: root.sliderHeight

                FilledSlider {
                    anchors.fill: parent

                    orientation: root.atBottom ? Qt.Horizontal : Qt.Vertical
                    icon: `brightness_${(Math.round(value * 6) + 1)}`
                    value: root.brightness
                    onMoved: root.monitor?.setBrightness(value)
                }
            }
        }
    }

    component WrappedLoader: Loader {
        required property bool shouldBeActive

        asynchronous: true
        Layout.preferredWidth: shouldBeActive ? root.sliderWidth : 0
        Layout.preferredHeight: shouldBeActive ? root.sliderHeight : 0
        opacity: shouldBeActive ? 1 : 0
        active: opacity > 0
        visible: active

        Behavior on Layout.preferredWidth {
            Anim {
                type: Anim.Emphasized
            }
        }

        Behavior on Layout.preferredHeight {
            Anim {
                type: Anim.Emphasized
            }
        }

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }
}
