pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import Caelestia.Config
import qs.components
import qs.services

// Chrome-style source tabs for switching the active MPRIS player. Hovering a
// tab switches immediately; a single magnetic highlight springs between tabs
// so the active background visibly follows the selection.
Item {
    id: root

    objectName: "dashboardMediaSourceSelector"

    readonly property int count: Players.list.length
    readonly property int activeIndex: Players.list.indexOf(Players.active)
    readonly property real tabGap: 4
    readonly property real tabHeight: 34
    readonly property real maxTabWidth: 220
    readonly property real minTabWidth: 104
    readonly property real fittedWidth: count > 0 ? (scroller.width - tabGap * (count - 1)) / count : 0
    readonly property real tabWidth: Math.max(minTabWidth, Math.min(maxTabWidth, fittedWidth))

    implicitHeight: tabHeight

    component MagneticSpring: SpringAnim {
        role: SpringAnim.Snap
        epsilon: 0.001
    }

    function ensureActiveVisible(): void {
        if (root.activeIndex < 0 || root.count === 0)
            return;
        const left = root.activeIndex * (root.tabWidth + root.tabGap);
        const right = left + root.tabWidth;
        if (left < scroller.contentX)
            scroller.contentX = left;
        else if (right > scroller.contentX + scroller.width)
            scroller.contentX = Math.min(Math.max(0, right - scroller.width), Math.max(0, scroller.contentWidth - scroller.width));
    }

    onActiveIndexChanged: Qt.callLater(root.ensureActiveVisible)
    onCountChanged: Qt.callLater(root.ensureActiveVisible)
    Component.onCompleted: Qt.callLater(root.ensureActiveVisible)

    // Continuous baseline behind the tabs.
    StyledRect {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: Qt.alpha(Colours.palette.m3outlineVariant, 0.55)
    }

    Flickable {
        id: scroller

        anchors.fill: parent
        contentWidth: tabContent.width
        contentHeight: height
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentWidth > width

        Item {
            id: tabContent

            width: root.count > 0 ? root.count * root.tabWidth + root.tabGap * (root.count - 1) : 0
            height: scroller.height

            // Muted backgrounds shared by every tab; the active highlight
            // slides over them instead of each tab toggling its own fill.
            Row {
                id: backgroundRow

                height: parent.height
                spacing: root.tabGap

                Repeater {
                    model: Players.list

                    delegate: StyledRect {
                        required property MprisPlayer modelData

                        width: root.tabWidth
                        height: root.tabHeight
                        radius: Tokens.rounding.medium
                        bottomLeftRadius: 0
                        bottomRightRadius: 0
                        color: Colours.tPalette.m3secondaryContainer
                    }
                }
            }

            StyledRect {
                id: activeHighlight
                objectName: "dashboardMediaSourceHighlight"

                x: root.activeIndex >= 0 ? root.activeIndex * (root.tabWidth + root.tabGap) : 0
                width: root.tabWidth
                height: root.tabHeight
                radius: Tokens.rounding.medium
                bottomLeftRadius: 0
                bottomRightRadius: 0
                color: Colours.palette.m3primary
                opacity: root.activeIndex >= 0 ? 1 : 0
                visible: opacity > 0

                Behavior on x {
                    MagneticSpring {}
                }

                Behavior on width {
                    MagneticSpring {}
                }

                Behavior on opacity {
                    Anim {
                        type: Anim.FastEffects
                    }
                }
            }

            Row {
                id: tabRow

                height: parent.height
                spacing: root.tabGap

                Repeater {
                    model: Players.list

                    delegate: Item {
                        id: tab

                        required property int index
                        required property MprisPlayer modelData

                        readonly property int sourceIndex: index
                        readonly property bool active: tab.modelData === Players.active
                        readonly property bool playing: tab.modelData?.isPlaying ?? false

                        objectName: "dashboardMediaSourceTab"
                        width: root.tabWidth
                        height: root.tabHeight

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Tokens.padding.medium
                            anchors.rightMargin: Tokens.padding.medium
                            spacing: Tokens.spacing.small

                            MaterialIcon {
                                Layout.alignment: Qt.AlignVCenter
                                text: tab.playing ? "graphic_eq" : "music_note"
                                color: tab.active ? Colours.palette.m3onPrimary : Colours.palette.m3onSecondaryContainer
                                fill: tab.active ? 1 : 0
                                fontStyle: Tokens.font.icon.small

                                Behavior on fill {
                                    Anim {
                                        type: Anim.DefaultEffects
                                    }
                                }
                            }

                            StyledText {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                text: Players.getIdentity(tab.modelData)
                                color: tab.active ? Colours.palette.m3onPrimary : Colours.palette.m3onSecondaryContainer
                                font: tab.active ? Tokens.font.label.medium : Tokens.font.label.small
                                elide: Text.ElideRight
                            }
                        }

                        StateLayer {
                            anchors.fill: parent
                            color: tab.active ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                            onClicked: Players.manualActive = tab.modelData

                            // Switch on hover for one-gesture source changes; the
                            // highlight spring follows the pointer across tabs.
                            onContainsMouseChanged: {
                                if (containsMouse && !tab.active)
                                    Players.manualActive = tab.modelData;
                            }
                        }
                    }
                }
            }
        }
    }

    RowLayout {
        visible: root.count === 0
        anchors.left: parent.left
        anchors.leftMargin: Tokens.padding.medium
        anchors.verticalCenter: parent.verticalCenter
        spacing: Tokens.spacing.small

        MaterialIcon {
            text: "music_off"
            color: Colours.palette.m3onSurfaceVariant
            fontStyle: Tokens.font.icon.small
        }

        StyledText {
            text: qsTr("No players")
            color: Colours.palette.m3onSurfaceVariant
            font: Tokens.font.label.medium
        }
    }

    WheelHandler {
        onWheel: event => {
            const list = Players.list;
            if (list.length < 2)
                return;
            const current = Math.max(0, list.indexOf(Players.active));
            const delta = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x;
            if (delta === 0)
                return;
            const next = Math.max(0, Math.min(list.length - 1, current + (delta < 0 ? 1 : -1)));
            if (next !== current)
                Players.manualActive = list[next];
            event.accepted = true;
        }
    }
}
