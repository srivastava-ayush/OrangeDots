pragma ComponentBehavior: Bound

import QtQuick
import "center"
import Caelestia.Config
import qs.components
import qs.services

// Pure UI: no Wayland lock requests and no authentication decisions. One
// progress value owns the entrance/curtain/exit instead of imperative resets
// across several independent animations. The secure surface owns its lifetime.
//
// With `mediaEnabled` the view becomes two layers: a full-screen player
// (Media.qml) on top and the clock/password underneath. Media is captured when
// the view is created (with one short retry for late MPRIS registration), so a
// track starting later never yanks the password field away mid-typing. Without
// media there is a single, unchanged layer.
FocusScope {
    id: root

    required property Pam pam
    property bool animateEntrance: true
    property bool wakeTracing: false
    property bool mediaEnabled: false
    property real progress: 1
    property bool unlocking: false

    // Media layer state. `mediaMode` is frozen at creation; `reveal` is the
    // reversible spring between the player (0) and the clock/password (1).
    property bool mediaMode: false
    property bool showingVanilla: true
    property real reveal: 1
    property bool revealReady: false
    // Typing should not wait for the slow swipe choreography, so key-triggered
    // reveals use the fast spatial duration.
    property bool fastReveal: false

    readonly property bool vanillaActive: reveal > 0.99
    readonly property real contentProgress: Math.max(0, Math.min(1, (progress - 0.25) / 0.75))
    readonly property real screenHeight: height > 0 ? height : 1440
    readonly property real mediaFraction: Math.max(0, Math.min(1, (0.82 - reveal) / 0.5))
    readonly property real vanillaFraction: Math.max(0, Math.min(1, (reveal - 0.45) / 0.55))
    readonly property real mediaOpacity: contentProgress * mediaFraction
    readonly property real vanillaOpacity: contentProgress * vanillaFraction
    readonly property alias passwordInput: center.passwordInput
    readonly property alias stateMessage: center.stateMessage

    signal inputRequested
    signal exitFinished

    focus: true
    clip: true

    function beginSession(): void {
        // Initial placement must never animate: the surface appears already on
        // the correct layer, then the entrance tween owns the first motion.
        revealBehavior.enabled = false;
        mediaMode = mediaEnabled && (Players.active?.isPlaying ?? false);
        showingVanilla = !mediaMode;
        reveal = showingVanilla ? 1 : 0;
        revealReady = true;
        revealBehavior.enabled = true;
        // MPRIS sources can still be enumerating right after a fresh start, so
        // give a player a moment to appear before locking in the plain view.
        if (mediaEnabled && !mediaMode)
            mediaDiscovery.restart();
    }

    function showVanilla(fast: bool): void {
        if (!mediaMode || unlocking)
            return;
        fastReveal = fast === true;
        showingVanilla = true;
        reveal = 1;
    }

    function showMedia(): void {
        if (!mediaMode || unlocking)
            return;
        fastReveal = false;
        showingVanilla = false;
        reveal = 0;
    }

    // Typing on the player writes straight into the password field, which is
    // still hidden, so the first keystroke is never lost during the slide.
    function insertTyped(text: string): void {
        if (!root.passwordInput.editable || text.length === 0)
            return;
        const input = root.passwordInput.input;
        input.insert(input.length, text);
    }

    function settle(): void {
        if (unlocking)
            return;
        transition.stop();
        progress = 1;
        if (vanillaActive)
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
        beginSession();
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

    onRevealChanged: {
        if (!revealReady || unlocking)
            return;
        if (vanillaActive) {
            Qt.callLater(() => {
                if (root.vanillaActive && !root.unlocking)
                    root.inputRequested();
            });
        } else if (reveal < 0.9) {
            root.passwordInput.deactivateInput();
        }
    }

    Keys.onPressed: event => {
        if (!root.mediaMode || root.unlocking)
            return;
        if (!root.vanillaActive) {
            // Any key opens the password layer. Printable characters are
            // inserted immediately instead of waiting for the reveal tween.
            const command = event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier);
            const printable = !command && event.text.length > 0 && event.text.charCodeAt(0) >= 0x20;
            if (printable)
                root.insertTyped(event.text);
            root.showVanilla(true);
            event.accepted = true;
        } else if (event.key === Qt.Key_Down || event.key === Qt.Key_Escape) {
            root.showMedia();
            event.accepted = true;
        }
    }

    // A player disappearing (rather than pausing) has no controls left to show,
    // so fall back to the clock instead of leaving a dead card on screen.
    Connections {
        target: Players
        function onActiveChanged(): void {
            if (root.mediaMode && !Players.active && !root.vanillaActive)
                root.showVanilla();
        }
    }

    // Same expressive-slow timing as the entrance/exit tween, so sliding up
    // plays the player's entrance in reverse instead of a quick cross-fade.
    Behavior on reveal {
        id: revealBehavior

        enabled: false

        Anim {
            type: Anim.StandardDecel
            duration: root.fastReveal ? Tokens.anim.durations.expressiveFastSpatial : Tokens.anim.durations.expressiveSlowSpatial
        }
    }

    // One late attempt to pick up a player that finished registering after the
    // surface was created. Never hijacks a draft that is already being typed.
    Timer {
        id: mediaDiscovery

        interval: 1200
        repeat: false
        onTriggered: {
            if (root.mediaMode || root.unlocking || !root.revealReady || !root.vanillaActive)
                return;
            if (!(Players.active?.isPlaying ?? false) || root.passwordInput.input.length > 0)
                return;
            root.mediaMode = true;
            root.showMedia();
        }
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

    // Drag anywhere that is not an interactive control. Kept behind both layers
    // so buttons, the slider and the password field keep their own events.
    MouseArea {
        id: dragArea

        anchors.fill: parent
        z: -1
        enabled: root.mediaMode && !root.unlocking

        property real pressY
        property bool tracking: false

        onPressed: mouse => {
            pressY = mouse.y;
            tracking = true;
        }
        onReleased: mouse => {
            if (!tracking)
                return;
            tracking = false;
            const dy = mouse.y - pressY;
            if (dy <= -60 && !root.vanillaActive)
                root.showVanilla();
            else if (dy >= 60 && root.vanillaActive)
                root.showMedia();
        }
        onCanceled: tracking = false
    }

    MaterialIcon {
        anchors.centerIn: parent
        text: "lock"
        fontStyle: Tokens.font.icon.builders.extraLarge.scale(4).weight(Font.Bold).build()
        rotation: 180 + 180 * root.progress
        scale: 0.7 + 0.3 * root.progress
        opacity: (1 - root.contentProgress) * (root.unlocking ? Math.min(1, root.progress * 4) : 1)
    }

    Media {
        anchors.fill: parent
        player: Players.active
        reveal: root.reveal
        entrance: root.contentProgress
        visible: root.mediaMode && root.mediaOpacity > 0.001
        // The layer only fades; the cover/time do the directional travelling
        // inside Media.qml so entrance, exit, and swipes share one motion.
        opacity: root.mediaOpacity
        onSwipedUp: root.showVanilla()
        onSwipedDown: root.showMedia()
    }

    // One clock serves both layers. It starts in the media layer's top slot and
    // morphs (position, size, colours) into the password layer's clock as the
    // reveal grows, unwinding on the way back. Center.qml keeps an invisible
    // instance only so the password row stays in its usual place.
    Clock {
        id: heroClock

        readonly property real mediaUiScale: Math.max(0.72, Math.min(1, root.screenHeight / 1440))
        readonly property real mediaTop: root.height * 0.055 + dateLift

        x: (root.width - width) / 2
        y: mediaTop + (center.y - mediaTop) * root.reveal - root.height * 0.34 * (1 - root.contentProgress)
        width: implicitWidth
        height: implicitHeight
        visible: root.mediaMode && root.contentProgress > 0.001
        opacity: root.contentProgress
        centerScale: center.centerScale
        mediaScale: heroClock.mediaUiScale
        morph: root.reveal
    }

    Center {
        id: center

        anchors.centerIn: parent
        width: centerWidth
        // Keep clock/input together instead of distributing spare screen height
        // between the rows of the center column.
        height: implicitHeight
        lock: root
        visible: opacity > 0.001
        enabled: root.vanillaActive
        opacity: root.vanillaOpacity
        scale: (0.9 + 0.1 * root.contentProgress) * (0.96 + 0.04 * root.vanillaFraction)
    }

    // Only shown while the player layer can be returned to, so the plain lock
    // screen keeps its original, uncluttered centre.
    Column {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottomMargin: root.height * 0.045
        spacing: Tokens.spacing.extraSmall
        visible: root.mediaMode && root.vanillaActive && !root.unlocking

        MaterialIcon {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "keyboard_arrow_down"
            color: Colours.palette.m3onSurfaceVariant
            opacity: 0.6
            fontStyle: Tokens.font.icon.builders.medium.scale(1.3).build()
        }

        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: qsTr("Swipe or scroll down for player")
            color: Colours.palette.m3onSurfaceVariant
            opacity: 0.6
            font: Tokens.font.label.medium
        }
    }

    // Scroll or trackpad flips between the layers from anywhere, including on
    // top of the player controls. It sits above both layers so nothing else can
    // swallow the wheel, but `acceptedButtons: NoButton` lets clicks and drags
    // fall through to the buttons, slider and password field underneath.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        enabled: root.mediaMode && !root.unlocking

        property real accumulatedY: 0

        onWheel: wheel => {
            const dy = wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : wheel.pixelDelta.y;
            if (dy === 0)
                return;
            // Reset on direction changes and wait for about half a notch so
            // trackpad jitter cannot flip the layer on its own.
            if (Math.sign(dy) !== Math.sign(accumulatedY))
                accumulatedY = 0;
            accumulatedY += dy;
            wheel.accepted = true;
            if (Math.abs(accumulatedY) < 60)
                return;
            if (accumulatedY > 0)
                root.showVanilla();
            else
                root.showMedia();
            accumulatedY = 0;
        }
    }
}
