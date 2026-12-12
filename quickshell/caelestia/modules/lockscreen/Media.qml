pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import Quickshell.Widgets
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.components.images
import qs.services

// iOS-style now-playing card for the lock screen: the shared liquid-glass
// surface, a cover thumbnail with the track text beside it, a seek bar with
// times, and the full transport row. The card is a widget inside the lock
// column, not a layer.
GlassRect {
    id: root

    required property var player
    property real uiScale: 1

    readonly property bool hasDuration: Number.isFinite(root.player?.length) && (root.player?.length ?? 0) > 0 && root.player.length <= 2147483647
    readonly property real duration: root.hasDuration ? root.player.length : 0
    readonly property real position: Math.max(0, Math.min(root.player?.position ?? 0, root.duration))
    readonly property real artSize: Math.round(60 * root.uiScale)
    readonly property real padding: Math.round(Tokens.padding.large * (0.85 + 0.15 * root.uiScale))

    function formatTime(seconds: real): string {
        if (!Number.isFinite(seconds) || seconds < 0)
            return "--:--";
        const total = Math.floor(seconds);
        const hours = Math.floor(total / 3600);
        const mins = Math.floor((total % 3600) / 60);
        const secs = (total % 60).toString().padStart(2, "0");
        return hours > 0 ? `${hours}:${mins.toString().padStart(2, "0")}:${secs}` : `${mins}:${secs}`;
    }

    radius: Tokens.rounding.extraLarge

    implicitHeight: layout.implicitHeight + root.padding * 2

    Timer {
        // The lock surface owns no player events of its own, so poll the position
        // while a track is playing (same cadence as the dashboard player).
        running: root.visible && (root.player?.isPlaying ?? false) && (root.player?.positionSupported ?? false)
        interval: GlobalConfig.dashboard.mediaUpdateInterval
        triggeredOnStart: true
        repeat: true
        onTriggered: root.player?.positionChanged()
    }

    ColumnLayout {
        id: layout

        anchors.fill: parent
        anchors.margins: root.padding
        spacing: Tokens.spacing.small

        // Cover, title and artist.
        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.medium

            ClippingRectangle {
                id: artClip

                Layout.alignment: Qt.AlignVCenter
                implicitWidth: root.artSize
                implicitHeight: root.artSize
                radius: Math.round(Tokens.rounding.large * root.uiScale)
                color: Colours.tPalette.m3surfaceContainerHighest

                MaterialIcon {
                    anchors.centerIn: parent
                    text: "music_note"
                    color: Colours.palette.m3onSurfaceVariant
                    fontStyle: Tokens.font.icon.size(Math.round(root.artSize * 0.5)).build()
                    opacity: art.status === Image.Ready ? 0 : 1
                }

                FadeImage {
                    id: art

                    anchors.fill: parent
                    source: Players.getArtUrl(root.player)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.alignment: Qt.AlignVCenter
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    animate: true
                    text: (root.player?.trackTitle ?? "") || qsTr("Unknown track")
                    color: Colours.palette.m3onSurface
                    font: Tokens.font.title.builders.medium.scale(0.95 + 0.05 * root.uiScale).build()
                    elide: Text.ElideRight
                }

                StyledText {
                    Layout.fillWidth: true
                    animate: true
                    text: (root.player?.trackArtist ?? "") || qsTr("Unknown artist")
                    color: Colours.palette.m3primary
                    font: Tokens.font.body.builders.medium.scale(0.9 + 0.1 * root.uiScale).build()
                    elide: Text.ElideRight
                }

                StyledText {
                    Layout.fillWidth: true
                    animate: true
                    visible: text.length > 0
                    text: root.player?.trackAlbum ?? ""
                    color: Colours.palette.m3onSurfaceVariant
                    font: Tokens.font.label.small
                    elide: Text.ElideRight
                }
            }
        }

        // Seek bar with elapsed and total times.
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.extraSmall
            spacing: Tokens.spacing.small

            TextMetrics {
                id: timeMetrics

                text: root.hasDuration ? root.formatTime(root.duration) : "00:00"
                font: Tokens.font.mono.builders.small.weight(Font.Medium).build()
            }

            StyledText {
                Layout.preferredWidth: timeMetrics.width
                text: root.formatTime(progress.dragging ? progress.pos * root.duration : root.position)
                color: Colours.palette.m3onSurfaceVariant
                font: timeMetrics.font
                horizontalAlignment: Text.AlignHCenter
            }

            StyledSlider {
                id: progress

                Layout.fillWidth: true
                value: root.duration > 0 ? root.position / root.duration : 0
                enabled: root.hasDuration && (root.player?.canSeek ?? false) && (root.player?.positionSupported ?? false)
                wavy: false
                interactionOnMove: false
                onInteraction: value => {
                    if (enabled)
                        root.player.position = Math.max(0, Math.min(1, value)) * root.duration;
                }
            }

            StyledText {
                Layout.preferredWidth: timeMetrics.width
                text: root.hasDuration ? root.formatTime(root.duration) : "--:--"
                color: Colours.palette.m3onSurfaceVariant
                font: timeMetrics.font
                horizontalAlignment: Text.AlignHCenter
            }
        }

        // Transport row: shuffle, previous, play/pause, next, repeat.
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.extraSmall
            spacing: Tokens.spacing.small

            IconButton {
                objectName: "lockMediaShuffle"

                type: IconButton.Text
                icon: "shuffle"
                checked: root.player?.shuffle ?? false
                disabled: !(root.player?.shuffleSupported ?? false)
                inactiveOnColour: Colours.palette.m3onSurfaceVariant
                activeOnColour: Colours.palette.m3primary
                onClicked: {
                    if (root.player)
                        root.player.shuffle = !root.player.shuffle;
                }
            }

            Item {
                Layout.fillWidth: true
            }

            IconButton {
                objectName: "lockMediaPrevious"

                type: IconButton.Text
                icon: "skip_previous"
                disabled: !(root.player?.canGoPrevious ?? false)
                font: Tokens.font.icon.builders.medium.scale(1.5 * root.uiScale).build()
                inactiveOnColour: Colours.palette.m3onSurface
                onClicked: root.player?.previous()
            }

            IconButton {
                objectName: "lockMediaPlayPause"

                type: IconButton.Filled
                icon: root.player?.isPlaying ? "pause" : "play_arrow"
                disabled: !(root.player?.canTogglePlaying ?? false)
                font: Tokens.font.icon.builders.medium.scale(1.7 * root.uiScale).build()
                padding: Math.round(Tokens.padding.small * root.uiScale)
                onClicked: root.player?.togglePlaying()
            }

            IconButton {
                objectName: "lockMediaNext"

                type: IconButton.Text
                icon: "skip_next"
                disabled: !(root.player?.canGoNext ?? false)
                font: Tokens.font.icon.builders.medium.scale(1.5 * root.uiScale).build()
                inactiveOnColour: Colours.palette.m3onSurface
                onClicked: root.player?.next()
            }

            Item {
                Layout.fillWidth: true
            }

            IconButton {
                objectName: "lockMediaRepeat"

                type: IconButton.Text
                icon: root.player?.loopState === MprisLoopState.Track ? "repeat_one" : "repeat"
                checked: root.player?.loopState === MprisLoopState.Track || root.player?.loopState === MprisLoopState.Playlist
                disabled: !(root.player?.loopSupported ?? false)
                inactiveOnColour: Colours.palette.m3onSurfaceVariant
                activeOnColour: Colours.palette.m3primary
                onClicked: {
                    if (!root.player)
                        return;
                    const state = root.player.loopState;
                    if (state === MprisLoopState.None)
                        root.player.loopState = MprisLoopState.Track;
                    else if (state === MprisLoopState.Track)
                        root.player.loopState = MprisLoopState.Playlist;
                    else
                        root.player.loopState = MprisLoopState.None;
                }
            }
        }
    }
}
