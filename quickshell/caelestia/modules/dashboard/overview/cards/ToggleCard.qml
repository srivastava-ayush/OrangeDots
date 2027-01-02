pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

StyledRect {
    id: root

    property string iconName
    property string title
    property string description
    property bool checked
    signal clicked

    implicitHeight: content.implicitHeight + Tokens.padding.large * 2
    radius: Tokens.rounding.large
    color: root.checked ? Colours.palette.m3primary : Colours.tPalette.m3surfaceContainer

    StateLayer {
        id: stateLayer

        anchors.fill: parent
        color: root.checked ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
        onClicked: root.clicked()
    }

    ColumnLayout {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: Tokens.padding.large
        anchors.rightMargin: Tokens.padding.large
        spacing: Tokens.spacing.extraSmall

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.medium

            StyledRect {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: implicitHeight
                implicitHeight: icon.implicitHeight + Tokens.padding.large
                radius: Tokens.rounding.full
                color: root.checked ? Qt.alpha(Colours.palette.m3onPrimary, 0.16) : Colours.palette.m3secondaryContainer

                MaterialIcon {
                    id: icon

                    anchors.centerIn: parent
                    text: root.iconName
                    color: root.checked ? Colours.palette.m3onPrimary : Colours.palette.m3onSecondaryContainer
                    fontStyle: Tokens.font.icon.large
                }
            }

            StyledText {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: root.title
                font: Tokens.font.body.medium
                color: root.checked ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                elide: Text.ElideRight
            }
        }
    }

    StyledRect {
        id: tooltip

        z: 10
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.bottom
        anchors.topMargin: Tokens.spacing.extraSmall
        implicitWidth: tooltipLabel.implicitWidth + Tokens.padding.medium * 2
        implicitHeight: tooltipLabel.implicitHeight + Tokens.padding.extraSmall * 2
        radius: Tokens.rounding.full
        color: Colours.palette.m3inverseSurface
        opacity: stateLayer.containsMouse ? 1 : 0
        visible: opacity > 0
        scale: stateLayer.containsMouse ? 1 : 0.9

        Behavior on opacity {
            Anim {
                type: Anim.FastEffects
            }
        }

        Behavior on scale {
            Anim {
                type: Anim.FastEffects
            }
        }

        StyledText {
            id: tooltipLabel

            anchors.centerIn: parent
            text: root.description
            font: Tokens.font.label.small
            color: Colours.palette.m3inverseOnSurface
        }
    }
}
