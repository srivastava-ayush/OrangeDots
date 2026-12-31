pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.components.images
import qs.services

// Material 3 now-playing widget. Kept read-only on the wallpaper layer; all
// transport controls stay in the dashboard and taskbar popouts.
Item {
    id: root

    required property Item wallpaper
    required property real absX
    required property real absY

    property real widgetScale: DesktopWidgets.mediaScale
    property real widgetWidth: DesktopWidgets.mediaWidth
    readonly property bool hasCard: DesktopWidgets.cardBackground
    readonly property var player: Players.active
    readonly property bool hasPlayer: root.player !== null
    readonly property bool playing: root.hasPlayer && root.player.isPlaying
    readonly property bool hasProgress: root.hasPlayer && root.player.length > 0 && root.player.length < 2147483647
    readonly property real progress: root.hasProgress ? Math.max(0, Math.min(1, root.player.position / root.player.length)) : 0
    readonly property string titleText: root.hasPlayer ? (root.player.trackTitle || qsTr("Unknown title")) : qsTr("Nothing playing")
    readonly property string artistText: root.hasPlayer ? (root.player.trackArtist || qsTr("Unknown artist")) : qsTr("Open a player to see it here")
    readonly property string albumText: root.hasPlayer ? (root.player.trackAlbum ?? "") : ""
    readonly property string artUrl: root.hasPlayer ? Players.getArtUrl(root.player) : ""
    readonly property color ink: root.hasCard ? Colours.palette.m3onSurface : Colours.palette.m3primary
    readonly property color inkMuted: root.hasCard ? Colours.palette.m3onSurfaceVariant : Colours.palette.m3secondary
    readonly property color accent: root.hasCard ? Colours.palette.m3primary : Colours.palette.m3primaryContainer
    readonly property color artColor: root.hasCard ? Colours.palette.m3secondaryContainer : Qt.alpha(Colours.palette.m3surfaceContainer, 0.72)
    readonly property color artInk: root.hasCard ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3primary

    implicitWidth: content.width
    implicitHeight: content.height * root.widgetScale

    Timer {
        running: root.playing
        interval: 1000
        repeat: true
        onTriggered: root.player?.positionChanged()
    }

    DesktopWidgetCard {
        anchors.fill: parent
        wallpaper: root.wallpaper
        absX: root.absX
        absY: root.absY
        radius: Tokens.rounding.extraLargeIncreased * root.widgetScale
    }

    Item {
        id: content

        anchors.centerIn: parent
        width: DesktopWidgets.baseWidgetWidth * root.widgetWidth
        height: layout.implicitHeight + Tokens.padding.extraLarge * 2

        transform: Scale {
            origin.x: content.width / 2
            origin.y: content.height / 2
            xScale: root.widgetScale
            yScale: root.widgetScale
        }

        ColumnLayout {
            id: layout

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            width: DesktopWidgets.baseContentWidth * root.widgetWidth / root.widgetScale
            spacing: Tokens.spacing.medium

            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spacing.medium

                StyledClippingRect {
                    Layout.preferredWidth: 64
                    Layout.preferredHeight: 64
                    color: root.artColor
                    radius: Tokens.rounding.large

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: "music_note"
                        color: root.artInk
                        fontStyle: Tokens.font.icon.builders.large.scale(1.35).build()
                    }

                    FadeImage {
                        anchors.fill: parent
                        source: root.artUrl
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize.width: 128
                        sourceSize.height: 128
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    spacing: 0

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Tokens.spacing.extraSmall

                        MaterialIcon {
                            text: root.playing ? "graphic_eq" : "music_note"
                            color: root.accent
                            fontStyle: Tokens.font.icon.builders.small.scale(1.1).build()
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: root.playing ? qsTr("NOW PLAYING") : (root.hasPlayer ? qsTr("PAUSED") : qsTr("MEDIA"))
                            color: root.accent
                            font: Tokens.font.label.builders.small.weight(Font.Medium).build()
                            elide: Text.ElideRight
                        }
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: root.titleText
                        color: root.ink
                        font: Tokens.font.title.small
                        elide: Text.ElideRight
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: root.artistText
                        color: root.inkMuted
                        font: Tokens.font.body.small
                        elide: Text.ElideRight
                    }

                    StyledText {
                        Layout.fillWidth: true
                        visible: text.length > 0
                        text: root.albumText
                        color: root.inkMuted
                        font: Tokens.font.label.small
                        elide: Text.ElideRight
                    }
                }
            }

            StyledProgressBar {
                Layout.fillWidth: true
                visible: root.hasProgress
                implicitHeight: Tokens.padding.small
                value: root.progress
                fgColour: root.accent
                bgColour: root.hasCard ? Colours.palette.m3secondaryContainer : Qt.alpha(Colours.palette.m3surfaceContainer, 0.72)
            }
        }
    }

    Behavior on widgetScale {
        Anim {}
    }

    Behavior on implicitWidth {
        Anim {
            type: Anim.StandardSmall
        }
    }

    Behavior on implicitHeight {
        Anim {
            type: Anim.StandardSmall
        }
    }
}
