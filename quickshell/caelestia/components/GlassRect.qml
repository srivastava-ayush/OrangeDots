import QtQuick
import Caelestia.Config

// Translucent "liquid glass" surface for the lock screen. It is meant to sit on
// the already blurred and dimmed wallpaper, so white at low alpha reads as
// frosted material in both light and dark themes. The fill is a soft vertical
// gradient — a lit top edge fading towards the bottom — which is what makes it
// read as a pane of glass rather than a flat tint. One definition keeps the
// clock's AM/PM capsule, the password field and the media card identical, so the
// whole lock screen looks like a single material.
StyledRect {
    radius: Tokens.rounding.large

    gradient: Gradient {
        orientation: Gradient.Vertical

        GradientStop {
            position: 0
            color: Qt.rgba(1, 1, 1, 0.3)
        }
        GradientStop {
            position: 0.45
            color: Qt.rgba(1, 1, 1, 0.16)
        }
        GradientStop {
            position: 1
            color: Qt.rgba(1, 1, 1, 0.07)
        }
    }

    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.28)
}
