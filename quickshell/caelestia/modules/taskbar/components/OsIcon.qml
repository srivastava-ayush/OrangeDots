import QtQuick
import Caelestia.Config
import qs.components
import qs.services
import qs.utils

StyledRect {
    id: root

    implicitWidth: Math.round(Tokens.font.body.large.pointSize * 1.2) + Tokens.padding.medium
    implicitHeight: Math.round(Tokens.font.body.large.pointSize * 1.2) + Tokens.padding.medium

    color: "transparent"
    radius: Taskbar.entryRadius(implicitWidth, implicitHeight)

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            const screenState = ShellState.forActive();
            if (Config.session.enabled)
                screenState.session = !screenState.session;
        }
    }

    Text {
        anchors.centerIn: parent
        text: "y"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: Tokens.font.body.large.pointSize
        font.bold: true
        color: Colours.palette.m3primary
    }
}
