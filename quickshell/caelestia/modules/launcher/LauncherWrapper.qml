pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Caelestia
import Caelestia.Config
import qs.components
import qs.components.effects
import qs.services
import qs.modules.launcher.services

Item {
    id: root

    required property ShellScreen screen
    required property ScreenState screenState
    required property var panels

    readonly property bool shouldBeActive: screenState.launcher && Config.launcher.enabled

    readonly property real maxHeight: {
        let max = screen.height - Config.border.thickness * 2 + Tokens.padding.extraLarge;
        if (screenState.dashboard)
            max -= panels.dashboard.nonAnimHeight;
        return max;
    }

    // Same reveal language as the dashboard, anchored to the bottom edge but
    // growing full-width from the edge so there is no collapsed pill/notch.
    readonly property real maxSurfaceRadius: 44 * Tokens.rounding.scale
    readonly property real surfaceRadius: Math.min(implicitHeight / 2, maxSurfaceRadius)

    // One reversible spring is the only animated timeline. The target is kept
    // separate so direction-specific tuning can be applied before the spring
    // is retargeted; changing a SpringAnimation's tuning in the same binding
    // update as its target makes the first close frame snap.
    property bool revealTarget: shouldBeActive
    property real revealProgress: revealTarget ? 1 : 0
    readonly property real sizeProgress: Math.max(0, revealProgress)
    readonly property real visualProgress: Math.min(1, sizeProgress)
    readonly property real reveal: visualProgress

    Behavior on revealProgress {
        // Respect the global "animation duration" setting: at 0 the sheet
        // should open and close instantly instead of springing.
        enabled: GlobalConfig.appearance.anim.durations.scale > 0

        SpringAnim {
            id: surfaceSpring

            role: SpringAnim.Reveal
            epsilon: 0.002
        }
    }

    // Content is not animated separately. Its stage is a directional remap of
    // the same progress value: content starts almost immediately on open so
    // searching feels instant, while close still clears content first before
    // the surface collapses. A reversal keeps the current remap so content
    // never jumps while the surface keeps velocity.
    property real contentStart: shouldBeActive ? 0.3 : 0.25
    readonly property real contentStage: Math.min(
        1,
        Math.max(0, (revealProgress - contentStart) / Math.max(0.001, 1 - contentStart)))

    // Closing drops the surface by a small margin, so the collapsed edge
    // leaves the viewport instead of hanging around. It is derived from the
    // same spring, never animated on its own, and the anchor keeps it
    // continuous when the spring reverses.
    readonly property real closeLiftAmount: 38
    property real liftAnchorProgress: visualProgress
    property real liftAnchorValue: 0
    readonly property real pullHint: {
        const p = visualProgress;
        if (!revealTarget && p <= 0.001)
            return 0;
        const anchor = liftAnchorProgress;
        if (revealTarget) {
            const span = Math.max(0.001, 1 - anchor);
            const u = Math.min(1, Math.max(0, (p - anchor) / span));
            return liftAnchorValue * (1 - u);
        }
        const span = Math.max(0.001, anchor);
        const u = Math.min(1, Math.max(0, (anchor - p) / span));
        const eased = u * u * u * (u * (u * 6 - 15) + 10);
        const hint = liftAnchorValue * (1 - u) - closeLiftAmount * eased;
        return Math.max(-closeLiftAmount, Math.min(0, hint));
    }

    onShouldBeActiveChanged: {
        const stage = root.contentStage;
        const hint = root.pullHint;
        const hintProgress = root.visualProgress;
        const nearClosed = hintProgress <= 0.001 && stage <= 0.001;
        const nearOpen = hintProgress >= 0.999 && stage >= 0.999;
        const settled = nearClosed || nearOpen;

        surfaceSpring.role = shouldBeActive ? SpringAnim.Reveal : SpringAnim.Dismiss;

        if (settled) {
            root.contentStart = shouldBeActive ? 0.3 : 0.25;
            root.liftAnchorValue = 0;
        } else {
            if (stage > 0.02 && stage < 0.98)
                root.contentStart = (root.revealProgress - stage) / (1 - stage);
            root.liftAnchorValue = hint;
        }
        root.liftAnchorProgress = hintProgress;

        root.revealTarget = shouldBeActive;
    }

    Component.onCompleted: {
        surfaceSpring.role = shouldBeActive ? SpringAnim.Reveal : SpringAnim.Dismiss;
        root.contentStart = shouldBeActive ? 0.3 : 0.25;
        root.liftAnchorProgress = root.visualProgress;
        root.liftAnchorValue = 0;
        Qt.callLater(() => Apps) // Load apps on init
    }

    readonly property real naturalWidth: content.implicitWidth || 630
    readonly property real naturalHeight: content.implicitHeight
    readonly property real fullWidth: naturalWidth
    readonly property real fullHeight: naturalHeight

    // Compatibility for the hover/input helpers that collapse sliding panels
    // via offsetScale: once visible the live morph height is authoritative,
    // and when fully hidden the input region falls back to the edge strip.
    readonly property real offsetScale: visible ? 0 : 1

    anchors.bottomMargin: pullHint
    implicitWidth: fullWidth
    implicitHeight: fullHeight * sizeProgress
    visible: shouldBeActive || revealProgress > 0.001 || contentStage > 0.001
    clip: true

    InsetGloss {
        objectName: "launcherGloss"
        anchors.fill: parent
        radius: root.surfaceRadius
        z: 1 // Keep the sheen above app rows/search backgrounds, without taking input.
        // The launcher joins the bottom shell edge, opposite to the dashboard.
        rotation: 180
    }

    Item {
        id: curtain

        objectName: "launcherCurtain"
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        // Full-sized content is clipped by the morphing sheet instead of being
        // squeezed; only the staged transform scales it during the reveal.
        width: root.fullWidth
        height: root.fullHeight
        transformOrigin: Item.Bottom

        opacity: root.contentStage
        scale: 0.94 + 0.06 * root.contentStage

        // Soft focus pull while the sheet is in flight, matching the dashboard.
        // The layer only exists during the transition, so the open launcher is
        // rendered at full sharpness and costs nothing when idle.
        readonly property real contentBlur: Math.sin(Math.PI * root.contentStage) * 0.3
        // MultiEffect's blur is CPU-bound when the shell is rendered in
        // software, where a transition-wide blur would stutter; only spend it
        // on GPU backends.
        readonly property bool canBlur: GraphicsInfo.api !== GraphicsInfo.Software
        layer.enabled: contentBlur > 0.01 && canBlur && !GameMode.enabled
        layer.effect: MultiEffect {
            blurEnabled: true
            blur: curtain.contentBlur
            blurMax: 20
            blurMultiplier: 1
        }

        Loader {
            id: content

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            width: root.fullWidth

            active: root.shouldBeActive || root.visible

            sourceComponent: LauncherContent {
                screenState: root.screenState
                panels: root.panels
                maxHeight: root.maxHeight
                revealStage: root.contentStage
            }
        }
    }
}
