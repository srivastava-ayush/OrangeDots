import "media"
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Widgets
import Caelestia.Config
import Caelestia.Services
import qs.components
import qs.components.controls
import qs.services

Item {
    id: root

    required property ScreenState screenState

    // The lyrics side panel follows the current track: it only takes space when
    // the track actually has synced lyrics, so a track without lyrics leaves
    // the media card the full available width. `lyricsOverride` holds the
    // corner toggle's manual choice (null = follow availability).
    property var lyricsOverride: null
    readonly property bool lyricsAvailable: Players.active !== null && Lyrics.hasLyrics
    readonly property bool lyricsVisible: root.lyricsOverride === null ? root.lyricsAvailable : root.lyricsOverride
    readonly property bool useSourceTabs: DashboardOptions.mediaSourceStyle === "tabs"
    readonly property real equalizerHeight: 28
    property string currentArtUrl: Players.getArtUrl(Players.active)
    property string displayedArtUrl: ""
    property string previousArtUrl: ""

    Component.onCompleted: root.displayedArtUrl = root.currentArtUrl
    onCurrentArtUrlChanged: root.queueArtSwitch()

    // Drops the manual choice on a new track so the panel follows that track's
    // own lyrics availability again.
    readonly property string trackKey: Players.active ? `${Players.active.trackArtist}|${Players.active.trackTitle}|${Players.active.trackAlbum}` : ""
    onTrackKeyChanged: root.lyricsOverride = null

    // Keep the shared lyrics service pointed at the active track. This lives
    // here (not in LyricList) so availability and synced lines keep updating
    // even while the lyrics panel is tucked away.
    readonly property var lyricsSync: {
        const p = Players.active;
        if (p)
            Lyrics.setTrack(p.trackArtist, p.trackTitle, p.trackAlbum, p.length);
        else
            Lyrics.clearTrack();
    }

    function toggleLyrics(): void {
        root.lyricsOverride = !root.lyricsVisible;
    }

    function toggleSpotifyScratchpad(): void {
        const configHome = Quickshell.env("XDG_CONFIG_HOME") || `${Quickshell.env("HOME")}/.config`;
        screenState.dashboard = false;
        Quickshell.execDetached(["bash", `${configHome}/hypr/scripts/toggle-spotify.sh`]);
    }

    // Publish the old artwork before the new one so the cover component can
    // crossfade the two layers whenever the active source changes.
    function queueArtSwitch(): void {
        if (root.currentArtUrl === root.displayedArtUrl)
            return;
        root.previousArtUrl = root.displayedArtUrl;
        root.displayedArtUrl = root.currentArtUrl;
    }

    implicitWidth: Tokens.sizes.dashboard.mediaTabWidth
    implicitHeight: Tokens.sizes.dashboard.mediaTabHeight

    // Flush with the dashboard view like the other tabs: the pane's own
    // margins already provide the outer spacing.
    RowLayout {
        anchors.fill: parent
        spacing: Tokens.spacing.extraLarge

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            state: Players.active ? "" : "noMedia"

            states: State {
                name: "noMedia"

                PropertyChanges {
                    noMedia.opacity: 1
                    content.opacity: 0
                }
            }

            transitions: [
                Transition {
                    from: ""

                    SequentialAnimation {
                        Anim {
                            target: content
                            property: "opacity"
                            type: Anim.DefaultEffects
                        }
                        Anim {
                            target: noMedia
                            property: "opacity"
                            type: Anim.SlowEffects
                        }
                    }
                },
                Transition {
                    to: ""

                    SequentialAnimation {
                        Anim {
                            target: noMedia
                            property: "opacity"
                            type: Anim.DefaultEffects
                        }
                        Anim {
                            target: content
                            property: "opacity"
                            type: Anim.SlowEffects
                        }
                    }
                }
            ]

            Loader {
                id: noMedia
                objectName: "dashboardMediaEmpty"

                anchors.centerIn: parent
                active: opacity > 0
                opacity: 0

                sourceComponent: ColumnLayout {
                    spacing: Tokens.spacing.small

                    // Frosted icon tile with a soft, macOS-like drop shadow.
                    Item {
                        Layout.bottomMargin: Tokens.spacing.small
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: 96
                        implicitHeight: 96

                        layer.enabled: true
                        layer.effect: MultiEffect {
                            shadowEnabled: true
                            shadowColor: Qt.alpha("black", 0.5)
                            shadowOpacity: 0.5
                            shadowBlur: 0.8
                            shadowVerticalOffset: 10
                        }

                        StyledRect {
                            anchors.fill: parent
                            radius: Tokens.rounding.extraLarge
                            color: Colours.palette.m3secondaryContainer
                            border.width: 1
                            border.color: Qt.alpha(Colours.palette.m3outlineVariant, 0.5)

                            MaterialIcon {
                                anchors.centerIn: parent
                                text: "queue_music"
                                fontStyle: Tokens.font.icon.builders.large.scale(2).build()
                                color: Colours.palette.m3onSecondaryContainer
                            }
                        }
                    }

                    StyledText {
                        objectName: "dashboardMediaEmptyTitle"

                        Layout.alignment: Qt.AlignHCenter
                        text: qsTr("Nothing playing")
                        font: Tokens.font.headline.medium
                    }

                    StyledText {
                        text: qsTr("Play something for it to show up here!")
                        color: Colours.palette.m3onSurfaceVariant
                        font: Tokens.font.body.large
                    }

                    // Only part of the empty-state loader, so it disappears as
                    // soon as a player becomes active.
                    IconTextButton {
                        objectName: "dashboardMediaOpenSpotify"

                        Layout.topMargin: Tokens.spacing.medium
                        Layout.alignment: Qt.AlignHCenter
                        icon: "music_note"
                        text: qsTr("Open Spotify")
                        onClicked: root.toggleSpotifyScratchpad()
                    }
                }
            }

            Loader {
                id: content
                objectName: "dashboardMediaContent"

                anchors.fill: parent
                active: opacity > 0

                sourceComponent: RowLayout {
                    // The lyrics panel owns the gap as part of its animated
                    // width, so the card gets the whole space when it is hidden
                    // without animating two layout properties at once.
                    spacing: 0

                    // A frosted "now playing" card: translucent tonal surface,
                    // hairline border and an ambient primary-colour wash.
                    // StyledClippingRect (not clip: true) clips the wash to the
                    // rounded corners instead of leaving square edges.
                    StyledClippingRect {
                        id: mediaCard
                        objectName: "dashboardMediaCard"

                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        color: Colours.tPalette.m3surfaceContainer
                        radius: Tokens.rounding.extraLarge
                        border.width: 1
                        border.color: Qt.alpha(Colours.palette.m3outlineVariant, 0.45)

                        // Ambient wash — macOS-style vibrancy tinted with the
                        // live Material 3 primary colour.
                        Rectangle {
                            anchors.top: parent.top
                            anchors.left: parent.left
                            width: parent.width * 0.65
                            height: parent.height
                            gradient: Gradient {
                                orientation: Gradient.Horizontal

                                GradientStop {
                                    position: 0
                                    color: Qt.alpha(Colours.palette.m3primary, 0.14)
                                }
                                GradientStop {
                                    position: 1
                                    color: "transparent"
                                }
                            }
                        }

                        // Top gloss line, like a frosted glass edge.
                        Rectangle {
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.margins: 1
                            height: 1
                            color: Qt.alpha("white", 0.07)
                        }

                        // Behind the content: buttons/seek consume their own clicks,
                        // while artwork, metadata and free space toggle Super+S.
                        MouseArea {
                            objectName: "dashboardMediaSpotifyToggle"
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.toggleSpotifyScratchpad()
                        }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Tokens.padding.large
                            anchors.rightMargin: Tokens.padding.large
                            anchors.topMargin: Tokens.padding.large
                            anchors.bottomMargin: Tokens.padding.large + root.equalizerHeight
                            spacing: Tokens.spacing.medium

                            // Chrome-style source tabs across the top of the card;
                            // leave room for the lyrics toggle in the corner.
                            SourceTabs {
                                id: playerTabs

                                visible: root.useSourceTabs
                                Layout.fillWidth: true
                                Layout.rightMargin: lyricsToggle.width + Tokens.spacing.small
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                spacing: Tokens.spacing.extraLarge

                                ColumnLayout {
                                    id: artworkColumn
                                    readonly property real artworkSize: Math.max(64, Math.min(mediaCard.height - Tokens.padding.large * 2
                                        - (root.useSourceTabs ? playerTabs.implicitHeight + Tokens.spacing.medium : 0)
                                        - root.equalizerHeight - Tokens.spacing.medium
                                        - (root.useSourceTabs ? 0 : playerSelector.implicitHeight + Tokens.spacing.small), 220))
                                    Layout.alignment: Qt.AlignVCenter
                                    Layout.preferredWidth: artworkSize
                                    Layout.maximumWidth: artworkSize
                                    Layout.minimumWidth: 0
                                    spacing: Tokens.spacing.small

                                    SplitButton {
                                        id: playerSelector
                                        objectName: "dashboardMediaSourceDropdown"

                                        visible: !root.useSourceTabs
                                        Layout.alignment: Qt.AlignHCenter
                                        horizontalPadding: Tokens.padding.small
                                        verticalPadding: Tokens.padding.extraSmall
                                        type: SplitButton.Tonal
                                        expandOnHover: true
                                        disabled: !Players.list.length
                                        active: menuItems.find(m => m.modelData === Players.active) ?? menuItems[0] ?? null
                                        menu.onItemSelected: item => Players.manualActive = (item as PlayerItem).modelData

                                        menuItems: playerList.instances
                                        fallbackIcon: "music_off"
                                        fallbackText: qsTr("No players")
                                        menuOnTop: false
                                        stateLayer.disabled: true

                                        minLeftWidth: Math.max(0, artworkColumn.artworkSize - expandBtn.implicitWidth - spacing)
                                        label.Layout.maximumWidth: Math.max(0, artworkColumn.artworkSize - expandBtn.implicitWidth - spacing - horizontalPadding * 2 - iconLabel.implicitWidth - textRow.spacing - Tokens.spacing.small)
                                        label.elide: Text.ElideRight

                                        Variants {
                                            id: playerList

                                            model: Players.list

                                            PlayerItem {}
                                        }
                                    }

                                    // Large album art with a soft drop shadow.
                                    Item {
                                        id: artworkFrame

                                        Layout.fillWidth: true
                                        Layout.preferredHeight: artworkColumn.artworkSize
                                        Layout.minimumHeight: 0
                                        Layout.maximumHeight: artworkColumn.artworkSize

                                        layer.enabled: true
                                        layer.effect: MultiEffect {
                                            shadowEnabled: true
                                            shadowColor: Qt.alpha("black", 0.55)
                                            shadowOpacity: 0.6
                                            shadowBlur: 0.8
                                            shadowHorizontalOffset: 0
                                            shadowVerticalOffset: 8
                                        }

                                        ClippingRectangle {
                                            id: artwork
                                            objectName: "dashboardMediaArtwork"

                                            property bool pendingFade: false

                                            function prepareCoverFade(): void {
                                                coverSwitchAnim.stop();
                                                previousCover.opacity = root.previousArtUrl.length > 0 ? 1 : 0;
                                                currentCover.opacity = 0;
                                                currentCover.scale = 0.94;
                                                pendingFade = true;
                                                Qt.callLater(artwork.tryStartCoverFade);
                                            }

                                            function tryStartCoverFade(): void {
                                                if (!pendingFade)
                                                    return;
                                                if (root.displayedArtUrl.length > 0 && currentCover.status !== Image.Ready && currentCover.status !== Image.Error)
                                                    return;
                                                pendingFade = false;
                                                coverSwitchAnim.restart();
                                            }

                                            anchors.fill: parent
                                            radius: Tokens.rounding.extraLarge
                                            color: Colours.palette.m3secondaryContainer
                                            border.width: 1
                                            border.color: Qt.alpha(Colours.palette.m3outlineVariant, 0.4)

                                            Connections {
                                                target: root

                                                function onDisplayedArtUrlChanged(): void {
                                                    artwork.prepareCoverFade();
                                                }
                                            }

                                            MaterialIcon {
                                                anchors.centerIn: parent
                                                text: "music_note"
                                                fontStyle: Tokens.font.icon.builders.large.scale(2).build()
                                                color: Colours.palette.m3onSecondaryContainer
                                            }

                                            Image {
                                                id: previousCover

                                                anchors.fill: parent
                                                source: root.previousArtUrl
                                                fillMode: Image.PreserveAspectCrop
                                                asynchronous: true
                                                sourceSize.width: 440
                                                sourceSize.height: 440
                                                opacity: 0
                                                visible: opacity > 0
                                            }

                                            Image {
                                                id: currentCover

                                                anchors.fill: parent
                                                source: root.displayedArtUrl
                                                fillMode: Image.PreserveAspectCrop
                                                asynchronous: true
                                                sourceSize.width: 440
                                                sourceSize.height: 440

                                                onStatusChanged: {
                                                    if (artwork.pendingFade && (status === Image.Ready || status === Image.Error))
                                                        artwork.tryStartCoverFade();
                                                }
                                            }

                                            ParallelAnimation {
                                                id: coverSwitchAnim

                                                Anim {
                                                    target: currentCover
                                                    property: "opacity"
                                                    from: 0
                                                    to: 1
                                                    type: Anim.FastEffects
                                                }

                                                Anim {
                                                    target: currentCover
                                                    property: "scale"
                                                    from: 0.94
                                                    to: 1
                                                    type: Anim.DefaultSpatial
                                                }

                                                Anim {
                                                    target: previousCover
                                                    property: "opacity"
                                                    from: 1
                                                    to: 0
                                                    type: Anim.FastEffects
                                                }

                                                onFinished: previousCover.opacity = 0
                                            }

                                            // Subtle bottom sheen over the cover.
                                            Rectangle {
                                                anchors.left: parent.left
                                                anchors.right: parent.right
                                                anchors.bottom: parent.bottom
                                                height: parent.height * 0.35
                                                gradient: Gradient {
                                                    orientation: Gradient.Vertical

                                                    GradientStop {
                                                        position: 0
                                                        color: "transparent"
                                                    }
                                                    GradientStop {
                                                        position: 1
                                                        color: Qt.alpha("black", 0.18)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                Details {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                }
                            }
                        }

                        // Full-width equaliser pinned flush to the bottom edge of
                        // the media card; StyledClippingRect handles the corners.
                        EqBars {
                            objectName: "dashboardMediaVisualizer"

                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: root.equalizerHeight
                            barWidth: 4
                            barSpacing: 2
                            fixedBarCount: 120
                        }

                        // Toggle for the lyrics panel, pinned to the card's
                        // top-right corner. It works regardless of whether the
                        // track has lyrics, so the panel can be forced open
                        // (showing "No lyrics found") or tucked away.
                        IconButton {
                            id: lyricsToggle
                            objectName: "dashboardMediaLyricsToggle"

                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.margins: Tokens.padding.medium
                            type: IconButton.Tonal
                            checked: root.lyricsVisible
                            icon: "lyrics"
                            onClicked: root.toggleLyrics()
                        }

                    }

                    // Animated lyrics panel: its animated implicit width drives
                    // the layout, so hiding it (or showing it) glides the card
                    // between full width and the split view instead of jumping.
                    // The content keeps its natural size and is clipped by the
                    // shrinking wrapper, so the lyrics never reflow mid-animation.
                    Item {
                        id: lyricsPanel
                        objectName: "dashboardMediaLyricsPanel"

                        readonly property real openWidth: Tokens.sizes.dashboard.mediaSectionWidth + Tokens.spacing.extraLarge
                        readonly property bool shown: root.lyricsVisible

                        Layout.fillHeight: true
                        Layout.preferredWidth: implicitWidth
                        implicitWidth: shown ? openWidth : 0
                        visible: implicitWidth > 0.5
                        opacity: shown ? 1 : 0
                        clip: true

                        Loader {
                            id: lyricsContent

                            anchors.right: parent.right
                            width: Tokens.sizes.dashboard.mediaSectionWidth
                            height: parent.height
                            active: true
                            asynchronous: true

                            sourceComponent: LyricsAndSelector {}
                        }

                        Behavior on implicitWidth {
                            Anim {
                                type: Anim.DefaultSpatial
                            }
                        }

                        Behavior on opacity {
                            Anim {
                                type: Anim.DefaultEffects
                            }
                        }
                    }
                }
            }
        }
    }

    // One entry per MPRIS player, used by the dropdown source selector.
    component PlayerItem: MenuItem {
        required property MprisPlayer modelData

        icon: modelData === Players.active ? "check" : ""
        text: Players.getIdentity(modelData)
        activeIcon: "animated_images"
    }
}
