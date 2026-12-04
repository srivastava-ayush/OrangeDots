pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import Caelestia.Components
import Caelestia.Config
import Caelestia.Services
import qs.components
import qs.components.controls
import qs.components.effects
import qs.components.images
import qs.services

// Layer one of the two-stage lock screen: a full-bloom player. The clock and
// password live underneath it (see LockView.qml) and are reached by swiping up.
// Only shown when the session locked while media was actually playing.
Item {
    id: root

    required property var player
    // 0 = player fully shown, 1 = clock/password layer. `entrance` is the lock
    // view's content progress so the same travel also plays on lock/unlock.
    property real reveal: 0
    property real entrance: 1

    readonly property real uiScale: Math.max(0.72, Math.min(1, height / 1440))
    // One reversible stage shared by entrance, exit, and layer swipes. Taking
    // the larger of the two avoids doubling the travel mid-swipe during lock.
    readonly property real travel: Math.max(0, Math.min(1, Math.max(1 - entrance, reveal)))
    readonly property real contentTravel: height * 0.06
    readonly property real artTravel: height * 0.4
    readonly property bool hasDuration: Number.isFinite(player?.length) && (player?.length ?? 0) > 0 && player.length <= 2147483647
    readonly property real duration: hasDuration ? player.length : 0
    readonly property real position: Math.max(0, Math.min(player?.position ?? 0, duration))
    readonly property real artSize: Math.max(140, Math.min(width * 0.34, height * 0.38, 420))

    // ---- Lyrics face -------------------------------------------------------
    // The cover doubles as a lyrics card. Availability decides whether it is
    // clickable; the blur only exists while the card is open.
    property bool lyricsOpen: false
    property real coverBlur: 0
    readonly property real artPadding: Math.round(root.artSize * 0.07)
    // Use the list directly: the service emits its change signal just before
    // `hasLyrics` flips, so short-circuiting on that flag can stay stale.
    readonly property bool lyricsAvailable: Lyrics.lyrics.length > 0
    readonly property int lyricIndex: root.lyricsAvailable ? Lyrics.indexForTime(root.position) : -1

    // Same binding hack as the dashboard lyrics: keep the shared service
    // pointed at the track while this layer is on screen. It is idempotent, so
    // the dashboard and the lock surface can both call it.
    readonly property var _lyricsTrack: {
        const p = root.player;
        if (root.visible && p && p.trackTitle)
            Lyrics.setTrack(p.trackArtist, p.trackTitle, p.trackAlbum, p.length);
        return 0;
    }

    signal swipedUp
    signal swipedDown

    onLyricsOpenChanged: coverBlur = lyricsOpen ? 1 : 0
    onVisibleChanged: {
        // Reset to the artwork whenever the player layer goes away, so coming
        // back never resumes a stale lyrics card.
        if (!visible)
            lyricsOpen = false;
    }

    Behavior on coverBlur {
        Anim { type: Anim.SlowEffects }
    }

    function openLyrics(): void {
        if (lyricsAvailable)
            lyricsOpen = true;
    }

    function closeLyrics(): void {
        lyricsOpen = false;
    }

    function toggleLyrics(): void {
        if (lyricsOpen)
            closeLyrics();
        else
            openLyrics();
    }

    function formatTime(seconds: real): string {
        if (!Number.isFinite(seconds) || seconds < 0)
            return "--:--";
        const total = Math.floor(seconds);
        const hours = Math.floor(total / 3600);
        const mins = Math.floor((total % 3600) / 60);
        const secs = (total % 60).toString().padStart(2, "0");
        return hours > 0 ? `${hours}:${mins.toString().padStart(2, "0")}:${secs}` : `${mins}:${secs}`;
    }

    Timer {
        // The lock surface owns no player events of its own, so poll the position
        // while a track is playing (same cadence as the dashboard player).
        running: root.visible && (root.player?.isPlaying ?? false) && (root.player?.positionSupported ?? false)
        interval: GlobalConfig.dashboard.mediaUpdateInterval
        triggeredOnStart: true
        repeat: true
        onTriggered: root.player?.positionChanged()
    }

    // Blurred cover as ambient light behind the player.
    Item {
        id: backdrop

        anchors.fill: parent

        FadeImage {
            anchors.fill: parent
            source: Players.getArtUrl(root.player)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
    }

    MultiEffect {
        anchors.fill: parent
        source: backdrop
        autoPaddingEnabled: false
        blurEnabled: true
        blur: 1
        blurMax: 64
        blurMultiplier: 4
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: "#99000000"
            }
            GradientStop {
                position: 0.4
                color: "#4d000000"
            }
            GradientStop {
                position: 1.0
                color: "#cc000000"
            }
        }
    }

    ColumnLayout {
        id: content

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: root.height * 0.02
        width: Math.min(parent.width - Tokens.padding.extraLarge * 2, Math.max(root.artSize, 520 * root.uiScale))
        spacing: Tokens.spacing.small * root.uiScale
        transform: Translate {
            y: root.contentTravel * root.travel
        }

        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: root.artSize
            implicitHeight: root.artSize
            // The cover leads the rise from the bottom; the text and controls
            // trail it with the smaller content travel above.
            transform: Translate {
                y: root.artTravel * root.travel
            }

            Elevation {
                anchors.fill: artClip
                radius: artClip.radius
                level: 4
            }

            StyledClippingRect {
                id: artClip

                anchors.fill: parent
                radius: Tokens.rounding.extraLarge
                color: Colours.tPalette.m3surfaceContainerHighest

                // The artwork softens in place behind the lyrics, so the words
                // sit on their own blurred cover instead of another card.
                Item {
                    id: coverFace

                    anchors.fill: parent
                    layer.enabled: root.coverBlur > 0.001
                    layer.effect: MultiEffect {
                        autoPaddingEnabled: false
                        blurEnabled: true
                        blur: root.coverBlur
                        blurMax: 32
                    }

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: "music_note"
                        color: Qt.rgba(1, 1, 1, 0.55)
                        fontStyle: Tokens.font.icon.size(Math.round(root.artSize * 0.22)).build()
                        opacity: art.status === Image.Ready ? 0 : 1
                    }

                    FadeImage {
                        id: art

                        anchors.fill: parent
                        source: Players.getArtUrl(root.player)
                        fillMode: Image.PreserveAspectCrop
                    }
                }

                // Extra shade on top of the blur keeps long lyric lines legible
                // even over bright covers.
                Rectangle {
                    anchors.fill: parent
                    color: "#000000"
                    opacity: 0.45 * root.coverBlur
                }

                // Tap the artwork for lyrics; vertical drags still unlock, so
                // starting a swipe on the cover keeps working.
                MouseArea {
                    id: artMouse

                    anchors.fill: parent
                    enabled: !root.lyricsOpen
                    cursorShape: root.lyricsAvailable ? Qt.PointingHandCursor : Qt.ArrowCursor

                    property real pressX: 0
                    property real pressY: 0

                    onPressed: mouse => {
                        pressX = mouse.x;
                        pressY = mouse.y;
                    }
                    onReleased: mouse => {
                        const dx = mouse.x - pressX;
                        const dy = mouse.y - pressY;
                        if (dy <= -60)
                            root.swipedUp();
                        else if (dy >= 60)
                            root.swipedDown();
                        else if (Math.abs(dx) < 8 && Math.abs(dy) < 8)
                            root.toggleLyrics();
                    }
                }

                // Availability hint in the same corner that later becomes the
                // "back to artwork" button.
                IconButton {
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.margins: Math.round(root.artSize * 0.04)
                    visible: root.lyricsAvailable && !root.lyricsOpen
                    type: IconButton.Filled
                    icon: "lyrics"
                    font: Tokens.font.icon.builders.medium.scale(1.25 * root.uiScale).build()
                    padding: Math.round(Tokens.padding.small * root.uiScale)
                    inactiveColour: Qt.rgba(0, 0, 0, 0.32)
                    inactiveOnColour: "#ffffff"
                    onClicked: root.openLyrics()
                }

                Item {
                    id: lyricsFace

                    anchors.fill: parent
                    clip: true
                    visible: opacity > 0.001
                    opacity: root.lyricsOpen ? 1 : 0
                    scale: 0.97 + 0.03 * opacity

                    Behavior on opacity {
                        Anim { type: Anim.DefaultEffects }
                    }

                    // Anywhere on the card dismisses it; the top-right corner
                    // button stays as the explicit affordance.
                    MouseArea {
                        anchors.fill: parent
                        onClicked: root.closeLyrics()
                    }

                    ListView {
                        id: lyricView

                        anchors.fill: parent
                        anchors.topMargin: Math.round(root.artSize * 0.15)
                        anchors.bottomMargin: Math.round(root.artSize * 0.1)
                        anchors.leftMargin: root.artPadding
                        anchors.rightMargin: root.artPadding

                        interactive: false
                        clip: true
                        model: Lyrics.lyrics
                        currentIndex: root.lyricIndex
                        spacing: Tokens.spacing.small
                        boundsBehavior: Flickable.StopAtBounds

                        highlightRangeMode: ListView.ApplyRange
                        highlightMoveDuration: Tokens.anim.durations.large
                        preferredHighlightBegin: (lyricView.height - (lyricView.currentItem?.height ?? 0)) / 2
                        preferredHighlightEnd: (lyricView.height + (lyricView.currentItem?.height ?? 0)) / 2

                        function recenter(): void {
                            if (count > 0 && currentIndex >= 0)
                                positionViewAtIndex(currentIndex, ListView.Center);
                        }

                        Component.onCompleted: Qt.callLater(() => lyricView.recenter())
                        onModelChanged: Qt.callLater(() => lyricView.recenter())
                        onCountChanged: Qt.callLater(() => lyricView.recenter())

                        Connections {
                            target: root

                            function onLyricsOpenChanged(): void {
                                if (root.lyricsOpen)
                                    Qt.callLater(() => lyricView.recenter());
                            }
                        }

                        delegate: StyledText {
                            id: lyricLine

                            required property string modelData
                            required property int index

                            readonly property int distance: Math.abs(index - lyricView.currentIndex)

                            anchors.left: lyricView.contentItem.left
                            anchors.right: lyricView.contentItem.right

                            text: modelData || ". . ."
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                            color: "#ffffff"
                            opacity: distance === 0 ? 1 : Math.max(0.15, 0.55 - (distance - 1) * 0.12)
                            font: Tokens.font.body.builders.medium.scale(1.7 * root.uiScale).weight(distance === 0 ? Font.DemiBold : Font.Normal).build()

                            Behavior on opacity {
                                Anim { type: Anim.DefaultEffects }
                            }
                        }
                    }

                    IconButton {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: Math.round(root.artSize * 0.04)
                        type: IconButton.Filled
                        icon: "image"
                        font: Tokens.font.icon.builders.medium.scale(1.25 * root.uiScale).build()
                        padding: Math.round(Tokens.padding.small * root.uiScale)
                        inactiveColour: Qt.rgba(0, 0, 0, 0.32)
                        inactiveOnColour: "#ffffff"
                        onClicked: root.closeLyrics()
                    }
                }
            }
        }

        Item {
            Layout.preferredHeight: Tokens.spacing.large * root.uiScale
        }

        StyledText {
            Layout.fillWidth: true
            animate: true
            text: (root.player?.trackTitle ?? qsTr("Nothing playing")) || qsTr("Unknown track")
            color: "#ffffff"
            horizontalAlignment: Text.AlignHCenter
            font: Tokens.font.title.builders.large.scale(1.1 * root.uiScale).build()
            elide: Text.ElideRight
        }

        StyledText {
            Layout.fillWidth: true
            animate: true
            text: (root.player?.trackArtist ?? "") || qsTr("Unknown artist")
            color: Qt.rgba(1, 1, 1, 0.72)
            horizontalAlignment: Text.AlignHCenter
            font: Tokens.font.body.builders.medium.scale(root.uiScale).build()
            elide: Text.ElideRight
        }

        StyledText {
            Layout.fillWidth: true
            animate: true
            visible: text.length > 0
            text: root.player?.trackAlbum ?? ""
            color: Qt.rgba(1, 1, 1, 0.5)
            horizontalAlignment: Text.AlignHCenter
            font: Tokens.font.label.builders.medium.scale(root.uiScale).build()
            elide: Text.ElideRight
        }

        Item {
            Layout.preferredHeight: Tokens.spacing.medium * root.uiScale
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            StyledText {
                Layout.preferredWidth: elapsedMetrics.width
                text: root.formatTime(progress.dragging ? progress.pos * root.duration : root.position)
                color: Qt.rgba(1, 1, 1, 0.65)
                font: Tokens.font.mono.builders.small.weight(Font.Medium).build()
                horizontalAlignment: Text.AlignHCenter
            }

            TextMetrics {
                id: elapsedMetrics

                text: root.hasDuration ? root.formatTime(root.duration) : "00:00"
                font: Tokens.font.mono.builders.small.weight(Font.Medium).build()
            }

            StyledSlider {
                id: progress

                Layout.fillWidth: true
                value: root.duration > 0 ? root.position / root.duration : 0
                enabled: root.hasDuration && (root.player?.canSeek ?? false) && (root.player?.positionSupported ?? false)
                wavy: false
                interactionOnMove: false
                fgColour: Colours.palette.m3primary
                bgColour: Qt.rgba(1, 1, 1, 0.25)
                onInteraction: value => {
                    if (enabled)
                        root.player.position = Math.max(0, Math.min(1, value)) * root.duration;
                }
            }

            StyledText {
                Layout.preferredWidth: elapsedMetrics.width
                text: root.hasDuration ? root.formatTime(root.duration) : "--:--"
                color: Qt.rgba(1, 1, 1, 0.65)
                font: Tokens.font.mono.builders.small.weight(Font.Medium).build()
                horizontalAlignment: Text.AlignHCenter
            }
        }

        Item {
            Layout.preferredHeight: Tokens.spacing.medium * root.uiScale
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Tokens.spacing.large * root.uiScale

            IconButton {
                type: IconButton.Text
                icon: "shuffle"
                checked: root.player?.shuffle ?? false
                disabled: !(root.player?.shuffleSupported ?? false)
                font: Tokens.font.icon.builders.medium.scale(1.15 * root.uiScale).build()
                inactiveOnColour: Qt.rgba(1, 1, 1, 0.75)
                activeOnColour: Colours.palette.m3primary
                onClicked: {
                    if (root.player)
                        root.player.shuffle = !root.player.shuffle;
                }
            }

            IconButton {
                type: IconButton.Text
                icon: "skip_previous"
                disabled: !(root.player?.canGoPrevious ?? false)
                font: Tokens.font.icon.builders.medium.scale(1.7 * root.uiScale).build()
                inactiveOnColour: "#ffffff"
                onClicked: root.player?.previous()
            }

            IconButton {
                type: IconButton.Filled
                icon: root.player?.isPlaying ? "pause" : "play_arrow"
                disabled: !(root.player?.canTogglePlaying ?? false)
                font: Tokens.font.icon.builders.medium.scale(2.2 * root.uiScale).build()
                padding: Tokens.padding.medium * root.uiScale
                onClicked: root.player?.togglePlaying()
            }

            IconButton {
                type: IconButton.Text
                icon: "skip_next"
                disabled: !(root.player?.canGoNext ?? false)
                font: Tokens.font.icon.builders.medium.scale(1.7 * root.uiScale).build()
                inactiveOnColour: "#ffffff"
                onClicked: root.player?.next()
            }

            IconButton {
                type: IconButton.Text
                icon: root.player?.loopState === MprisLoopState.Track ? "repeat_one" : "repeat"
                checked: root.player?.loopState === MprisLoopState.Track || root.player?.loopState === MprisLoopState.Playlist
                disabled: !(root.player?.loopSupported ?? false)
                font: Tokens.font.icon.builders.medium.scale(1.15 * root.uiScale).build()
                inactiveOnColour: Qt.rgba(1, 1, 1, 0.75)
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

    // Swipe affordance. The drag itself is owned by LockView so it can work
    // anywhere on the surface, including over the empty artwork margins.
    Column {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottomMargin: root.height * 0.045
        spacing: Tokens.spacing.extraSmall

        MaterialIcon {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "keyboard_arrow_up"
            color: Qt.rgba(1, 1, 1, 0.6)
            fontStyle: Tokens.font.icon.builders.medium.scale(1.4 * root.uiScale).build()
        }

        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: qsTr("Swipe up, scroll or type to unlock")
            color: Qt.rgba(1, 1, 1, 0.5)
            font: Tokens.font.label.builders.medium.scale(root.uiScale).build()
        }
    }
}
