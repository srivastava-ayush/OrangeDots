pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components.controls
import qs.services
import qs.modules.settings.common

PageBase {
    id: root

    title: qsTr("Audio visualiser")
    isSubPage: true

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        SectionHeader {
            first: true
            text: qsTr("Audio visualiser")
        }

        ToggleRow {
            objectName: "desktopVisualiserEnabled"
            first: true
            text: qsTr("Show visualiser")
            subtext: qsTr("Draw a music visualiser over the wallpaper")
            checked: Config.background.visualiser.enabled
            onToggled: GlobalConfig.background.visualiser.enabled = checked
        }

        ToggleRow {
            objectName: "desktopVisualiserAutoHide"
            text: qsTr("Hide when idle")
            subtext: qsTr("Fade the visualiser out when no audio is playing")
            checked: Config.background.visualiser.autoHide
            enabled: Config.background.visualiser.enabled
            opacity: enabled ? 1 : 0.5
            onToggled: GlobalConfig.background.visualiser.autoHide = checked
        }

        ToggleRow {
            objectName: "desktopVisualiserBlur"
            text: qsTr("Blur behind visualiser")
            checked: Config.background.visualiser.blur
            enabled: Config.background.visualiser.enabled
            opacity: enabled ? 1 : 0.5
            onToggled: GlobalConfig.background.visualiser.blur = checked
        }

        StepperRow {
            objectName: "desktopVisualiserRounding"
            label: qsTr("Bar rounding (%)")
            subtext: qsTr("Scales the visualiser bar corners")
            enabled: Config.background.visualiser.enabled
            opacity: enabled ? 1 : 0.5
            value: Math.round(Config.background.visualiser.rounding * 100)
            from: 0
            to: 300
            stepSize: 10
            onMoved: v => GlobalConfig.background.visualiser.rounding = v / 100
        }

        StepperRow {
            objectName: "desktopVisualiserSpacing"
            last: true
            label: qsTr("Bar spacing (%)")
            subtext: qsTr("Scales the gap between visualiser bars")
            enabled: Config.background.visualiser.enabled
            opacity: enabled ? 1 : 0.5
            value: Math.round(Config.background.visualiser.spacing * 100)
            from: 0
            to: 300
            stepSize: 10
            onMoved: v => GlobalConfig.background.visualiser.spacing = v / 100
        }
    }
}
