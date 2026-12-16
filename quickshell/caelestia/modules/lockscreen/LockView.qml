pragma ComponentBehavior: Bound

import "center"
import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.services

// Single-layer lock screen. One column, top to bottom: date, large clock, the
// now-playing card, then the profile avatar, user name and password field
// pinned to the bottom. There are no swipe stages and no separate media layer:
// the player is a widget in the same column, so typing never has to reveal
// anything first.
//
// Pure UI: no Wayland lock requests and no authentication decisions. One
// progress value owns the entrance and the exit. The secure surface owns this
// view's lifetime.
FocusScope {
    id: root

    required property Pam pam
    property bool animateEntrance: true
    property bool wakeTracing: false
    property real progress: 1
    property bool unlocking: false

    // PasswordInput gates focus and editing on this. The field is always on
    // screen now, so it simply follows the exit state.
    readonly property bool vanillaActive: !unlocking

    readonly property real contentProgress: Math.max(0, Math.min(1, (progress - 0.25) / 0.75))
    readonly property real screenHeight: height > 0 ? height : 1440
    readonly property real uiScale: Math.max(0.72, Math.min(1, root.screenHeight / 1440))
    // The column only has so much room, so the clock shrinks while the media
    // card is expanded and the password field stays on screen.
    readonly property bool mediaExpanded: mediaCard.item ? mediaCard.item.expanded === true : false
    // Artwork of the playing track, reused by the lock surface as its background
    // while the media card is expanded.
    readonly property string mediaArtUrl: mediaCard.item ? (mediaCard.item.artUrl ?? "") : ""
    // Lyrics are a side panel of the expanded card, so they never show while it
    // is collapsed.
    readonly property bool lyricsShown: root.mediaExpanded && mediaCard.item !== null && mediaCard.item.showLyrics === true
    // The lyrics read as a wide column, deliberately wider than the card, and
    // are clipped to whatever room is left around the centred card so the pair
    // still fits on screen.
    readonly property real lyricsWidth: Math.min(Math.round(column.width * 1.25), Math.max(0, root.width - column.width - Tokens.spacing.medium - Tokens.padding.large * 2))
    // Half of what the panel adds, so sliding the card left centres both.
    readonly property real lyricsShift: root.lyricsShown ? (Tokens.spacing.medium + root.lyricsWidth) / 2 : 0
    property real clockScale: Math.min(1, root.screenHeight / 1440) * (root.mediaExpanded ? 0.55 : 1)

    Behavior on clockScale {
        Anim { type: Anim.FastSpatial }
    }
    readonly property int centerWidth: Math.round(Math.max(0, Math.min(Tokens.sizes.lock.centerWidth * root.uiScale, root.width - Tokens.padding.extraLargeIncreased)))
    readonly property alias passwordInput: center.passwordInput
    readonly property alias stateMessage: center.stateMessage

    signal inputRequested
    signal exitFinished

    focus: true
    clip: true

    function settle(): void {
        if (unlocking)
            return;
        transition.stop();
        progress = 1;
        inputRequested();
    }

    function unlock(): void {
        if (unlocking)
            return;
        transition.stop();
        unlocking = true;
        // Clear this view even when it is exercised without a secure surface.
        // PAM also broadcasts draft clearing to every output on real unlock.
        passwordInput.input.clear();
        transition.to = 0;
        transition.start();
    }

    Component.onCompleted: {
        if (animateEntrance) {
            progress = 0;
            transition.to = 1;
            transition.start();
        } else {
            settle();
        }
    }

    onAnimateEntranceChanged: {
        if (!animateEntrance)
            settle();
    }

    Anim {
        id: transition

        target: root
        property: "progress"
        type: Anim.StandardDecel
        duration: root.unlocking ? Tokens.anim.durations.expressiveFastSpatial : Tokens.anim.durations.expressiveSlowSpatial
        onFinished: {
            if (root.unlocking)
                root.exitFinished();
            else
                root.inputRequested();
        }
    }

    // The entrance/exit flourish: a lock that spins and scales with the same
    // progress value, fading out as the column fades in.
    MaterialIcon {
        anchors.centerIn: parent
        text: "lock"
        fontStyle: Tokens.font.icon.builders.extraLarge.scale(4).weight(Font.Bold).build()
        rotation: 180 + 180 * root.progress
        scale: 0.7 + 0.3 * root.progress
        opacity: (1 - root.contentProgress) * (root.unlocking ? Math.min(1, root.progress * 4) : 1)
    }

    ColumnLayout {
        id: column

        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        // Room for the notch on tall displays without pinning the column to it.
        anchors.topMargin: Math.round(root.screenHeight * 0.05)
        anchors.bottomMargin: Math.round(root.screenHeight * 0.055)
        width: root.centerWidth
        spacing: Tokens.spacing.medium
        opacity: root.contentProgress

        // Date and clock belong together, so they get their own tighter gap
        // instead of the column's generous spacing.
        ColumnLayout {
            id: header

            Layout.fillWidth: true
            // Entrance/exit travel: the date and clock drop in from above the
            // surface with the rest of the top group.
            transform: Translate {
                y: -root.screenHeight * 0.75 * (1 - root.contentProgress)
            }
            // Negative: the clock is pulled up into the blank leading above its
            // glyphs, so the date sits immediately above the numerals instead of
            // floating a font-height away.
            spacing: Tokens.spacing.extraSmall / 2 - clock.glyphTopInset

            StyledText {
                objectName: "lockDate"

                Layout.fillWidth: true
                text: Qt.formatDateTime(Time.date, "dddd, d MMMM")
                color: Colours.palette.m3onSurfaceVariant
                font: Tokens.font.label.builders.medium.scale(1.6 * root.uiScale).build()
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
            }

            Clock {
                id: clock
                objectName: "lockClock"

                Layout.alignment: Qt.AlignHCenter
                centerScale: root.clockScale
            }
        }

        // Now-playing widget. Absent players leave no gap and no dead card.
        Loader {
            id: mediaCard

            Layout.fillWidth: true
            active: Players.active !== null
            visible: active

            transform: [
                Translate {
                    x: -root.lyricsShift

                    Behavior on x {
                        Anim { type: Anim.DefaultSpatial }
                    }
                },
                // Entrance/exit travel: the media card drops in from above the
                // surface alongside the date and clock.
                Translate {
                    y: -root.screenHeight * 0.75 * (1 - root.contentProgress)
                }
            ]

            sourceComponent: Media {
                player: Players.active
                uiScale: root.uiScale
                // Caps the expanded cover so the grown card still fits above
                // the profile block.
                expandedMax: Math.round(root.screenHeight * 0.3)
            }
        }

        // Keeps the identity block at the bottom of the screen.
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 0
        }

        Center {
            id: center

            Layout.fillWidth: true
            lock: root
            // Entrance/exit travel: the avatar, name, password field and
            // feedback rise in from below the surface as one group.
            transform: Translate {
                y: root.screenHeight * 0.75 * (1 - root.contentProgress)
            }
        }
    }

    // Sits beside the right edge of the card, matching its height as it grows,
    // and fades with the rest of the content on entrance and exit.
    LyricsPanel {
        id: lyricsPanel

        x: column.x + column.width + Tokens.spacing.medium - root.lyricsShift
        y: column.y + mediaCard.y
        width: root.lyricsWidth
        height: mediaCard.height
        visible: root.lyricsShown || opacity > 0
        opacity: (root.lyricsShown ? 1 : 0) * root.contentProgress

        Behavior on opacity {
            Anim { type: Anim.DefaultEffects }
        }

        Behavior on x {
            Anim { type: Anim.DefaultSpatial }
        }
    }
}
