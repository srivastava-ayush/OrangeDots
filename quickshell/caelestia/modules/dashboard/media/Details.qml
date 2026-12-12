pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import Caelestia.Components
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

// "Now playing" column: an airy, macOS-inspired layout with Material 3
// controls. The shared card background comes from Media.qml.
StyledRect {
    id: root

    readonly property bool hasUnknownLength: (Players.active?.length ?? 0) > 2147483647

    function lengthStr(length: int): string {
        if (length < 0)
            return "-1:-1";

        const hours = Math.floor(length / 3600);
        const mins = Math.floor((length % 3600) / 60);
        const secs = Math.floor(length % 60).toString().padStart(2, "0");

        if (hours > 0)
            return `${hours}:${mins.toString().padStart(2, "0")}:${secs}`;
        return `${mins}:${secs}`;
    }

    function statusText(): string {
        const identity = Players.getIdentity(Players.active);
        const state = Players.active?.isPlaying ? qsTr("Now playing") : qsTr("Paused");
        return identity ? `${state} · ${identity}` : state;
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Tokens.spacing.small

        Timer {
            running: Players.active?.isPlaying ?? false
            interval: GlobalConfig.dashboard.mediaUpdateInterval
            triggeredOnStart: true
            repeat: true
            onTriggered: Players.active?.positionChanged()
        }

        // Frosted status pill: a live dot plus the current player.
        StyledRect {
            id: statusChip

            implicitWidth: statusRow.implicitWidth + Tokens.padding.medium * 2
            implicitHeight: statusRow.implicitHeight + Tokens.padding.extraSmall * 2
            radius: Tokens.rounding.full
            color: Qt.alpha(Colours.palette.m3primary, 0.12)
            border.width: 1
            border.color: Qt.alpha(Colours.palette.m3primary, 0.28)

            RowLayout {
                id: statusRow

                anchors.centerIn: parent
                spacing: Tokens.spacing.extraSmall

                Rectangle {
                    Layout.preferredWidth: 6
                    Layout.preferredHeight: 6
                    radius: 3
                    color: Colours.palette.m3primary
                    opacity: Players.active?.isPlaying ? 1 : 0.35

                    Behavior on opacity {
                        Anim {
                            type: Anim.DefaultEffects
                        }
                    }
                }

                StyledText {
                    Layout.maximumWidth: 320
                    text: root.statusText()
                    color: Colours.palette.m3primary
                    font: Tokens.font.label.medium
                    elide: Text.ElideRight
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            text: Players.active?.trackTitle ?? ""
            font: Tokens.font.title.large
            color: Colours.palette.m3onSurface
            elide: Text.ElideRight
            animate: true
        }

        StyledText {
            Layout.fillWidth: true
            text: Players.active?.trackArtist || qsTr("Unknown artist")
            color: Colours.palette.m3primary
            font: Tokens.font.body.large
            elide: Text.ElideRight
            animate: true
        }

        StyledText {
            Layout.fillWidth: true
            text: Players.active?.trackAlbum ?? ""
            visible: text.length > 0
            color: Colours.palette.m3onSurfaceVariant
            font: Tokens.font.body.small
            elide: Text.ElideRight
        }

        // Push the controls to the bottom of the card.
        Item {
            Layout.fillHeight: true
        }

        RowLayout {
            Layout.topMargin: Tokens.spacing.extraSmall
            Layout.fillWidth: true
            spacing: Tokens.spacing.medium

            TextMetrics {
                id: timeMetrics

                text: Players.active ? root.lengthStr(Math.max(Players.active.position, root.hasUnknownLength ? 0 : Players.active.length)).replace(/[1-9]/g, "0") : "00:00"
                font: Tokens.font.mono.builders.small.weight(Font.Medium).build()
            }

            StyledText {
                id: positionLabel

                Layout.preferredWidth: timeMetrics.width
                text: Players.active ? root.lengthStr(positionSlider.dragging ? positionSlider.pos * (Players.active.length || 0) : Players.active.position) : "-1:-1"
                color: Colours.palette.m3onSurface
                font: timeMetrics.font
                horizontalAlignment: Text.AlignHCenter
            }

            StyledSlider {
                id: positionSlider

                Layout.fillWidth: true
                value: Players.active ? Players.active.position / (Players.active.length || 1) : 0
                enabled: (Players.active?.canSeek ?? false) && !root.hasUnknownLength
                wavy: false
                interactionOnMove: false
                onInteraction: value => {
                    const active = Players.active;
                    if (active?.canSeek && active?.positionSupported)
                        active.position = value * active.length;
                }
            }

            StyledText {
                id: remainingLabel

                Layout.preferredWidth: timeMetrics.width
                text: {
                    if (!Players.active)
                        return "--:--";
                    const total = Players.active.length || 0;
                    const pos = positionSlider.dragging ? positionSlider.pos * total : Players.active.position;
                    return root.hasUnknownLength ? "--:--" : "-" + root.lengthStr(Math.max(0, total - pos));
                }
                color: Colours.palette.m3onSurfaceVariant
                font: timeMetrics.font
                horizontalAlignment: Text.AlignHCenter
            }
        }

        // Transport cluster matching the media island: rounded-square tonal
        // secondary buttons and a filled rounded-square play/pause as the only
        // raised control.
        RowLayout {
            Layout.topMargin: Tokens.spacing.small
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            IconButton {
                objectName: "dashboardMediaShuffle"
                type: IconButton.Tonal
                icon: "shuffle"
                checked: Players.active?.shuffle ?? false
                disabled: !Players.active?.shuffleSupported
                onClicked: Players.active.shuffle = !Players.active.shuffle
            }

            Item {
                Layout.fillWidth: true
            }

            IconButton {
                objectName: "dashboardMediaPrevious"
                type: IconButton.Tonal
                icon: "skip_previous"
                disabled: !Players.active?.canGoPrevious
                onClicked: Players.active?.previous()
            }

            IconButton {
                objectName: "dashboardMediaPlayPause"
                type: IconButton.Filled
                icon: Players.active?.isPlaying ? "pause" : "play_arrow"
                disabled: !Players.active?.canTogglePlaying
                padding: Tokens.padding.medium
                onClicked: Players.active?.togglePlaying()
            }

            IconButton {
                objectName: "dashboardMediaNext"
                type: IconButton.Tonal
                icon: "skip_next"
                disabled: !Players.active?.canGoNext
                onClicked: Players.active?.next()
            }

            Item {
                Layout.fillWidth: true
            }

            IconButton {
                objectName: "dashboardMediaRepeat"
                type: IconButton.Tonal
                icon: Players.active?.loopState === MprisLoopState.Track ? "repeat_one" : "repeat"
                checked: Players.active?.loopState === MprisLoopState.Track || Players.active?.loopState === MprisLoopState.Playlist
                disabled: !Players.active?.loopSupported
                onClicked: {
                    const state = Players.active.loopState;
                    if (state === MprisLoopState.None)
                        Players.active.loopState = MprisLoopState.Track;
                    else if (state === MprisLoopState.Track)
                        Players.active.loopState = MprisLoopState.Playlist;
                    else
                        Players.active.loopState = MprisLoopState.None;
                }
            }
        }
    }
}
