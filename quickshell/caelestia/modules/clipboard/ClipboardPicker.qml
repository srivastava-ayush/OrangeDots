pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Caelestia.Config
import qs.components
import qs.services

// Material 3 clipboard history picker, matching the emoji picker and sidebar.
// Selecting an entry copies it and pastes it back into the window that had
// focus.
Item {
    id: root

    required property ScreenState screenState

    readonly property bool shouldBeActive: screenState.clipboard
    readonly property int padding: Tokens.padding.large
    readonly property real availableWidth: screenState.modelData?.width ?? 1920
    readonly property real availableHeight: screenState.modelData?.height ?? 1080

    property real revealProgress: shouldBeActive ? 1 : 0

    visible: revealProgress > 0
    implicitWidth: Math.min(500, availableWidth - padding * 2)
    implicitHeight: Math.min(540, availableHeight - padding * 2)
    opacity: revealProgress
    // Same fade-through entrance as the emoji picker.
    scale: 0.94 + 0.06 * revealProgress

    Behavior on revealProgress {
        Anim {
            type: root.shouldBeActive ? Anim.StandardDecel : Anim.StandardAccel
            duration: root.shouldBeActive ? Tokens.anim.durations.expressiveFastSpatial * 0.5 : Tokens.anim.durations.expressiveFastSpatial * 0.35
        }
    }

    StyledClippingRect {
        anchors.fill: parent
        radius: Tokens.rounding.extraLarge
        // Match the shell's own surface so the picker reads as part of it.
        color: Colours.tPalette.m3surface

        Loader {
            anchors.fill: parent
            anchors.margins: root.padding

            active: root.shouldBeActive || root.visible

            sourceComponent: ClipboardPickerContent {
                screenState: root.screenState
            }
        }
    }
}
