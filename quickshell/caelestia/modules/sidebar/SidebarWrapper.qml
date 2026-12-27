pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services
import qs.modules.settings

Item {
    id: root
    required property ScreenState screenState
    property string side: "right"
    readonly property bool onLeft: side === "left"
    readonly property var sideLayout: SidebarConfig.layoutFor(side)
    readonly property var moduleIds: SidebarConfig.modulesFor(side)
    // Keep the old panel/chat aliases available to runtime integrations.
    property var chatState: null
    property string selectedModule: SidebarConfig.defaultFor(side)
    readonly property bool shouldBeActive: (onLeft ? screenState.leftSidebar : screenState.ai) && sideLayout.enabled
    function close(): void {
        if (onLeft) screenState.leftSidebar = false;
        else screenState.ai = false;
    }
    function syncSelection(): void {
        if (!moduleIds.includes(selectedModule)) selectedModule = SidebarConfig.defaultFor(side);
    }

    // Magnetic highlight for the module tabs: hover wins while the pointer is
    // over a tab, otherwise it rests on the selected module.
    property string hoveredModule: ""
    readonly property string activeTab: root.hoveredModule || root.selectedModule
    property real tabTargetX: 0
    property real tabTargetY: 0
    property real tabTargetW: 0
    property real tabTargetH: 0

    function syncTabHighlight(): void {
        const tab = moduleTabs.children.find(child => child.objectName === "sidebarTab_" + root.activeTab);
        if (!tab)
            return;
        root.tabTargetX = tab.x;
        root.tabTargetY = tab.y;
        root.tabTargetW = tab.width;
        root.tabTargetH = tab.height;
    }

    onActiveTabChanged: Qt.callLater(root.syncTabHighlight)
    onShouldBeActiveChanged: {
        if (!shouldBeActive)
            hoveredModule = "";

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
    }

    component MagneticSpring: SpringAnim {
        role: SpringAnim.Snap
        epsilon: 0.001
    }

    property real topClearance: 0
    property real hideInset: 0
    property real preferredHeight: sideLayout.fullHeight && parent ? parent.height : sideLayout.panelHeight

    readonly property real fullWidth: Math.min(sideLayout.panelWidth, parent ? parent.width : sideLayout.panelWidth)
    readonly property real maxSurfaceRadius: 44 * Tokens.rounding.scale
    readonly property real surfaceRadius: Math.min(implicitHeight / 2, maxSurfaceRadius)

    // One reversible spring is the only animated timeline, matching the
    // dashboard and launcher. The panel grows from its screen-edge anchor with
    // no collapsed notch, and close drops it slightly off the edge.
    property bool revealTarget: shouldBeActive
    property real revealProgress: revealTarget ? 1 : 0
    readonly property real sizeProgress: Math.max(0, revealProgress)
    readonly property real visualProgress: Math.min(1, sizeProgress)
    readonly property real reveal: visualProgress
    // Compatibility for the hover/input helpers that collapse sliding panels
    // via offsetScale: once visible the live morph width is authoritative,
    // and when fully hidden the input region falls back to the edge strip.
    readonly property real offsetScale: visible ? 0 : 1

    Behavior on revealProgress {
        enabled: GlobalConfig.appearance.anim.durations.scale > 0

        SpringAnim {
            id: surfaceSpring

            role: SpringAnim.Reveal
            epsilon: 0.002
        }
    }

    // Content is staged from the same spring, never animated on its own.
    // Nested elements take delayed slices of the reveal stage.
    property real contentStart: shouldBeActive ? 0.3 : 0.25
    readonly property real contentStage: Math.min(
        1,
        Math.max(0, (revealProgress - contentStart) / Math.max(0.001, 1 - contentStart)))
    readonly property real staggerSpan: 0.6
    function nestedStage(order: int, steps: int): real {
        const last = Math.max(1, steps);
        const delay = Math.min(Math.max(order, 0), last) / last * staggerSpan;
        return Math.min(1, Math.max(0, (root.contentStage - delay) / (1 - staggerSpan)));
    }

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

    // Keep implicitWidth at the target width for layout clearances; width is
    // the animated visual extent clipped against the screen edge.
    implicitWidth: fullWidth
    width: fullWidth * sizeProgress
    // Height is applied immediately so the panel's background edge never lags
    // or leaks behind the animated width reveal.
    implicitHeight: Math.min(preferredHeight, parent ? Math.max(0, parent.height - topClearance) : preferredHeight)
    height: implicitHeight
    anchors.rightMargin: onLeft ? 0 : pullHint
    anchors.leftMargin: onLeft ? pullHint : 0
    visible: shouldBeActive || revealProgress > 0.001 || contentStage > 0.001
    clip: true
    focus: shouldBeActive && !moduleIds.length
    Keys.onEscapePressed: root.close()

    Connections {
        target: root.sideLayout
        function onEnabledChanged(): void { if (!root.sideLayout.enabled) root.close(); }
    }
    Connections {
        target: SidebarConfig
        function onEnabledModulesChanged(): void { root.syncSelection(); }
        function onLeftModulesChanged(): void { root.syncSelection(); }
        function onDefaultModuleChanged(): void { if (!root.onLeft) root.selectedModule = SidebarConfig.defaultModule; }
        function onLeftDefaultModuleChanged(): void { if (root.onLeft) root.selectedModule = SidebarConfig.leftDefaultModule; }
    }

    // Height stays immediate: animating preferredHeight made the panel's
    // background edge visibly lag/leak during the width reveal.
    SidebarModules {
        id: moduleRegistry
        screenState: root.screenState
        selectedModule: root.selectedModule
        active: root.shouldBeActive
        onCloseRequested: root.close()
    }

    Item {
        id: curtain

        objectName: "sidebarCurtain"
        anchors.top: parent.top
        anchors.left: root.onLeft ? parent.left : undefined
        anchors.right: root.onLeft ? undefined : parent.right
        // Full-sized content is clipped by the morphing surface rather than
        // being squeezed while the panel grows from its screen edge.
        width: root.fullWidth
        height: root.height

        opacity: root.contentStage
        // Scale only along the reveal axis so the content never changes height
        // (a uniform scale exposed background at the top/bottom while opening).
        transform: Scale {
            origin.x: root.onLeft ? 0 : curtain.width
            origin.y: curtain.height / 2
            xScale: 0.94 + 0.06 * root.contentStage
            yScale: 1
        }

        // Soft focus pull while the panel is in flight, matching the dashboard.
        readonly property real contentBlur: Math.sin(Math.PI * root.contentStage) * 0.3
        readonly property bool canBlur: GraphicsInfo.api !== GraphicsInfo.Software
        layer.enabled: contentBlur > 0.01 && canBlur && !GameMode.enabled
        layer.effect: MultiEffect {
            blurEnabled: true
            blur: curtain.contentBlur
            blurMax: 20
            blurMultiplier: 1
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            Flickable {
                visible: root.moduleIds.length > 1
                opacity: root.nestedStage(0, 1)
                transform: Translate {
                    x: (1 - root.nestedStage(0, 1)) * 8 * (root.onLeft ? 1 : -1)
                }
                Layout.fillWidth: true
                Layout.preferredHeight: moduleTabs.implicitHeight
                Layout.leftMargin: SidebarStyle.padding
                Layout.rightMargin: SidebarStyle.padding
                Layout.topMargin: SidebarStyle.padding
                Layout.bottomMargin: 0
                contentWidth: moduleTabs.implicitWidth
                contentHeight: moduleTabs.implicitHeight
                flickableDirection: Flickable.HorizontalFlick
                boundsBehavior: Flickable.StopAtBounds
                clip: true

                Item {
                    implicitWidth: moduleTabs.implicitWidth
                    implicitHeight: moduleTabs.implicitHeight

                    // One moving pill instead of a background appearing on each
                    // tab. The buttons stay transparent so the highlight is the
                    // only Tonal surface in the row.
                    StyledRect {
                        id: tabHighlight
                        objectName: "sidebarTabHighlight"
                        x: root.tabTargetX
                        y: root.tabTargetY
                        width: root.tabTargetW
                        height: root.tabTargetH
                        radius: Tokens.rounding.medium
                        color: Colours.palette.m3secondaryContainer
                        opacity: root.tabTargetW > 0 ? 1 : 0

                        Behavior on x { MagneticSpring {} }
                        Behavior on y { MagneticSpring {} }
                        Behavior on width { MagneticSpring {} }
                        Behavior on height { MagneticSpring {} }
                        Behavior on opacity {
                            Anim { type: Anim.FastEffects }
                        }
                    }

                    Row {
                        id: moduleTabs
                        spacing: SidebarStyle.smallGap
                        Repeater {
                            model: root.moduleIds
                            onItemAdded: root.syncTabHighlight()
                            delegate: TextButton {
                                required property string modelData
                                objectName: "sidebarTab_" + modelData
                                text: SidebarConfig.moduleName(modelData)
                                type: TextButton.Text
                                onHoveredChanged: {
                                    if (hovered && root.shouldBeActive) {
                                        root.hoveredModule = modelData;
                                        root.selectedModule = modelData;
                                    } else if (!hovered && root.hoveredModule === modelData)
                                        root.hoveredModule = "";
                                }
                                onClicked: root.selectedModule = modelData
                            }
                        }
                    }
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                opacity: root.nestedStage(1, 1)
                transform: Translate {
                    x: (1 - root.nestedStage(1, 1)) * 8 * (root.onLeft ? 1 : -1)
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    width: Math.max(0, parent.width - SidebarStyle.padding * 2)
                    visible: !root.moduleIds.length
                    spacing: SidebarStyle.gap
                    StyledText {
                        Layout.fillWidth: true
                        text: qsTr("Choose modules for this sidebar in Nexus.")
                        wrapMode: Text.WordWrap
                        horizontalAlignment: Text.AlignHCenter
                        font: Tokens.font.body.medium
                    }
                    TextButton {
                        Layout.alignment: Qt.AlignHCenter
                        text: qsTr("Configure sidebar")
                        onClicked: { root.close(); SettingsWindows.openSidebarSettings(); }
                    }
                }

                // Ordinary views exist only while visible (including the outgoing
                // fade). Keep AI's lightweight state owner, not its chat UI, alive
                // so closing/switching never discards conversations or live replies.
                Repeater {
                    id: moduleLoaders
                    model: SidebarConfig.modules
                    onItemAdded: (index, loader) => {
                        if (loader.modelData.id === "ai")
                            root.chatState = Qt.binding(() => loader.item?.chatState ?? null);
                    }
                    onItemRemoved: (index, loader) => {
                        if (loader.modelData.id === "ai") root.chatState = null;
                    }
                    delegate: Loader {
                        id: moduleLoader
                        required property var modelData
                        objectName: "sidebarModuleLoader_" + modelData.id
                        readonly property bool current: root.selectedModule === modelData.id
                        property real transitionProgress: current ? 1 : 0
                        anchors.fill: parent
                        active: root.moduleIds.includes(modelData.id)
                            && (modelData.id === "ai" || (root.visible && transitionProgress > 0))
                        visible: transitionProgress > 0
                        enabled: current
                        opacity: transitionProgress
                        z: current ? 1 : 0
                        transform: Translate { y: (1 - moduleLoader.transitionProgress) * 10 }
                        sourceComponent: moduleRegistry.componentFor(modelData.id)

                        Behavior on transitionProgress {
                            Anim {
                                duration: Tokens.anim.durations.expressiveFastEffects
                                easing.type: Easing.InOutCubic
                            }
                        }
                    }
                }
            }
        }
    }
}
