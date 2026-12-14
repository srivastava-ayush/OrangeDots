import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.services

// Side panel: the scrolling lyric view. The player/source selector lives on
// the album cover in Media.qml.
StyledRect {
   color: "transparent"
    radius: 0
    border.width: 0
    border.color: Qt.alpha(Colours.palette.m3outlineVariant, 0.4)

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.medium

        LyricList {
            Layout.fillWidth: true
            Layout.fillHeight: true
        }
    }
}
