pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import qs.services

ToggleCard {
    iconName: "coffee"
    title: IdleInhibitor.enabled ? qsTr("jagte raho").arg(Qt.formatTime(IdleInhibitor.enabledSince, GlobalConfig.services.useTwelveHourClock ? "hh:mm a" : "hh:mm")) : qsTr("Caffeine")
    description: qsTr("Prevent sleep mode")
    checked: IdleInhibitor.enabled
    onClicked: IdleInhibitor.enabled = !IdleInhibitor.enabled
}
