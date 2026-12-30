pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services
import qs.modules.settings.common

PageBase {
    id: root

    title: qsTr("Desktop widgets")
    isSubPage: true

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        SectionHeader {
            first: true
            text: qsTr("Widgets")
        }

        WidgetRow {
            objectName: "desktopVisualiserWidgetRow"
            first: true
            icon: "graphic_eq"
            text: qsTr("Audio visualiser")
            subtext: qsTr("Draw music bars over the wallpaper")
            checked: Config.background.visualiser.enabled
            onToggled: checked => GlobalConfig.background.visualiser.enabled = checked
            onNavigate: root.nState.openSubPage(7) // Audio visualiser page
        }

        WidgetRow {
            objectName: "desktopClockWidgetRow"
            last: true
            icon: "schedule"
            text: qsTr("Clock")
            subtext: qsTr("Show a large clock on the wallpaper")
            checked: Config.background.desktopClock.enabled
            onToggled: checked => GlobalConfig.background.desktopClock.enabled = checked
            onNavigate: root.nState.openSubPage(6) // Desktop clock page
        }
    }

    component WidgetRow: ConnectedRect {
        id: rowRoot

        property alias icon: iconLabel.text
        property alias text: label.text
        property alias subtext: subLabel.text
        property bool checked
        signal toggled(checked: bool)
        signal navigate

        Layout.fillWidth: true
        implicitHeight: row.implicitHeight + Tokens.padding.medium * 2

        StateLayer {
            id: stateLayer

            onClicked: rowRoot.navigate()
        }

        RowLayout {
            id: row

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.margins: Tokens.padding.largeIncreased

            spacing: Tokens.spacing.medium

            MaterialIcon {
                id: iconLabel

                color: Colours.palette.m3onSurfaceVariant
                fontStyle: Tokens.font.icon.medium
                fill: 1
            }

            Column {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    id: label

                    anchors.left: parent.left
                    anchors.right: parent.right

                    font: Tokens.font.body.small
                    elide: Text.ElideRight
                }

                StyledText {
                    id: subLabel

                    anchors.left: parent.left
                    anchors.right: parent.right

                    visible: text
                    color: Colours.palette.m3outline
                    font: Tokens.font.label.small
                    elide: Text.ElideRight
                }
            }

            StyledSwitch {
                id: toggle

                checked: rowRoot.checked
                onToggled: rowRoot.toggled(checked)
            }

            IconButton {
                type: IconButton.Text
                isRound: true
                icon: "chevron_right"
                onClicked: rowRoot.navigate()
            }
        }
    }
}
