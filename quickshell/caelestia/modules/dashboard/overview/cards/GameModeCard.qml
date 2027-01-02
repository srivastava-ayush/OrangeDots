import QtQuick
import qs.services

ToggleCard {
    iconName: "gamepad"
    title: qsTr("Game mode")
    description: qsTr("Disable visual effects")
    checked: GameMode.enabled
    onClicked: GameMode.enabled = !GameMode.enabled
}
