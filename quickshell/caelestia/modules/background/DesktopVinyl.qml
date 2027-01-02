pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.components.images
import qs.services

// Material 3 "now playing" vinyl widget: the square album cover morphs into a
// spinning disc while playing, with a thin progress bar and hover transport.
Item {
    id: root

    objectName: "vinylWidget"

    required property Item wallpaper
    required property real absX
    required property real absY

    property real widgetScale: DesktopWidgets.vinylScale
    property real widgetWidth: DesktopWidgets.vinylWidth
    readonly property bool hasCard: DesktopWidgets.cardBackground
    readonly property var player: Players.active
    readonly property bool hasPlayer: root.player !== null
    readonly property bool playing: root.hasPlayer && root.player.isPlaying
    readonly property bool hasProgress: root.hasPlayer && root.player.length > 0 && root.player.length < 2147483647
    readonly property real progress: root.hasProgress ? Math.max(0, Math.min(1, root.player.position / root.player.length)) : 0
    readonly property string titleText: root.hasPlayer ? (root.player.trackTitle || qsTr("Unknown title")) : qsTr("Nothing playing")
    readonly property string artistText: root.hasPlayer ? (root.player.trackArtist || qsTr("Unknown artist")) : qsTr("Open a player to see it here")
    readonly property string artUrl: root.hasPlayer ? Players.getArtUrl(root.player) : ""
    readonly property color ink: root.hasCard ? Colours.palette.m3onSurface : Colours.palette.m3primary
    readonly property color inkMuted: root.hasCard ? Colours.palette.m3onSurfaceVariant : Colours.palette.m3secondary
    readonly property color accent: root.hasCard ? Colours.palette.m3primary : Colours.palette.m3primaryContainer
    readonly property color artColor: root.hasCard ? Colours.palette.m3secondaryContainer : Qt.alpha(Colours.palette.m3surfaceContainer, 0.72)
    readonly property color artInk: root.hasCard ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3primary

    // 0 = rounded square album cover, 1 = circular spinning vinyl disc.
    property real discMorph: root.playing ? 1 : 0
    property real spinAngle: 0
    readonly property bool hovered: hoverHandler.hovered && !DesktopWidgets.arranging

    implicitWidth: content.width
    implicitHeight: content.height * root.widgetScale

    Behavior on discMorph {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    // Nudge the player so the progress bar advances while playing.
    Timer {
        running: root.playing
        interval: 1000
        repeat: true
        onTriggered: root.player?.positionChanged()
    }

    // Slow, continuous vinyl rotation (45°/s) that pauses with playback.
    FrameAnimation {
        running: root.playing
        onTriggered: root.spinAngle = (root.spinAngle + frameTime * 45) % 360
    }

    HoverHandler {
        id: hoverHandler
    }

    DesktopWidgetCard {
        anchors.fill: parent
        wallpaper: root.wallpaper
        absX: root.absX
        absY: root.absY
        radius: Tokens.rounding.extraLargeIncreased * root.widgetScale
    }

    // Double-click the card or cover to enter arrange mode. Controls are
    // declared later so they sit above this area and keep receiving clicks.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        onDoubleClicked: DesktopWidgets.toggleArrange("vinyl")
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

            Item {
                id: disc

                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 168
                Layout.preferredHeight: 168

                StyledClippingRect {
                    id: discClip

                    objectName: "vinylDisc"
                    anchors.fill: parent
                    color: root.artColor
                    radius: Tokens.rounding.extraLarge + (width / 2 - Tokens.rounding.extraLarge) * root.discMorph

                    Item {
                        id: discSpin

                        anchors.fill: parent
                        rotation: root.spinAngle * root.discMorph

                        FadeImage {
                            id: art

                            anchors.fill: parent
                            source: root.artUrl
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            sourceSize.width: 336
                            sourceSize.height: 336
                        }
                    }

                    MaterialIcon {
                        anchors.centerIn: parent
                        visible: root.artUrl.length === 0 || art.status !== Image.Ready
                        text: root.hasPlayer ? "music_note" : "album"
                        color: root.artInk
                        fontStyle: Tokens.font.icon.builders.extraLarge.scale(0.9).build()
                    }

                    Item {
                        anchors.fill: parent
                        opacity: root.discMorph

                        Repeater {
                            model: [0.88, 0.74, 0.6]

                            StyledRect {
                                required property real modelData

                                anchors.centerIn: parent
                                width: discClip.width * modelData
                                height: width
                                radius: width / 2
                                color: "transparent"
                                border.width: 1
                                border.color: Qt.alpha(Colours.palette.m3scrim, 0.2)
                            }
                        }

                        StyledRect {
                            anchors.fill: parent
                            radius: width / 2
                            color: "transparent"
                            border.width: Math.max(1, Math.round(width * 0.03))
                            border.color: Qt.alpha(Colours.palette.m3scrim, 0.24)
                        }

                        StyledRect {
                            anchors.centerIn: parent
                            width: Math.round(discClip.width * 0.17)
                            height: width
                            radius: width / 2
                            color: Colours.palette.m3surfaceContainerHigh
                            border.width: Math.max(1, Math.round(width * 0.08))
                            border.color: Qt.alpha(Colours.palette.m3scrim, 0.3)
                        }
                    }
                }

                // Hover transport over the disc.
                Item {
                    anchors.fill: parent
                    visible: opacity > 0.001
                    enabled: root.hovered && root.hasPlayer
                    opacity: root.hovered && root.hasPlayer ? 1 : 0

                    Behavior on opacity {
                        Anim {
                            type: Anim.DefaultEffects
                        }
                    }

                    StyledRect {
                        anchors.fill: parent
                        radius: discClip.radius
                        color: Qt.alpha(Colours.palette.m3scrim, 0.45)
                    }

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: Tokens.spacing.medium

                        IconButton {
                            objectName: "vinylPrevious"
                            type: IconButton.Tonal
                            isRound: true
                            icon: "skip_previous"
                            disabled: !root.player?.canGoPrevious
                            onClicked: root.player?.previous()
                        }

                        IconButton {
                            objectName: "vinylPlayPause"
                            type: IconButton.Filled
                            isRound: true
                            icon: root.playing ? "pause" : "play_arrow"
                            disabled: !root.player?.canTogglePlaying
                            padding: Tokens.padding.medium
                            onClicked: root.player?.togglePlaying()
                        }

                        IconButton {
                            objectName: "vinylNext"
                            type: IconButton.Tonal
                            isRound: true
                            icon: "skip_next"
                            disabled: !root.player?.canGoNext
                            onClicked: root.player?.next()
                        }
                    }
                }
            }

            StyledText {
                objectName: "vinylTitle"
                Layout.fillWidth: true
                text: root.titleText
                color: root.ink
                font: Tokens.font.title.medium
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
            }

            StyledText {
                objectName: "vinylArtist"
                Layout.fillWidth: true
                text: root.artistText
                color: root.inkMuted
                font: Tokens.font.body.small
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
            }

            StyledProgressBar {
                objectName: "vinylProgress"
                Layout.fillWidth: true
                visible: root.hasProgress
                implicitHeight: Tokens.spacing.extraSmall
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
