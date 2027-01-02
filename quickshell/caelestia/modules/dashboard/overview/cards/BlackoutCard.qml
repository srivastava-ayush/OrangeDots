import QtQuick
import qs.services

ToggleCard {
    iconName: "visibility_off"
    title: qsTr("Blackout")
    description: qsTr("Turn off the display")
    checked: Blackout.enabled
    onClicked: Blackout.enabled = !Blackout.enabled
}
