pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Caelestia.Blobs
import Caelestia.Config
import qs.components
import qs.components.containers
import qs.services
import qs.modules.taskbar

StyledWindow {
    id: root

    readonly property alias bar: bar
    readonly property alias interactionWrapper: interactions
    readonly property alias mediaIsland: panels.mediaIsland

    readonly property ScreenState screenState: ShellState.forScreen(screen)

    readonly property HyprlandMonitor monitor: Hypr.monitorFor(screen)
    readonly property bool hasSpecialWorkspace: (monitor?.lastIpcObject.specialWorkspace?.name.length ?? 0) > 0
    readonly property bool hasFullscreenOnNormalWs: monitor?.activeWorkspace?.toplevels.values.some(t => t.lastIpcObject.fullscreen > 1) ?? false
    readonly property bool hasFullscreen: {
        if (hasSpecialWorkspace) {
            const specialName = monitor?.lastIpcObject.specialWorkspace?.name;
            if (!specialName)
                return false;
            const specialWs = Hypr.workspaces.values.find(ws => ws.name === specialName);
            return specialWs?.toplevels.values.some(t => t.lastIpcObject.fullscreen > 1) ?? false;
        }
        return hasFullscreenOnNormalWs;
    }

    property real fsTransitionProg: hasFullscreen ? 1 : 0
    readonly property real sdfBorderOffset: 2 * fsTransitionProg // SDFs joins are not exact, so offset by 2px to ensure nothing shows
    readonly property real borderThickness: contentItem.Config.border.thickness * (1 - fsTransitionProg)
    // The Nexus corner-rounding scale applies to the shell's own surface too,
    // not just the token radii used by its contents. This drives the outer
    // screen corners and every notch cut into the taskbar band.
    readonly property real borderRounding: contentItem.Config.border.rounding * contentItem.Tokens.rounding.scale * (1 - fsTransitionProg)
    readonly property real shadowOpacity: 0.7 * (1 - fsTransitionProg)
    readonly property real borderLayoutThickness: hasFullscreen ? 0 : contentItem.Config.border.thickness

    property color surfaceColour: Colours.tPalette.m3surface

    readonly property int dragMaskPadding: {
        if (focusGrab.active || panels.popouts.isDetached)
            return 0;

        if (monitor?.lastIpcObject.specialWorkspace?.name || monitor?.activeWorkspace?.lastIpcObject.windows > 0)
            return 0;

        const thresholds = [];
        for (const panel of ["dashboard", "launcher"])
            if (contentItem.Config[panel].enabled)
                thresholds.push(contentItem.Config[panel].dragThreshold);
        return Math.max(20, ...thresholds);
    }

    onHasFullscreenChanged: {
        if (!monitor)
            return;
        screenState.launcher = false;
        screenState.session = false;
        screenState.dashboard = false;
        screenState.ai = false;
        screenState.leftSidebar = false;
        screenState.emoji = false;
        screenState.clipboard = false;
        screenState.notifShade = false;
        panels.popouts.close();
    }

    name: "drawers"
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: (fsTransitionProg > 0 && contentItem.Config.general.showOverFullscreen) || (hasSpecialWorkspace && hasFullscreenOnNormalWs) ? WlrLayer.Overlay : WlrLayer.Top
    // OnDemand lets the dashboard's notes field take focus on click without
    // stealing it when the dashboard is merely hovered open.
    WlrLayershell.keyboardFocus: screenState.launcher || screenState.session || screenState.dashboard || screenState.ai || screenState.leftSidebar || screenState.emoji || screenState.clipboard ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    mask: hasFullscreen ? emptyRegion : regions

    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true

    Behavior on fsTransitionProg {
        Anim { type: Anim.DefaultEffects }
    }

    Behavior on surfaceColour {
        CAnim {}
    }

    Region {
        id: emptyRegion

        x: panels.notifications.x + panels.x
        y: panels.notifications.y + panels.y
        width: panels.notifications.width
        height: panels.notifications.height

        Region {
            x: Config.osd.position === "center-bottom" ? panels.osdWrapper.x + panels.x : root.width - width
            y: Config.osd.position === "center-bottom" ? root.height - height : panels.osdWrapper.y + panels.y
            width: Config.osd.position === "center-bottom" ? panels.osdWrapper.width : panels.osdWrapper.width * (1 - panels.osd.offsetScale) + root.borderThickness
            height: Config.osd.position === "center-bottom" ? panels.osdWrapper.height + root.borderThickness : panels.osd.height
        }
    }

    InputRegions {
        id: regions

        bar: bar
        panels: panels
        win: root
    }

    HyprlandFocusGrab {
        id: focusGrab

        active: {
            // There is nothing to grab before Hyprland has a monitor (or in a
            // compositor-disconnected preview/test surface).
            if (!root.monitor || !Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE"))
                return false;
            const s = root.screenState;
            const conf = root.contentItem.Config;
            if ((s.launcher && conf.launcher.enabled) || (s.session && conf.session.enabled) || s.ai || s.leftSidebar || s.emoji || s.clipboard)
                return true;
            if (s.dashboard && conf.dashboard.enabled && (!conf.dashboard.showOnHover || panels.dashboard.notesActive))
                return true;
            if (panels.popouts.currentName.startsWith("traymenu") && (panels.popouts.current as StackView)?.depth > 1)
                return true;
            return false;
        }
        windows: [root]
        onCleared: {
            root.screenState.launcher = false;
            root.screenState.session = false;
            root.screenState.dashboard = false;
            root.screenState.ai = false;
            root.screenState.leftSidebar = false;
            root.screenState.emoji = false;
            root.screenState.clipboard = false;
            root.screenState.notifShade = false;
            panels.popouts.hasCurrent = false;
            bar.closeTray();
        }
    }

    StyledRect {
        anchors.fill: parent
        // Hover popouts stay undimmed; only session and detached panels need a scrim.
        opacity: (root.screenState.session && Config.session.enabled) || root.screenState.emoji || root.screenState.clipboard || panels.popouts.detachedMode !== "" ? 0.5 : 0
        color: Colours.palette.m3scrim

        Behavior on opacity {
            Anim {
                type: Anim.SlowEffects
            }
        }
    }

    Item {
        anchors.fill: parent
        opacity: root.surfaceColour.a
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            blurMax: 15
            shadowColor: Qt.alpha(Colours.palette.m3shadow, Math.max(0, root.shadowOpacity))
        }

        BlobGroup {
            id: blobGroup

            color: root.surfaceColour
            // The Nexus corner-rounding scale must reach the liquid blend too,
            // otherwise the notch tops (blended against the shell edge) keep a
            // fixed fillet while the notch bottoms follow the setting.
            smoothing: root.contentItem.Config.border.smoothing * root.contentItem.Tokens.rounding.scale
        }

        BlobInvertedRect {
            objectName: "taskbarShellBorder"
            anchors.fill: parent
            anchors.margins: -50 // Make border thicker to smooth out bulge from closed drawers
            group: blobGroup
            radius: root.borderRounding
            borderLeft: (bar.notched ? root.borderThickness : panels.x) - anchors.margins - root.sdfBorderOffset
            borderRight: root.borderThickness - anchors.margins - root.sdfBorderOffset
            borderTop: (bar.notched ? root.borderThickness : panels.y) - anchors.margins - root.sdfBorderOffset
            borderBottom: root.borderThickness - anchors.margins - root.sdfBorderOffset
        }

        Repeater {
            model: 3

            BlobRect {
                id: notchShape

                required property int index
                readonly property rect bounds: bar.notchRects[index] ?? Qt.rect(0, 0, 0, 0)

                objectName: ["taskbarNotchStart", "taskbarNotchClock", "taskbarNotchStatus"][index]
                group: blobGroup
                // Extend behind the outer border to keep the notch attached and
                // its outer edge flat, with rounded corners facing the desktop.
                x: bar.horizontal ? bounds.x : -root.borderRounding
                y: bar.horizontal ? -root.borderRounding : bounds.y
                width: bounds.width > 0 ? bounds.width + (bar.horizontal ? 0 : root.borderRounding) : 0
                height: bounds.height > 0 ? bounds.height + (bar.horizontal ? root.borderRounding : 0) : 0
                radius: root.borderRounding

                // Taper the desktop-facing end when the installed Blobs plugin
                // exposes the native `taper` property. Guarding the bindings keeps
                // older plugins (and a live shell before its native rebuild) on
                // the original straight-sided notch instead of failing to load.
                Binding {
                    target: notchShape
                    property: "taper"
                    value: Taskbar.notchTaperSlope * (bar.horizontal ? bounds.height : bounds.width)
                    when: "taper" in notchShape
                }

                Binding {
                    target: notchShape
                    property: "taperStart"
                    value: root.borderRounding
                    when: "taper" in notchShape
                }

                Binding {
                    target: notchShape
                    property: "taperAlongX"
                    value: !bar.horizontal
                    when: "taper" in notchShape
                }
            }
        }

        PanelBg {
            id: dashBg

            panel: panels.dashboard
            // The shared edge is the island surface, so its rounding must follow
            // the dashboard's pill-to-card morph instead of staying fixed.
            radius: panel.surfaceRadius
            // Let the shared liquid edge soften during the morph, then settle
            // back to the original shape once fully open/closed.
            deformAmount: 0.1 + Math.sin(panel.visualProgress * Math.PI) * 0.14
            // Notched bars have no full-width surface, and a top unified bar
            // yields its centre to the open dashboard. In both cases continue
            // the dashboard's own surface behind the shell's top edge instead
            // of leaving an empty bar-height strip above it.
            y: bar.notched || bar.horizontal ? -root.borderRounding : panel.y + panels.y
            implicitWidth: panel.visible ? panel.width : 0
            implicitHeight: {
                if (!panel.visible)
                    return 0;
                if (!bar.notched && !bar.horizontal)
                    return panel.height;
                let bottom = panel.y + panels.y + panel.height;
                // A unified top bar is the inverted frame itself. While a panel
                // is in flight in either direction its unbridged bottom sits
                // inside the bar band (early growth on open, the lift out on
                // close), and the frame's inner wall sinks to follow that
                // bottom, erasing the bar behind the clock and leaving an
                // empty notch pocket until the surface passes the wall or the
                // panel is destroyed — the flash a fast hover on/off exposes.
                // Hold the bridge at the bar's inner wall at all times so the
                // bar never yields its centre to a surface that has not
                // arrived yet or has already left. The extra area is the same
                // colour as the bar, so it is invisible.
                if (bar.horizontal && !bar.notched)
                    bottom = Math.max(bottom, panels.y);
                return bottom > 0 ? bottom - y : 0;
            }
        }

        PanelBg {
            objectName: "mediaIslandBackground"
            panel: panels.mediaIsland
            // Match the dashboard's pill-to-card surface: the shared edge must
            // use the same live radius and soften only while the spring morphs.
            radius: panel.surfaceRadius
            deformAmount: 0.1 + Math.sin(panel.visualProgress * Math.PI) * 0.14
            // The same BlobGroup, tint, glass mask and top-edge bridge as dashBg.
            // Any top bar lifts the island into the bar band, so bridge the
            // surface all the way to the screen edge instead of starting below it.
            y: bar.notched || bar.horizontal ? -root.borderRounding : panel.y + panels.y
            implicitWidth: panel.visible ? panel.width : 0
            implicitHeight: {
                if (!panel.visible)
                    return 0;
                if (!bar.notched && !bar.horizontal)
                    return panel.height;
                let bottom = panel.y + panels.y + panel.height;
                // Same all-directions bridge as dashBg: a unified bar must not
                // sink its centre away behind the returning clock while the
                // island is still growing into or lifting out of the band.
                if (bar.horizontal && !bar.notched)
                    bottom = Math.max(bottom, panels.y);
                return bottom > 0 ? bottom - y : 0;
            }
        }

        PanelBg {
            id: launcherBg

            panel: panels.launcher
            // Match the dashboard's pill-to-card surface: the shared edge uses
            // the live morph radius and softens only while the spring runs.
            radius: panel.surfaceRadius
            deformAmount: 0.1 + Math.sin(panel.visualProgress * Math.PI) * 0.14
        }

        PanelBg {
            objectName: "sidebarBackground"
            panel: panels.sidebar
            radius: panel.surfaceRadius
            // This surface is pinned to the screen edges. Velocity deformation
            // compresses it vertically during the horizontal width reveal,
            // lifting its bottom edge and exposing a gap at the bottom.
            deformAmount: 0
            // Join the same liquid shell surface all the way to the top edge,
            // including the taskbar inset and any clearance for attached popouts.
            // Follow the panel horizontally so the bridge slides away with it.
            y: -root.borderRounding
            implicitWidth: panel.visible ? panel.width : 0
            implicitHeight: panel.visible ? Math.max(0, panel.y + panels.y + panel.height - y) : 0
        }

        PanelBg {
            objectName: "leftSidebarBackground"
            panel: panels.leftSidebar
            radius: panel.surfaceRadius
            // Same as the right sidebar: keep the edge-pinned surface stable
            // vertically while its width reveals horizontally.
            deformAmount: 0
            y: -root.borderRounding
            implicitWidth: panel.visible ? panel.width : 0
            implicitHeight: panel.visible ? Math.max(0, panel.y + panels.y + panel.height - y) : 0
        }

        PanelBg {
            id: sessionBg

            panel: panels.sessionWrapper
            deformAmount: 0.2
            // Follow the menu's animated card so the liquid surface is born at
            // the bottom centre and expands with it, rather than sitting at the
            // final slot. Its destination is a floating, centered card.
            x: panels.sessionWrapper.x + panels.session.x + panels.x
            y: panels.sessionWrapper.y + panels.session.y + panels.y
            opacity: panels.session.reveal
            implicitWidth: panel.visible ? panels.session.width : 0
            implicitHeight: panel.visible ? panels.session.height : 0
        }

        PanelBg {
            id: osdBg

            panel: panels.osdWrapper
            deformAmount: 0.25
        }

        PanelBg {
            id: notifsBg
            objectName: "notificationBannerBackground"

            panel: panels.notifications
            // Continue the shared liquid surface up to the shell edge, just as
            // the sidebar does, even when a popout pushes the toast downward.
            y: -root.borderRounding
            // The taskbar shade hides banners without deleting their popup
            // state. Fade their separate surface out with the cards instead of
            // leaving a ghost panel behind the shade's own blob mid-transition.
            opacity: panels.notifications.surfaceOpacity
            implicitWidth: panels.notifications.visible ? panels.notifications.width : 0
            implicitHeight: panel.visible ? Math.max(0, panel.y + panels.y + panel.height - y) : 0
        }

        PanelBg {
            id: popoutBg

            // Every attached popout bridges to the screen edge, on both notched
            // and unified bars. A partial overlap into the bar leaves the top
            // corners of wide menus (network, audio) unjoined; carrying the
            // surface all the way to the edge connects their whole width.
            readonly property bool shellAttached: !panels.popouts.isDetached
            // Status menus grow out of the top/right corner of the shell: carry
            // their surface all the way to the right frame as well as the top,
            // so the whole right edge is joined instead of only the top one.
            // The clock and tray menus keep their own centred surface.
            readonly property bool rightAttached: bar.horizontal && !panels.popouts.isDetached
                && panels.popouts.currentName !== "clock"
                && !panels.popouts.currentName.startsWith("traymenu")
            readonly property real contentX: panels.x + panels.popoutsWrapper.x + panels.popouts.x
            readonly property real contentY: panels.y + panels.popoutsWrapper.y + panels.popouts.y
            // Overlap the bar edge so movement deformation cannot detach the popout.
            property real extraSize: panels.popouts.isDetached ? 0 : 0.2

            panel: panels.popoutsWrapper
            deformAmount: panels.popouts.isDetached ? 0.05 : panels.popouts.hasCurrent ? 0.15 : 0.1
            x: shellAttached && !bar.horizontal ? -root.borderRounding : contentX - (bar.horizontal ? 0 : panels.popouts.width * extraSize)
            y: shellAttached && bar.horizontal ? -root.borderRounding : contentY - (bar.horizontal ? panels.popouts.height * extraSize : 0)
            implicitWidth: {
                if (!panel.visible)
                    return 0;
                // Extend behind the right border's rounding so the shade is
                // one continuous shell surface, not a rounded floating card.
                if (rightAttached)
                    return Math.max(0, root.width + root.borderRounding - x);
                if (!shellAttached)
                    return panels.popouts.width * (1 + (bar.horizontal ? 0 : extraSize));
                const right = contentX + panels.popouts.width;
                return bar.horizontal ? panels.popouts.width : right > 0 ? right - x : 0;
            }
            implicitHeight: {
                if (!panel.visible)
                    return 0;
                if (!shellAttached)
                    return panels.popouts.height * (1 + (bar.horizontal ? extraSize : 0));
                const bottom = contentY + panels.popouts.height;
                return bar.horizontal ? (bottom > 0 ? bottom - y : 0) : panels.popouts.height;
            }

            Behavior on extraSize {
                Anim { type: Anim.DefaultEffects }
            }
        }
    }

    PanelInteractions {
        id: interactions

        screen: root.screen
        popouts: panels.popouts
        screenState: root.screenState
        panels: panels
        bar: bar
        borderThickness: root.borderLayoutThickness
        fullscreen: root.hasFullscreen

        PanelLayout {
            id: panels
            fullscreen: root.hasFullscreen

            screen: root.screen
            screenState: root.screenState
            bar: bar
            borderThickness: root.borderThickness

            dashboard.transform: Matrix4x4 {
                matrix: dashBg.deformMatrix
            }
            launcher.transform: Matrix4x4 {
                matrix: launcherBg.deformMatrix
            }
            session.transform: Matrix4x4 {
                matrix: sessionBg.deformMatrix
            }
            osd.transform: Matrix4x4 {
                matrix: osdBg.deformMatrix
            }
            notifications.transform: Matrix4x4 {
                matrix: notifsBg.deformMatrix
            }
            popouts.transform: Matrix4x4 {
                matrix: popoutBg.deformMatrix
            }
        }

        TaskbarWrapper {
            id: bar

            anchors.top: parent.top
            anchors.left: parent.left

            screen: root.screen
            screenState: root.screenState
            popouts: panels.popouts

            fullscreen: root.hasFullscreen
        }

        // Hover-only target above the bar, so it still works when the bar handles pointer input.
        Item {
            id: overviewCorner

            anchors.top: parent.top
            anchors.left: parent.left
            width: HotCorner.width
            height: HotCorner.width
            visible: HotCorner.enabled && !root.hasFullscreen

            HoverHandler {
                id: overviewHover

                onHoveredChanged: {
                    if (hovered)
                        overviewTimer.start();
                    else
                        overviewTimer.stop();
                }
            }

            Timer {
                id: overviewTimer

                interval: HotCorner.interval
                onTriggered: {
                    if (HotCorner.enabled && !root.hasFullscreen && overviewHover.hovered)
                        Hypr.dispatch('hl.plugin.scrolloverview.overview("toggle all")');
                }
            }
        }
    }

    ShellState.ComponentRef {
        screen: root.screen
        slot: "rootWindow"
        component: root
    }

    ShellState.ComponentRef {
        screen: root.screen
        slot: "interactionWrapper"
        component: interactions
    }

    ShellState.ComponentRef {
        screen: root.screen
        slot: "bar"
        component: bar
    }

    ShellState.ComponentRef {
        screen: root.screen
        slot: "panels"
        component: panels
    }

    component PanelBg: BlobRect {
        required property Item panel
        property real deformAmount: 0.15

        group: blobGroup
        x: panel.x + panels.x
        y: panel.y + panels.y
        implicitWidth: panel.width
        implicitHeight: panel.height
        radius: Tokens.rounding.extraLarge
        deformScale: (deformAmount * Config.appearance.deformScale) / 10000
    }
}
