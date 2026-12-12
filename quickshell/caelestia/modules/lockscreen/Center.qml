pragma ComponentBehavior: Bound

import "center"
import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import qs.components
import qs.services

// Bottom block of the lock screen: the user's avatar, their name, then the
// password field and any authentication feedback.
ColumnLayout {
    id: root

    required property var lock
    readonly property alias passwordInput: passwordInput
    readonly property alias stateMessage: stateMessage
    readonly property real centerScale: Math.min(1, lock.screenHeight / 1440)
    readonly property int centerWidth: lock.centerWidth

    spacing: Tokens.spacing.medium

    ProfilePic {
        Layout.alignment: Qt.AlignHCenter
        centerWidth: root.centerWidth
        size: Math.round(88 * root.centerScale)
    }

    StyledText {
        objectName: "lockUserName"

        Layout.fillWidth: true
        text: Quickshell.env("USER") || qsTr("Welcome")
        color: Colours.palette.m3onSurface
        font: Tokens.font.title.builders.medium.scale(0.95 + 0.05 * root.centerScale).build()
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
    }

    RowLayout {
        objectName: "lockPasswordRow"

        Layout.alignment: Qt.AlignHCenter
        spacing: Tokens.spacing.medium
        transform: Translate {
            y: root.lock.screenHeight * 0.75 * (1 - root.lock.contentProgress)
        }

        PasswordInput {
            id: passwordInput

            Layout.alignment: Qt.AlignVCenter
            centerWidth: root.centerWidth
            centerScale: Math.max(0.8, root.centerScale)
            lock: root.lock
        }
    }

    StateMessage {
        id: stateMessage

        Layout.fillWidth: true
        pam: root.lock.pam
    }
}
