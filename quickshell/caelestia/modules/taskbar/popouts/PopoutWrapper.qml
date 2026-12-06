pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Caelestia.Config
import qs.components
import qs.services
import qs.modules.settings
import qs.modules.windowinfo

Item {
    id: root

    required property ShellScreen screen
    required property ScreenState screenState
    required property real offsetScale

    readonly property alias content: content
    readonly property alias winfo: winfo
    readonly property alias nexus: nexus

    readonly property real nonAnimWidth: children.find(c => c.shouldBeActive)?.implicitWidth ?? content.implicitWidth
    readonly property real nonAnimHeight: children.find(c => c.shouldBeActive)?.implicitHeight ?? content.implicitHeight
    readonly property Item current: (content.item as PopoutContent)?.current ?? null
    readonly property bool isDetached: detachedMode.length > 0
    readonly property bool notificationsOpen: hasCurrent && currentName === "notifications" && !isDetached
    property bool notificationShortcutActive
    property bool hovered
    property bool anchorHovered
    property bool pointerInHoverRegion

    // Dwell required on a status icon before its popout opens or an already
    // open popout shifts to it. A fast sweep across the row keeps resetting the
    // intent, so nothing flashes and the menu stays put until the pointer
    // actually settles on a different icon. Kept just above the pill's 60 ms
    // release grace so menu switches track the pointer without flicker.
    property int statusHoverDelay: 60

    property string pendingHoverName: ""
    property Item pendingHoverItem: null
    property var pendingHoverCenter: null

    function cancelHoverIntent(): void {
        hoverIntent.stop();
        pendingHoverName = "";
        pendingHoverItem = null;
        pendingHoverCenter = null;
    }

    // Travel sign between the currently shown menu and a candidate one. Read
    // the live centres along the bar's main axis (x when horizontal, y when
    // vertical), so the answer also works for a vertical bar.
    function directionTo(center: var): real {
        if (!hasCurrent || !center)
            return 0;
        const next = typeof center === "function" ? center() : center;
        const delta = next - currentCenter;
        if (!delta)
            return 0;
        return delta > 0 ? 1 : -1;
    }

    function queueStatusHover(name: string, item: Item, center: var): void {
        cancelClose();
        anchorHovered = true;
        if (hasCurrent && currentName === name) {
            cancelHoverIntent();
            return;
        }
        // Debounce target changes, not pointer motion inside the same icon.
        // Keep the existing surface alive until the new target is intentional.
        if (pendingHoverName === name && pendingHoverItem === item)
            return;
        pendingHoverName = name;
        pendingHoverItem = item;
        pendingHoverCenter = center;
        hoverIntent.restart();
    }

    Timer {
        id: hoverIntent

        interval: root.statusHoverDelay

        onTriggered: {
            const item = root.pendingHoverItem;
            const name = root.pendingHoverName;
            const center = root.pendingHoverCenter;
            root.cancelHoverIntent();
            if (!item || !root.anchorHovered || root.isDetached || root.notificationShortcutActive)
                return;
            // Freeze the travel direction before the centre binding moves to
            // the new icon; both cards in the transition read the same sign.
            root.directionPending = name !== root.currentName;
            root.switchDirection = root.directionTo(center);
            root.currentName = name;
            root.currentCenter = Qt.binding(center);
            root.hasCurrent = true;
        }
    }

    signal hoverClosed

    function cancelClose(): void {
        closeTimer.stop();
    }

    function scheduleClose(): void {
        cancelHoverIntent();
        if (!closeTimer.running)
            closeTimer.start();
    }

    onHoveredChanged: {
        if (hovered)
            cancelClose();
        else
            scheduleClose();
    }

    Timer {
        id: closeTimer

        // Bridge pointer-event ordering, icon padding, and the opening animation.
        interval: 180
        onTriggered: {
            if (root.hovered || root.anchorHovered || root.pointerInHoverRegion || root.isDetached || root.notificationShortcutActive)
                return;
            if (root.currentName.startsWith("traymenu") && ((root.current as StackView)?.depth ?? 0) > 1)
                return;
            root.hasCurrent = false;
            root.hoverClosed();
        }
    }

    onNotificationsOpenChanged: {
        if (!notificationsOpen)
            notificationShortcutActive = false;
        screenState.notifShade = notificationsOpen;
    }

    Connections {
        target: root.screenState

        function onNotifShadeChanged(): void {
            if (!root.screenState.notifShade && root.currentName === "notifications")
                root.hasCurrent = false;
        }
    }

    property alias currentName: popoutState.currentName
    property alias hasCurrent: popoutState.hasCurrent
    property alias switchDirection: popoutState.switchDirection

    // Set just before a pointer-driven switch so the currentName handler knows
    // the direction was intentional. Direct subpage changes (network ↔
    // password, tray menu depth) leave it false and fall back to a plain
    // crossfade instead of inheriting a stale travel sign.
    property bool directionPending: false

    onCurrentNameChanged: {
        if (directionPending) {
            directionPending = false;
            return;
        }
        switchDirection = 0;
    }

    onHasCurrentChanged: {
        if (!hasCurrent) {
            cancelClose();
            anchorHovered = false;
            pointerInHoverRegion = false;
            // Closing is not a directional switch: let the next open start
            // with a plain fade instead of inheriting the last travel sign.
            switchDirection = 0;
        }
    }
    property real currentCenter

    property string detachedMode
    property string queuedMode
    property var queuedSubPages: []

    function detach(mode: string): void {
        if (mode === "winfo") {
            detachedMode = mode;
            focus = true;
        } else {
            openNexus(mode, []);
        }
    }

    function openNexus(page: string, subPages: var): void {
        cancelHoverIntent();
        const alreadyOpen = detachedMode === "any" && !!nexus.item;
        queuedMode = PageRegistry.pages.some(entry => entry.id === page) ? page : "appearance";
        queuedSubPages = Array.isArray(subPages) ? subPages.slice() : [];
        cancelClose();
        detachedMode = "any";
        if (alreadyOpen) nexus.item.navigateTo(queuedMode, queuedSubPages);
        focus = true;
    }

    function close(): void {
        cancelHoverIntent();
        cancelClose();
        anchorHovered = false;
        pointerInHoverRegion = false;
        hasCurrent = false;
        detachedMode = "";
    }

    implicitWidth: nonAnimWidth
    implicitHeight: nonAnimHeight

    focus: hasCurrent
    Keys.onEscapePressed: {
        // Forward escape to password popout if active, otherwise close
        if (!isDetached && currentName === "wirelesspassword" && content.item) {
            const passwordPopout = (content.item as PopoutContent)?.children.find(c => c.name === "wirelesspassword");
            if (passwordPopout && passwordPopout.item) {
                passwordPopout.item.closeDialog();
                return;
            }
        }
        close();
    }

    Keys.onPressed: event => {
        // Don't intercept keys when password popout is active - let it handle them
        if (!isDetached && currentName === "wirelesspassword") {
            event.accepted = false;
        }
    }

    PopoutState {
        id: popoutState

        onDetachRequested: mode => root.detach(mode)
    }

    HyprlandFocusGrab {
        active: !!Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") && (root.isDetached || root.notificationShortcutActive)
        windows: [QsWindow.window]
        onCleared: root.close()
    }

    Binding {
        when: root.isDetached || root.notificationShortcutActive || (root.hasCurrent && root.currentName === "wirelesspassword")

        target: QsWindow.window
        property: "WlrLayershell.keyboardFocus"
        value: WlrKeyboardFocus.OnDemand
    }

    Comp {
        id: content

        shouldBeActive: root.hasCurrent && !root.detachedMode
        anchors.fill: parent

        sourceComponent: PopoutContent {
            popouts: popoutState
            screenState: root.screenState
        }
    }

    Comp {
        id: winfo

        shouldBeActive: root.detachedMode === "winfo"
        anchors.centerIn: parent

        sourceComponent: WindowInfo {
            screen: root.screen
            client: Hypr.activeToplevel
        }
    }

    Comp {
        id: nexus

        shouldBeActive: root.detachedMode === "any"
        anchors.centerIn: parent

        sourceComponent: StyledClippingRect {
            radius: Tokens.rounding.extraLarge
            implicitWidth: nexusInner.implicitWidth
            implicitHeight: nexusInner.implicitHeight
            readonly property alias nState: nexusInner.nState
            function navigateTo(page: string, subPages: var): void {
                nexusInner.navigateTo(page, subPages);
            }

            SettingsView {
                id: nexusInner

                anchors.fill: parent
                nState.screen: root.screen
                nState.animatingContainer: nexus.opacity < 1
                Component.onCompleted: navigateTo(root.queuedMode, root.queuedSubPages)
                onClose: root.close()
                onDetach: {
                    const state = nexusInner.nState;
                    SettingsWindows.popOut(PageRegistry.pages[state.currentPageIdx]?.id ?? "appearance", state.subPageIdxStack, root.screen);
                    root.close();
                }
            }
        }
    }

    // The panel is one continuous surface: its bounds follow a critically
    // damped spring instead of a fixed-duration tween. A sweep across status
    // icons retargets the spring mid-flight, so the surface flows from one
    // menu size to the next without restarting (which is what made it stutter).
    Behavior on implicitWidth {
        SpringAnim {
            role: SpringAnim.Surface
            // Stop once the surface is visually at rest (<1px, <1px/s) instead
            // of waking the render loop with sub-pixel updates for another second.
            epsilon: 1
        }
    }

    Behavior on implicitHeight {
        enabled: root.offsetScale < 1

        SpringAnim {
            role: SpringAnim.Surface
            epsilon: 1
        }
    }

    component Comp: Loader {
        id: comp

        property bool shouldBeActive

        active: false
        opacity: 0

        // Makes the loader load on the same frame shouldBeActive becomes true, which ensures size is set
        states: State {
            name: "active"
            when: comp.shouldBeActive

            PropertyChanges {
                comp.opacity: 1
                comp.active: true
            }
        }

        transitions: [
            Transition {
                from: ""
                to: "active"

                SequentialAnimation {
                    PropertyAction {
                        property: "active"
                    }
                    Anim {
                        type: Anim.DefaultEffects
                        property: "opacity"
                    }
                }
            },
            Transition {
                from: "active"
                to: ""

                SequentialAnimation {
                    Anim {
                        type: Anim.DefaultEffects
                        property: "opacity"
                    }
                    PropertyAction {
                        property: "active"
                    }
                }
            }
        ]
    }
}
