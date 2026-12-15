pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtTest as QtTest
import Quickshell
import Quickshell.Wayland
import Caelestia
import Caelestia.Config
import qs.components
import qs.services
import qs.modules.taskbar
import qs.modules.taskbar.popouts as BarPopouts
import qs.modules.settings
import qs.modules.settings.pages.panels
import qs.modules.desktop
import qs.modules.lockscreen as Lock
import qs.modules as Modules
import qs.modules.sidebar.modules.ai as Ai

// Transparent, input-free test surface. integration.py isolates all settings
// and removes the Hyprland IPC connection, so the desktop is left unchanged.
ShellRoot {
    id: root

    settings.watchFiles: false

    property int step
    property int mediaWaitTicks
    property real dashOpenHeight: 0
    property var dashMorphSamples: []
    property real dashMorphStarted: 0
    property string dashMorphPhase: ""
    property var islandMorphSamples: []
    property real islandMorphStarted: 0
    property string islandMorphPhase: ""
    property real islandCloseStarted: 0
    property var aiRequests: []
    property var aiMemoryState
    Component {
        id: aiMemoryFixture
        Ai.AiChatState { screenName: "memory-fixture"; connectionEnabled: false }
    }
    readonly property QtObject phoneFixture: QtObject {
        property var devices: [{ id: "phone-one", name: "Test phone" }, { id: "phone-two", name: "Second phone" }]
        property string selectedId: "phone-one"
        readonly property var selectedDevice: devices.find(device => device.id === selectedId) ?? null
        property bool connected: true
        property int battery: 76
        property var plugins: []
        property string lastResult: ""
        property string actionError: ""
        property var lastArgs: []
        property int browseCount: 0
        function action(args: var): void { lastArgs = args; lastResult = "Test action sent"; }
        function browse(): void { browseCount++; }
        function refresh(): void {}
    }
    readonly property QtObject recorderFixture: QtObject {
        property bool running: false
        property bool paused: false
        property real elapsed: 75
        property var startArgs: []
        function start(args = []): void { startArgs = args; running = true; paused = false; }
        function togglePause(): void { paused = !paused; }
        function stop(): void { running = false; paused = false; }
    }
    readonly property QtObject islandPlayer: QtObject {
        property string uniqueId: "island-fixture"
        property string trackTitle: "First track"
        property string trackArtist: "Test artist"
        property string trackArtUrl: ""
        property var metadata: ({})
        property bool isPlaying: true
        property bool canGoPrevious: true
        property bool canGoNext: true
        property bool canTogglePlaying: true
        property real length: 240
        property real position: 60
        property bool canSeek: true
        property bool positionSupported: true
        function previous(): void { trackTitle = "First track"; }
        function next(): void { trackTitle = "Second track"; }
        function togglePlaying(): void { isPlaying = !isPlaying; }
    }
    property point bannerPosition
    property NotifData sampleNotification
    readonly property var hoverCases: [
        { orientation: "top", name: "clock" },
        { orientation: "top", name: "audio" },
        { orientation: "top", name: "network" },
        { orientation: "top", name: "notifications" },
        { orientation: "left", name: "clock" },
        { orientation: "left", name: "audio" },
        { orientation: "left", name: "network" },
        { orientation: "left", name: "notifications" }
    ]
    readonly property var clockCenterCases: {
        const cases = [];
        for (const style of ["unified", "notches", "center"])
            for (const width of [1024, 1281, 1920, 2560])
                cases.push({ style, width });
        return cases;
    }
    property point hoverAnchor
    property var nexusStack
    property var tintBaseline
    property real unifiedStatusInset
    property var calendarIpc
    readonly property string calendarNote: "Calendar integration scratchpad — keep this draft"
    property int calendarWaitTicks
    property int colourWaitTicks
    property var searchNav
    property var searchNavigation
    readonly property SettingsState navigationState: SettingsState {
        screen: window.screen
    }

    Component {
        id: settingsNavigationFixture

        SettingsNavigation {
            nState: root.navigationState
        }
    }

    Component {
        id: notificationFixture

        NotifData {
            notificationId: "taskbar-shade-test"
            summary: "Notification shade test"
            body: "This notification stays in the isolated test history."
            appName: "Taskbar tests"
            hints: ({})
            expireTimeout: 60000
            popup: true
        }
    }

    function check(condition: bool, message: string): void {
        if (!condition)
            throw new Error(message);
    }

    function sampleDashboardMorph(): void {
        if (!root.dashMorphPhase || !fullSceneLoader.item)
            return;
        const scene = fullSceneLoader.item;
        const panel = scene.interactionWrapper?.panels?.dashboard;
        if (!panel)
            return;
        const curtain = root.find(panel, "dashboardCurtain");
        const contentLoader = root.find(panel, "dashboardContentLoader");
        const bg = root.findBackground(scene.contentItem, panel);
        root.dashMorphSamples.push({
            phase: root.dashMorphPhase,
            t: Date.now() - root.dashMorphStarted,
            p: panel.revealProgress,
            stage: panel.contentStage,
            start: panel.contentStart,
            lift: panel.pullHint,
            liftLimit: panel.closeLiftAmount,
            curtainY: curtain ? curtain.y : Number.NaN,
            w: panel.width,
            h: panel.height,
            expectedW: panel.pillWidth + (panel.targetWidth - panel.pillWidth) * panel.sizeProgress,
            expectedH: panel.pillHeight + (panel.targetHeight - panel.pillHeight) * panel.sizeProgress,
            fullW: panel.fullWidth,
            fullH: panel.fullHeight,
            y: panel.y,
            topInset: panel.topInset,
            bottom: panel.y + panel.height,
            screenTop: -panel.topInset,
            cx: panel.x + panel.width / 2,
            center: panel.parent ? panel.parent.width / 2 : Number.NaN,
            radius: panel.surfaceRadius,
            maxRadius: panel.maxSurfaceRadius,
            bgRadius: bg ? bg.radius : Number.NaN,
            bgY: bg ? bg.y : Number.NaN,
            bgH: bg ? bg.height : Number.NaN,
            barThickness: scene.bar.thickness,
            clip: panel.clip,
            curtainW: curtain ? curtain.width : Number.NaN,
            curtainH: curtain ? curtain.height : Number.NaN,
            curtainOpacity: curtain ? curtain.opacity : Number.NaN,
            curtainScale: curtain ? curtain.scale : Number.NaN,
            contentScale: contentLoader ? contentLoader.scale : Number.NaN,
            dashboardScale: panel.dashboardScale,
            tabStage: contentLoader?.item ? contentLoader.item.nestedStage(0, 1) : Number.NaN,
            paneStage: contentLoader?.item ? contentLoader.item.nestedStage(1, 1) : Number.NaN
        });
    }

    function sampleIslandMorph(): void {
        if (!root.islandMorphPhase || !fullSceneLoader.item)
            return;
        const scene = fullSceneLoader.item;
        const panel = scene.mediaIsland;
        if (!panel)
            return;
        const curtain = root.find(panel, "mediaIslandCurtain");
        const bg = root.findBackground(scene.contentItem, panel);
        // The close phase is started before the timeout fires, so measure its
        // timing from the first frame that actually leaves the open endpoint.
        // Samples taken before that get a large negative stamp so they cannot
        // be mistaken for the collapse when checking staged timing.
        const now = Date.now();
        if (root.islandMorphPhase === "close" && !root.islandCloseStarted && panel.revealProgress < 0.999)
            root.islandCloseStarted = now;
        root.islandMorphSamples.push({
            phase: root.islandMorphPhase,
            t: root.islandMorphPhase === "close"
                ? (root.islandCloseStarted ? now - root.islandCloseStarted : now - root.islandMorphStarted - 100000)
                : now - root.islandMorphStarted,
            p: panel.revealProgress,
            stage: panel.contentStage,
            start: panel.contentStart,
            lift: panel.pullHint,
            liftLimit: panel.closeLiftAmount,
            curtainY: curtain ? curtain.y : Number.NaN,
            w: panel.width,
            h: panel.height,
            expectedW: panel.pillWidth + (panel.targetWidth - panel.pillWidth) * panel.sizeProgress,
            expectedH: panel.pillHeight + (panel.targetHeight - panel.pillHeight) * panel.sizeProgress,
            fullW: panel.fullWidth,
            fullH: panel.expandedHeight,
            y: panel.y,
            topInset: panel.topInset,
            bottom: panel.y + panel.height,
            screenTop: -panel.topInset,
            cx: panel.x + panel.width / 2,
            center: panel.parent ? panel.parent.width / 2 : Number.NaN,
            radius: panel.surfaceRadius,
            maxRadius: panel.maxSurfaceRadius,
            bgRadius: bg ? bg.radius : Number.NaN,
            clip: panel.clip,
            curtainW: curtain ? curtain.width : Number.NaN,
            curtainH: curtain ? curtain.height : Number.NaN,
            curtainOpacity: curtain ? curtain.opacity : Number.NaN,
            curtainScale: curtain ? curtain.scale : Number.NaN,
            staggerFirst: panel.nestedStage(0, 5),
            staggerPrev: panel.nestedStage(2, 5),
            staggerNext: panel.nestedStage(4, 5),
            staggerLast: panel.nestedStage(5, 5),
            prevOpacity: root.find(panel, "islandPrevious")?.opacity ?? Number.NaN,
            nextOpacity: root.find(panel, "islandNext")?.opacity ?? Number.NaN
        });
    }

    function islandPhase(phase: string): var {
        return root.islandMorphSamples.filter(sample => sample.phase === phase);
    }

    function checkIslandMorphSample(sample: var): void {
        root.check(Math.abs(sample.w - sample.expectedW) < 0.5 && Math.abs(sample.h - sample.expectedH) < 0.5, `${sample.phase}: island size must come from the single spring (${sample.w}x${sample.h}, expected ${sample.expectedW}x${sample.expectedH})`);
        root.check(Math.abs(sample.y - (-sample.topInset + sample.lift)) < 0.01 && Math.abs(sample.cx - sample.center) < 1, `${sample.phase}: island must stay centred while following its one spring`);
        root.check(Math.abs(sample.radius - Math.min(sample.h / 2, sample.maxRadius)) < 0.01 && Math.abs(sample.bgRadius - sample.radius) < 0.01, `${sample.phase}: shared island radius must follow live height`);
        root.check(sample.clip, `${sample.phase}: the morphing island must clip natural-sized content`);
        root.check(Math.abs(sample.curtainW - sample.fullW) < 0.01 && Math.abs(sample.curtainH - sample.fullH) < 0.01, `${sample.phase}: island content must keep its natural size instead of being squeezed`);
        const expectedStage = Math.min(1, Math.max(0, (sample.p - sample.start) / Math.max(0.001, 1 - sample.start)));
        root.check(Math.abs(sample.stage - expectedStage) < 0.001, `${sample.phase}: island content stage must be a remap of the one spring`);
        root.check(Math.abs(sample.curtainOpacity - sample.stage) < 0.001 && Math.abs(sample.curtainScale - (0.85 + 0.15 * sample.stage)) < 0.001, `${sample.phase}: island fade/scale must be derived from the spring`);
        root.check(sample.staggerFirst >= sample.staggerPrev - 0.001 && sample.staggerPrev >= sample.staggerNext - 0.001 && sample.staggerNext >= sample.staggerLast - 0.001, `${sample.phase}: island nested stages must cascade from artwork to scrubber`);
        root.check(Math.abs(sample.prevOpacity - sample.staggerPrev) < 0.001 && Math.abs(sample.nextOpacity - sample.staggerNext) < 0.001, `${sample.phase}: island child opacity must come from its staggered stage`);
        root.check(Math.abs(sample.curtainY) < 0.01, `${sample.phase}: island content must not have a separate lift`);
        if (sample.phase === "open")
            root.check(Math.abs(sample.lift) < 0.001, `${sample.phase}: opening must not lift the island`);
        else
            root.check(sample.lift <= 0.001 && sample.lift >= -sample.liftLimit - 0.001, `${sample.phase}: close lift must stay within the offscreen distance (${sample.lift}, limit ${sample.liftLimit})`);
    }

    function morphPhase(phase: string): var {
        return root.dashMorphSamples.filter(sample => sample.phase === phase);
    }

    function morphNear(samples: var, time: real): var {
        if (!samples.length)
            return null;
        return samples.reduce((best, sample) => Math.abs(sample.t - time) < Math.abs(best.t - time) ? sample : best, samples[0]);
    }

    function morphMin(samples: var, field: string): real {
        return samples.reduce((min, sample) => Math.min(min, sample[field]), Infinity);
    }

    function morphMax(samples: var, field: string): real {
        return samples.reduce((max, sample) => Math.max(max, sample[field]), -Infinity);
    }

    function checkMorphSample(sample: var): void {
        root.check(Math.abs(sample.w - sample.expectedW) < 0.5 && Math.abs(sample.h - sample.expectedH) < 0.5, `${sample.phase}: panel size must come from the single spring (${sample.w}x${sample.h}, expected ${sample.expectedW}x${sample.expectedH})`);
        // Opening grows from the pill in place; closing carries the whole
        // surface upward so the vacated notch leaves the viewport.
        const expectedY = -sample.topInset + (sample.phase === "close" ? sample.lift : 0);
        root.check(Math.abs(sample.y - expectedY) < 0.01 && Math.abs(sample.cx - sample.center) < 1, `${sample.phase}: panel must stay centred while following its one spring`);
        root.check(Math.abs(sample.radius - Math.min(sample.h / 2, sample.maxRadius)) < 0.01 && Math.abs(sample.bgRadius - sample.radius) < 0.01, `${sample.phase}: shared surface radius must follow live height`);
        root.check(sample.clip, `${sample.phase}: the morphing surface must clip natural-sized content`);
        root.check(Math.abs(sample.curtainW - sample.fullW) < 0.01 && Math.abs(sample.curtainH - sample.fullH) < 0.01, `${sample.phase}: content must keep its natural size instead of being squeezed`);
        root.check(Math.abs(sample.contentScale - sample.dashboardScale) < 0.01, `${sample.phase}: content layout must use dashboardScale, not the reveal spring`);
        const expectedStage = Math.min(1, Math.max(0, (sample.p - sample.start) / Math.max(0.001, 1 - sample.start)));
        const expectedOpacity = sample.stage;
        const expectedScale = 0.94 + 0.06 * sample.stage;
        root.check(Math.abs(sample.stage - expectedStage) < 0.001, `${sample.phase}: content stage must be a remap of the one spring`);
        root.check(Math.abs(sample.curtainOpacity - expectedOpacity) < 0.001 && Math.abs(sample.curtainScale - expectedScale) < 0.001, `${sample.phase}: content fade/scale must be derived from the spring`);

        if (Number.isFinite(sample.tabStage) && Number.isFinite(sample.paneStage))
            root.check(sample.tabStage >= sample.paneStage - 0.001, `${sample.phase}: dashboard tabs must lead the active pane`);

        // pullHint is negative (up in item coordinates). It moves the entire
        // surface on close; content has no independent offset.
        root.check(Math.abs(sample.curtainY) < 0.01, `${sample.phase}: content must not have a separate lift`);
        if (sample.phase === "open")
            root.check(Math.abs(sample.lift) < 0.001, `${sample.phase}: opening must not lift the surface`);
        else
            root.check(sample.lift <= 0.001 && sample.lift >= -sample.liftLimit - 0.001, `${sample.phase}: close lift must stay within the offscreen distance (${sample.lift}, limit ${sample.liftLimit})`);

        // A unified top bar is the inverted frame itself. A panel in flight
        // in either direction whose bottom sits inside the bar band pulls
        // the frame's inner wall up with it, leaving an empty notch behind
        // the returning clock; a fast hover interrupt exposes the opening
        // side of this too, so the bridge must hold in both phases.
        if (Taskbar.horizontal && !Taskbar.notched && sample.bgH > 0)
            root.check(sample.bgY + sample.bgH >= sample.barThickness - 0.5, `${sample.phase}: bridged surface must keep the unified bar band filled while the clock returns (bg=${sample.bgY}+${sample.bgH}, bar=${sample.barThickness})`);
    }

    function find(item: Item, name: string): Item {
        if (item.objectName === name)
            return item;
        for (const child of item.children) {
            const found = find(child, name);
            if (found)
                return found;
        }
        return null;
    }

    function findBackground(item: Item, panel: Item): Item {
        if (item.panel === panel)
            return item;
        for (const child of item.children) {
            const found = findBackground(child, panel);
            if (found)
                return found;
        }
        return null;
    }

    QtTest.TestEvent {
        id: pointerEvents
    }

    Loader {
        id: fullSceneLoader
        active: ["background", "notifications", "hover", "status-wide-hover", "media-island", "media-dashboard", "overview", "phone", "ai", "launcher-gloss", "recorder-card", "recorder-delete", "styles", "attachments", "center", "calendar", "notes"].includes(Quickshell.env("TASKBAR_TEST_MODE"))
        sourceComponent: DesktopWindow {
            readonly property alias testEvents: sceneEvents

            screen: window.screen
            contentItem.opacity: 0.001
            mask: Region {}
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            QtTest.TestEvent {
                id: sceneEvents
            }
        }
    }

    Loader {
        id: calendarShortcuts
        active: Quickshell.env("TASKBAR_TEST_MODE") === "calendar"
        sourceComponent: Modules.Shortcuts {
            // The fixture deliberately has no Hyprland connection/focused
            // monitor. Route the real IPC controller to its isolated screen.
            function activeScreenState(): ScreenState {
                return fullSceneLoader.item.screenState;
            }
        }
    }

    // Real Qt key events, sent only inside this test application's input-free
    // window. This fixture never acquires a session lock or authenticates.
    Loader {
        id: lockInputFixture
        active: ["lock-input", "lock-focus"].includes(Quickshell.env("TASKBAR_TEST_MODE"))
        parent: window.contentItem
        width: 800
        height: 700
        sourceComponent: Item {
            id: passwordFixture
            readonly property WlSessionLock testLock: WlSessionLock {
                signal unlock
            }
            readonly property Lock.Pam testPam: Lock.Pam {
                lock: passwordFixture.testLock
            }
            // UI submission spy only. Never calls a native PAM method or
            // records credentials; the unsecured real backend is tested first.
            readonly property Lock.Pam submissionSpy: Lock.Pam {
                lock: passwordFixture.testLock
                property int submissions
                property int submittedLength
                function submitPassword(password: string): void {
                    submissions++;
                    submittedLength = password.length;
                    clearInput();
                }
            }
            readonly property alias view: view
            readonly property var editor: view.passwordInput
            readonly property var field: view.passwordInput.input
            readonly property alias events: events
            readonly property alias accepted: accepted
            property int exits
            property int earlyExits
            property var extraView
            property var traceSamples: []
            readonly property alias wakeTrace: wakeTrace

            Lock.WakeTrace {
                id: wakeTrace
                lockView: view
                enabled: view.wakeTracing
                screenName: "test"
                onSample: details => passwordFixture.traceSamples = [...passwordFixture.traceSamples, details]
            }
            readonly property alias motionView: motionView

            Component {
                id: motionView
                Lock.LockView {
                    pam: passwordFixture.testPam
                    width: 800
                    height: 700
                    visible: false
                }
            }
            readonly property alias secureAdapter: secureAdapter
            Component {
                id: secureAdapter
                Lock.LockSurface {
                    lock: passwordFixture.testLock
                    pam: passwordFixture.testPam
                    animateEntrance: false
                }
            }

            Lock.LockView {
                id: view
                anchors.fill: parent
                animateEntrance: false
                pam: passwordFixture.testPam
                onExitFinished: passwordFixture.exits++
            }

            QtTest.TestEvent { id: events }
            QtTest.SignalSpy {
                id: accepted
                target: view.passwordInput.input
                signalName: "accepted"
            }
        }
    }

    PanelWindow {
        id: window

        visible: true
        implicitWidth: 1280
        implicitHeight: 720
        color: "transparent"
        // Nonzero to keep Qt polishing layouts; below one 8-bit alpha step.
        contentItem.opacity: 0.001
        mask: Region {}
        anchors.top: true
        anchors.left: true
        WlrLayershell.namespace: "caelestia-taskbar-tests"
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        WlrLayershell.exclusionMode: ExclusionMode.Ignore

        ScreenState {
            id: state

            modelData: window.screen
        }

        Item {
            id: panelArea

            anchors.fill: parent
            anchors.leftMargin: bar.leftInset
            anchors.topMargin: bar.topInset
            anchors.rightMargin: GlobalConfig.border.thickness
            anchors.bottomMargin: GlobalConfig.border.thickness

            BarPopouts.PopoutAnchor {
                id: popouts

                screen: window.screen
                screenState: state
                borderThickness: GlobalConfig.border.thickness
                horizontal: Taskbar.horizontal
            }
        }

        TaskbarWrapper {
            id: bar

            anchors.top: parent.top
            anchors.left: parent.left
            screen: window.screen
            screenState: state
            popouts: popouts.content
            fullscreen: false
        }

        TaskbarPanel {
            id: settings

            visible: false
            width: 800
            height: 600
            nState: SettingsState {
                screen: window.screen
            }
        }
    }

    // Sample the real dashboard spring often enough to verify ordering.
    Timer {
        interval: 16
        repeat: true
        running: Quickshell.env("TASKBAR_TEST_MODE") === "overview" && root.dashMorphPhase !== ""
        onTriggered: root.sampleDashboardMorph()
    }

    // Sample the media island's one spring with the same cadence.
    Timer {
        interval: 16
        repeat: true
        running: Quickshell.env("TASKBAR_TEST_MODE") === "media-island" && root.islandMorphPhase !== ""
        onTriggered: root.sampleIslandMorph()
    }

    Timer {
        interval: ["overview", "media-island"].includes(Quickshell.env("TASKBAR_TEST_MODE")) ? 1200 : ["hover", "status-wide-hover", "attachments"].includes(Quickshell.env("TASKBAR_TEST_MODE")) ? 450 : ["clock-center"].includes(Quickshell.env("TASKBAR_TEST_MODE")) ? 300 : 700
        running: true
        repeat: true

        onTriggered: {
            try {
                if (!Taskbar.loaded)
                    return;

                if (Quickshell.env("TASKBAR_TEST_MODE") === "ai-memory") {
                    if (!AiConfig.loaded) return;
                    if (!root.aiMemoryState) {
                        root.aiMemoryState = aiMemoryFixture.createObject(root);
                        return;
                    }
                    const chat = root.aiMemoryState;
                    if (!chat.loaded) return;
                    switch (root.step++) {
                    case 0:
                        AiConfig.directory = "/home/fixture/Brain";
                        chat.sessions = { opencode: { sessionID: "old-session", directory: "/home/fixture/Obsidian Vault", rows: [{ id: "old", role: "user", text: "Cached message" }] } };
                        chat.provider = "opencode";
                        chat.restore();
                        chat.draft = "Cached draft";
                        root.check(chat.directory === "/home/fixture/Obsidian Vault", "Fixture must restore the old session directory");
                        chat.clearMemory();
                        root.check(!chat.sessionID && !chat.draft && !chat.messages.count && !Object.keys(chat.sessions).length, "NUKE must clear the old ID, all provider caches and draft");
                        root.check(chat.directory === AiConfig.directory && chat.memoryReleased, "NUKE must reset to the Nexus directory");
                        chat.receive(JSON.stringify({ type: "session", id: "old-session", directory: "/home/fixture/Obsidian Vault" }));
                        chat.active = true;
                        root.check(chat.initCommand().directory === AiConfig.directory && !chat.initCommand().sessionID, "Reopening must initialize Brain without resuming the old session");
                        break;
                    case 1:
                        root.check(!chat.sessionID && !Object.keys(chat.sessions).length, "Delayed storage/events must not restore nuked history");
                        console.log("TASKBAR TEST PASS");
                        Qt.quit();
                    }
                    return;
                }

                if (Quickshell.env("TASKBAR_TEST_MODE") === "lock-focus") {
                    const fixture = lockInputFixture.item;
                    const editor = fixture.editor;
                    const field = fixture.field;
                    switch (root.step++) {
                    case 0:
                        const surface = fixture.secureAdapter.createObject(fixture);
                        root.check(!!surface && !surface.visible && !fixture.testLock.locked, "The secure adapter must instantiate without creating a lock or an on-screen surface");
                        surface.destroy();
                        GlobalConfig.appearance.anim.durations.scale = 1;
                        fixture.view.progress = 0;
                        window.contentItem.forceActiveFocus();
                        fixture.view.settle();
                        break;
                    case 1:
                        root.check(fixture.view.progress === 1 && field.activeFocus, "Resume settling must restore the native field's focus without a click");
                        root.check(root.find(fixture, "lockClock").transform[0].y === 0 && root.find(fixture, "lockPasswordRow").transform[0].y === 0, "One progress value must bring the clock and password controls fully on screen");
                        root.check(fixture.events.keyClickChar("a", Qt.NoModifier, 0), "Qt must deliver a key event to the test input");
                        break;
                    case 2:
                        root.check(field.length === 1 && field.displayText === "\u2022" && fixture.testPam.buffer === "", "A real keyboard event must update the visible native mask, not a separate PAM draft");
                        window.contentItem.forceActiveFocus();
                        fixture.view.settle();
                        fixture.events.keyClickChar("a", Qt.NoModifier, 0);
                        break;
                    case 3:
                        root.check(field.length === 2 && field.displayText.length === 2 && field.activeFocus, "Repeated resume must preserve the draft and immediately accept keys without clicking");
                        fixture.testPam.state = Lock.Pam.Failed;
                        fixture.testPam.flashMsg();
                        fixture.view.unlock();
                        window.contentItem.forceActiveFocus();
                        break;
                    case 4:
                        root.check(fixture.view.unlocking && field.readOnly && field.length === 0 && fixture.exits === 1, "The exit must clear drafts, block editing and emit exactly one completion");
                        root.check(!field.activeFocus && !fixture.testLock.locked, "An exit must not steal focus or acquire a real session lock");
                        fixture.view.unlock();
                        break;
                    case 5:
                        root.check(fixture.exits === 1, "A duplicate unlock must not restart the exit or emit another completion");
                        fixture.extraView = fixture.motionView.createObject(fixture);
                        root.check(!!fixture.extraView, "A fresh animated lock view must instantiate independently of a secure surface");
                        fixture.extraView.exitFinished.connect(() => fixture.earlyExits++);
                        fixture.extraView.unlock();
                        break;
                    case 6:
                        root.check(fixture.earlyExits === 1 && fixture.extraView.progress === 0, "A fast unlock during entrance must finish without competing animations");
                        fixture.extraView.destroy();
                        GlobalConfig.appearance.anim.durations.scale = 0;
                        fixture.extraView = fixture.motionView.createObject(fixture);
                        fixture.extraView.exitFinished.connect(() => fixture.earlyExits++);
                        break;
                    case 7:
                        root.check(fixture.extraView.progress === 1, "Disabling animations must leave the new lock view fully revealed");
                        fixture.extraView.unlock();
                        break;
                    case 8:
                        root.check(fixture.earlyExits === 2 && fixture.extraView.progress === 0 && !fixture.testLock.locked, "A zero-duration exit must finish exactly once without acquiring a session lock");
                        fixture.extraView.destroy();
                        console.log("TASKBAR TEST PASS");
                        Qt.quit();
                    }
                    return;
                }

                if (Quickshell.env("TASKBAR_TEST_MODE") === "lock-input") {
                    const fixture = lockInputFixture.item;
                    const field = fixture.field;
                    switch (root.step++) {
                    case 0:
                        GlobalConfig.appearance.anim.durations.scale = 1;
                        if (Quickshell.env("LOCK_REQUIRE_NATIVE") === "1") {
                            root.check(typeof LockRenderRecovery !== "undefined", "The test must load the rebuilt native rendering helper");
                            const native = LockRenderRecovery.state(field);
                            root.check(native.supported && native.qtBuild === native.qtRuntime, "Native recovery must match the running Qt version");
                            root.check(!native.lockWindow && !LockRenderRecovery.afterResume(field) && !LockRenderRecovery.ifStalled(field), "Recovery must refuse ordinary layer-shell windows");
                            root.check(!LockRenderRecovery.afterResume(null) && !LockRenderRecovery.ifStalled(null), "Recovery must safely reject absent windows");
                        }
                        fixture.view.settle();
                        for (let i = 0; i < 4; i++)
                            root.check(fixture.events.keyClickChar("a", Qt.NoModifier, 0), "Qt must deliver native typing events");
                        break;
                    case 1:
                        root.check(field.length === 4 && field.displayText === "\u2022".repeat(4) && fixture.testPam.buffer === "", "Native password masking must be visible and PAM must not mirror the draft");
                        root.check(field.echoMode === TextInput.Password && (field.inputMethodHints & Qt.ImhSensitiveData) !== 0, "The real text input must mask passwords and disable predictive input");
                        fixture.events.keyClick(Qt.Key_Backspace, Qt.NoModifier, 0);
                        break;
                    case 2:
                        root.check(field.length === 3 && field.displayText.length === 3, "Native Backspace must update both editing and masking");
                        fixture.events.keyClick(Qt.Key_Backspace, Qt.ControlModifier, 0);
                        break;
                    case 3:
                        root.check(field.length === 0, "Ctrl+Backspace must clear the native password field");
                        GlobalConfig.appearance.anim.durations.scale = 0;
                        fixture.events.keyClickChar("x", Qt.NoModifier, 0);
                        field.insert(field.length, "é🎵");
                        break;
                    case 4:
                        root.check(field.length > 1 && field.displayText.length > 1 && field.scale > 0 && field.color.a > 0, "Unicode input and visible masking must work with animations disabled");
                        fixture.events.keyClick(Qt.Key_Return, Qt.NoModifier, 0);
                        break;
                    case 5:
                        root.check(fixture.accepted.count === 1 && !fixture.testPam.passwd.active && fixture.testPam.buffer === "" && !fixture.testLock.locked, "Enter must use the native accepted signal, but never authenticate an unsecured fixture");
                        fixture.testPam.state = Lock.Pam.MaxTries;
                        break;
                    case 6:
                        root.check(field.readOnly && fixture.view.stateMessage.msg.includes("Maximum"), "Maximum-attempt state must block native editing and display feedback");
                        fixture.testPam.state = Lock.Pam.None;
                        fixture.testPam.clearInput();
                        break;
                    case 7:
                        root.check(field.length === 0 && field.displayText.length === 0, "The shared clear signal must erase the native draft");
                        fixture.view.pam = fixture.submissionSpy;
                        fixture.events.keyClickChar("s", Qt.NoModifier, 0);
                        fixture.events.keyClick(Qt.Key_Return, Qt.NoModifier, 0);
                        break;
                    case 8:
                        root.check(fixture.submissionSpy.submissions === 1 && fixture.submissionSpy.submittedLength === 1 && field.length === 0, "Native Enter must hand the draft to the UI spy exactly once and clear the editor");
                        fixture.events.keyClickChar("t", Qt.NoModifier, 0);
                        break;
                    case 9: {
                        const button = root.find(fixture.editor, "lockSubmitButton");
                        root.check(fixture.events.mouseClick(button, button.width / 2, button.height / 2, Qt.LeftButton, Qt.NoModifier, 0), "Qt must deliver a local submit-button mouse event");
                        break;
                    }
                    case 10:
                        root.check(fixture.submissionSpy.submissions === 2 && field.length === 0, "The submit button must use the same handoff as Enter");
                        fixture.submissionSpy.state = Lock.Pam.MaxTries;
                        fixture.events.keyClick(Qt.Key_Return, Qt.NoModifier, 0);
                        break;
                    case 11:
                        root.check(fixture.submissionSpy.submissions === 2 && !fixture.testLock.locked, "A max-attempt or unsecured input must not submit credentials or acquire a lock");
                        fixture.submissionSpy.state = Lock.Pam.None;
                        fixture.view.wakeTracing = true;
                        fixture.wakeTrace.resumed();
                        fixture.editor.activateInput();
                        fixture.events.keyClickChar("a", Qt.NoModifier, 0);
                        break;
                    case 12:
                        root.check(fixture.traceSamples.some(sample => sample.event === "edit-before-click"), "Opt-in tracing must observe the first key before any click");
                        // A background software-rendered test window may be
                        // occluded. Exercise the notification handler directly;
                        // this is not a claim that a GPU frame was presented.
                        fixture.wakeTrace.framePresented();
                        root.check(fixture.traceSamples.some(sample => sample.event === "frame-for-before-click"), "Tracing must correlate edit and frame notifications");
                        fixture.events.mouseClick(field, field.width / 2, field.height / 2, Qt.LeftButton, Qt.NoModifier, 0);
                        fixture.events.keyClickChar("b", Qt.NoModifier, 0);
                        break;
                    case 13:
                        root.check(fixture.traceSamples.some(sample => sample.event === "pointer-press") && fixture.traceSamples.some(sample => sample.event === "edit-after-click"), "Passive tracing must distinguish typing before and after a click");
                        root.check(fixture.traceSamples.every(sample => !("text" in sample) && !("password" in sample) && !("length" in sample)), "Wake traces must not record credentials or password lengths");
                        fixture.view.wakeTracing = false;
                        console.log("TASKBAR TEST PASS");
                        Qt.quit();
                    }
                    return;
                }

                if (Quickshell.env("TASKBAR_TEST_MODE") === "center") {
                    const scene = fullSceneLoader.item;
                    const selector = root.find(settings, "taskbarStyle");
                    switch (root.step++) {
                    case 0:
                        GlobalConfig.bar.persistent = true;
                        Taskbar.orientation = "left";
                        selector.selected(settings.styleItems[2]);
                        break;
                    case 1:
                    case 2: {
                        root.check(Taskbar.centerOnly && selector.active === settings.styleItems[2], "Nexus must select Center notch");
                        const clockBg = root.find(scene.contentItem, "taskbarNotchClock");
                        root.check(clockBg.width > 0 && clockBg.height > 0, "Center date/time notch must have a background");
                        for (const name of ["taskbarNotchStart", "taskbarNotchStatus"]) {
                            const bg = root.find(scene.contentItem, name);
                            root.check(bg.width === 0 && bg.height === 0, "Side notch backgrounds must be absent");
                        }
                        for (const name of ["taskbarLogo", "taskbarWorkspaces", "taskbarTray", "taskbarStatusIcons"]) {
                            const widget = root.find(scene.contentItem, name);
                            root.check(widget && widget.parent.wallpaperContrast && widget.parent.layer.enabled, `${name} must remain present with wallpaper contrast enabled`);
                            root.check(widget.anchors.centerIn === widget.parent, `${name} must remain centered if its wrapper resizes`);
                            root.check(widget.color.a === 0, `${name} must not have a background pill`);
                            const center = widget.mapToItem(scene.bar, widget.width / 2, widget.height / 2);
                            root.check(Math.abs(Taskbar.horizontal ? center.y - scene.bar.height / 2 : center.x - scene.bar.width / 2) <= 1, `${name} must be centered across the taskbar`);
                        }
                        const status = root.find(scene.contentItem, "taskbarStatusIcons");
                        for (const entry of status.items.children.filter(child => child.item && child.present)) {
                            const icon = entry.item;
                            root.check(icon.anchors.centerIn === entry, `${entry.name} must stay centered within its status wrapper`);
                            const center = icon.mapToItem(scene.bar, icon.width / 2, icon.height / 2);
                            root.check(Math.abs(Taskbar.horizontal ? center.y - scene.bar.height / 2 : center.x - scene.bar.width / 2) <= 1, `${entry.name} icon must be centered across the taskbar: center=${center}, bar=${scene.bar.width}x${scene.bar.height}, item=${icon.width}x${icon.height}, wrapper=${entry.width}x${entry.height}`);
                        }
                        root.check(root.find(scene.contentItem, "taskbarClock").showDate, "Center notch must show date and time");
                        if (root.step === 2)
                            Taskbar.orientation = "top";
                        else
                            selector.selected(settings.styleItems[0]);
                        break;
                    }
                    case 3:
                        root.check(!Taskbar.centerOnly && !root.find(scene.contentItem, "taskbarStatusIcons").parent.layer.enabled, "Unified must restore normal themed rendering");
                        root.check(root.find(scene.contentItem, "taskbarStatusIcons").color.a > 0, "Unified must restore the status background");
                        Taskbar.cycleStyle();
                        root.check(Taskbar.style === "notches", "Cycling Unified must select Three notches");
                        Taskbar.cycleStyle();
                        root.check(Taskbar.style === "center", "Cycling Three notches must select Center notch");
                        Taskbar.cycleStyle();
                        root.check(Taskbar.style === "unified", "Cycling Center notch must return to Unified");
                        console.log("TASKBAR TEST PASS");
                        Qt.quit();
                    }
                    return;
                }

                if (Quickshell.env("TASKBAR_TEST_MODE") === "ai") {
                    const scene = fullSceneLoader.item;
                    const panel = scene.interactionWrapper.panels.ai;
                    const chat = panel.chatState;
                    switch (root.step) {
                    case 0:
                        // No real OpenCode processes, model requests or user data.
                        // Keep synthetic sidebar pointer events from opening
                        // unrelated hover panels and stealing editor focus.
                        GlobalConfig.dashboard.showOnHover = false;
                        GlobalConfig.launcher.showOnHover = false;
                        HotCorner.enabled = false;
                        root.check(!root.find(panel, "sidebarCalendar"), "Closed sidebars must not construct inactive Calendar views");
                        chat.connectionEnabled = false;
                        chat.requestSent.connect(command => root.aiRequests.push(command));
                        scene.screenState.ai = true;
                        break;
                    case 1:
                        root.check(panel.visible && panel.width > 0 && !!root.find(panel, "aiChatComposer"), "AI overlay must lazily create its native chat UI");
                        chat.receive(JSON.stringify({ type: "ready" }));
                        chat.draft = "Test prompt";
                        chat.send();
                        root.check(chat.busy && root.aiRequests[0].type === "send" && root.aiRequests[0].text === "Test prompt", "Native composer must submit through the bridge without auto-approval");
                        chat.receive(JSON.stringify({ type: "delta", id: "test-answer", text: "Hello" }));
                        chat.receive(JSON.stringify({ type: "delta", id: "test-answer", text: " world" }));
                        break;
                    case 2:
                        root.check(chat.messages.get(chat.messages.count - 1).text === "Hello world", "Streamed text must append to a single message");
                        chat.receive(JSON.stringify({ type: "permissions", items: [{ id: "test-permission", action: "read", resources: ["/tmp/example"], metadata: {} }] }));
                        break;
                    case 3:
                        root.check(!!root.find(panel, "aiChatApprove") && !!root.find(panel, "aiChatDeny"), `AI panel must show explicit permission controls (permissions=${chat.permissions.length}, visible=${panel.visible}, open=${scene.screenState.ai}, enabled=${AiConfig.enabled}, offset=${panel.offsetScale}, error=${chat.error})`);
                        root.find(panel, "aiChatApprove").clicked();
                        root.check(root.aiRequests[root.aiRequests.length - 1].decision === "once", "Approval must grant only one operation, never permanent auto-approval");
                        chat.receive(JSON.stringify({ type: "snapshot", rows: [{ id: "answer", role: "assistant", text: "Complete" }], permissions: [], busy: false, forms: 0 }));
                        root.find(panel, "aiChatClose").clicked();
                        break;
                    case 4:
                        root.check(!scene.screenState.ai && !panel.visible && !root.find(panel, "aiChatComposer"), "Closing must release the chat UI without deleting history");
                        root.check(chat.messages.count === 1, "Chat history must survive closing the overlay");
                        const interactions = scene.interactionWrapper;
                        root.check(pointerEvents.mousePress(interactions, interactions.width - 1, interactions.height / 2, Qt.LeftButton, Qt.NoModifier, 0), "Right-edge drag must start locally");
                        root.check(pointerEvents.mouseMove(interactions, interactions.width - 45, interactions.height / 2, 0, Qt.LeftButton, Qt.NoModifier), "Right-edge drag must move locally");
                        pointerEvents.mouseRelease(interactions, interactions.width - 45, interactions.height / 2, Qt.LeftButton, Qt.NoModifier, 0);
                        break;
                    case 5:
                        root.check(scene.screenState.ai && !scene.screenState.session, "Right-edge swipe must open AI instead of the power menu");
                        AiConfig.provider = "ollama";
                        break;
                    case 6:
                        root.check(chat.provider === "ollama" && chat.messages.count === 0, "Idle provider switches must load a separate conversation");
                        chat.receive(JSON.stringify({ type: "snapshot", rows: [{ id: "local", role: "assistant", text: "Local context" }], permissions: [], busy: true, forms: 0 }));
                        AiConfig.provider = "opencode";
                        root.check(chat.provider === "ollama", "Provider switches must wait for an active reply");
                        chat.receive(JSON.stringify({ type: "busy", value: false }));
                        break;
                    case 7:
                        root.check(chat.provider === "opencode" && chat.messages.get(0).text === "Complete", "Switching back must restore the provider's RAM history");
                        AiConfig.provider = "ollama";
                        break;
                    case 8:
                        root.check(chat.messages.get(0).text === "Local context", "Local history must survive provider changes");
                        AiConfig.enabled = false;
                        break;
                    case 9:
                        root.check(!scene.screenState.ai && !panel.visible, "Disabling the AI panel must close and unload its UI");
                        AiConfig.enabled = true;
                        AiConfig.provider = "opencode";
                        scene.screenState.ai = true;
                        break;
                    case 10:
                        chat.draft = "Private draft";
                        root.check(Object.keys(chat.sessions).length > 0, "Clear-memory fixture must include provider caches");
                        root.find(panel, "aiChatClearMemory").clicked();
                        break;
                    case 11:
                        root.check(!scene.screenState.ai && !panel.visible, "Clear memory must close and unload the chat UI");
                        root.check(chat.messages.count === 0 && Object.keys(chat.sessions).length === 0 && !chat.sessionID && !chat.draft, "Clear memory must forget every provider cache, resume ID and draft");
                        root.check(chat.memoryReleased && chat.failed && !chat.busy, "Clear memory must leave the adapter stopped");
                        chat.receive(JSON.stringify({ type: "delta", id: "stale", text: "Old response" }));
                        root.check(chat.messages.count === 0, "Late provider events must not restore cleared messages");
                        scene.screenState.ai = true;
                        break;
                    case 12:
                        chat.connectionEnabled = false;
                        chat.draft = "Keep this draft across sidebar modules";
                        root.find(panel, "sidebarTab_calendar").clicked();
                        break;
                    case 13:
                        root.check(panel.selectedModule === "calendar" && !!root.find(panel, "sidebarCalendar"), "Sidebar tabs must replace AI with the existing Google Calendar module");
                        root.check(!chat.active && !root.find(panel, "aiChatComposer"), "Inactive AI must release its UI while retaining its backend state");
                        const sidebarBg = root.find(scene.contentItem, "sidebarBackground");
                        const dashBg = root.findBackground(scene.contentItem, scene.interactionWrapper.panels.dashboard);
                        root.check(sidebarBg.group === dashBg.group && sidebarBg.y < 0, "Sidebar must bridge the top edge in the same liquid shell background group");
                        root.check(sidebarBg.y + sidebarBg.height >= panel.y + scene.interactionWrapper.panels.y + panel.height - 1, "Sidebar background must span the entire gap from top shell to panel bottom");
                        root.find(panel, "sidebarTab_ai").clicked();
                        break;
                    case 14:
                        root.check(panel.chatState === chat && chat.draft === "Keep this draft across sidebar modules" && !!root.find(panel, "aiChatComposer"), `Switching back to AI must preserve its state (sameBackend=${panel.chatState === chat}, draft=${chat.draft}, composer=${!!root.find(panel, "aiChatComposer")}, module=${panel.selectedModule}, open=${scene.screenState.ai})`);
                        root.check(!root.find(panel, "sidebarCalendar"), "Outgoing module views must unload after their crossfade");
                        SidebarConfig.setModuleEnabled("calendar", false);
                        break;
                    case 15:
                        root.check(panel.chatState === chat && !root.find(panel, "sidebarCalendar"), "Disabling another module must not recreate the AI backend");
                        SidebarConfig.setModuleEnabled("ai", false);
                        root.check(SidebarConfig.enabledModules.includes("ai"), "The last sidebar module cannot be disabled");
                        SidebarConfig.setModuleEnabled("calendar", true);
                        SidebarConfig.defaultModule = "calendar";
                        Taskbar.style = "notches";
                        break;
                    case 16:
                        root.check(panel.selectedModule === "calendar", "Changing the default in Nexus must update the sidebar");
                        root.check(root.find(scene.contentItem, "sidebarBackground").y < 0, "Notched taskbars must keep the sidebar joined to the top shell edge");
                        SidebarConfig.setModuleEnabled("ai", false);
                        break;
                    case 17:
                        root.check(!panel.chatState && panel.selectedModule === "calendar", "A calendar-only sidebar must unload AI entirely");
                        root.find(panel, "sidebarCalendarClose").clicked();
                        break;
                    case 18:
                        root.check(!panel.visible && root.find(scene.contentItem, "sidebarBackground").height === 0, "Closing the sidebar must remove its bridge without a ghost background");
                        root.check(!root.find(panel, "sidebarCalendar"), "Closing a sidebar must release its selected Calendar view");
                        console.log("TASKBAR TEST PASS");
                        Qt.quit();
                        break;
                    }
                    root.step++;
                    return;
                }

                if (Quickshell.env("TASKBAR_TEST_MODE") === "phone") {
                    const scene = fullSceneLoader.item;
                    const phone = root.find(scene.contentItem, "dashboardPhone");
                    switch (root.step) {
                    case 0:
                        scene.screenState.dashboardTab = 2;
                        scene.screenState.dashboard = true;
                        break;
                    case 1:
                        if (!phone && root.mediaWaitTicks++ < 10)
                            return;
                        root.check(!!phone, "Redesigned Phone tab must load");
                        phone.phone = root.phoneFixture;
                        break;
                    case 2:
                        root.check(root.find(phone, "phoneDeviceName").text === "Test phone" && root.find(phone, "phoneConnectionStatus").text === qsTr("Connected"), "Phone panel must show selected device and connection state");
                        root.check(root.find(phone, "phoneDeviceSelector").visible, "Multiple devices must retain a selector");
                        for (const action of phone.actions) {
                            const tile = root.find(phone, `phoneAction_${action.id}`);
                            root.check(!!tile && !tile.disabled && tile.width > 0 && tile.height === 76, "All eight actions must appear as usable tiles when connected");
                        }
                        root.find(phone, "phoneAction_ring").clicked();
                        root.check(JSON.stringify(root.phoneFixture.lastArgs) === '["--ring"]', "Ring action must retain its command using only a mock service");
                        root.find(phone, "phoneAction_browse").clicked();
                        root.check(root.phoneFixture.browseCount === 1, "Browse files must reach the mock service");
                        root.find(phone, "phoneShareInput").text = "https://example.com";
                        break;
                    case 3:
                        root.find(phone, "phoneShareSend").clicked();
                        root.check(JSON.stringify(root.phoneFixture.lastArgs) === '["--share-text","https://example.com"]' && root.find(phone, "phoneShareInput").text === "", "Send must share text and clear the field without touching a real phone");
                        const selector = root.find(phone, "phoneDeviceSelector");
                        selector.menu.itemSelected(selector.menuItems[1]);
                        root.check(root.phoneFixture.selectedId === "phone-two", "Device selection must still work");
                        root.phoneFixture.plugins = ["kdeconnect_ping"];
                        break;
                    case 4:
                        root.check(root.find(phone, "phoneAction_ring").disabled && !root.find(phone, "phoneAction_ping").disabled, "Unsupported plugins must disable the correct actions");
                        root.phoneFixture.connected = false;
                        break;
                    case 5:
                        root.check(root.find(phone, "phoneConnectionStatus").text === qsTr("Offline") && root.find(phone, "phoneAction_file").disabled && root.find(phone, "phoneShareSend").disabled, "Offline devices must disable sharing and show their state");
                        root.phoneFixture.devices = [];
                        root.phoneFixture.selectedId = "";
                        break;
                    case 6:
                        root.check(root.find(phone, "phoneConnectionStatus").text === qsTr("Not paired") && !root.find(phone, "phoneDeviceSelector").visible, "Unpaired state must be clear and hide the device selector");
                        for (const action of phone.actions)
                            root.check(root.find(phone, `phoneAction_${action.id}`).disabled, "Unpaired state must disable all remote actions");
                        console.log("TASKBAR TEST PASS");
                        Qt.quit();
                        break;
                    }
                    root.step++;
                    return;
                }

                if (Quickshell.env("TASKBAR_TEST_MODE") === "launcher-gloss") {
                    const scene = fullSceneLoader.item;
                    const launcher = scene.interactionWrapper.panels.launcher;
                    const gloss = root.find(launcher, "launcherGloss");
                    switch (root.step) {
                    case 0:
                        scene.screenState.launcher = true;
                        break;
                    case 1:
                    case 3:
                        if ((!launcher.visible || !gloss.available || gloss.width <= 0 || gloss.height <= 0) && root.mediaWaitTicks++ < 10)
                            return;
                        root.check(launcher.visible && gloss.visible && gloss.available && gloss.width > 0 && gloss.height > 0, `Launcher gloss must be ready and visible when the launcher opens (visible=${launcher.visible}/${gloss.visible}, available=${gloss.available}, size=${gloss.width}x${gloss.height}, open=${scene.screenState.launcher})`);
                        root.check(gloss.z > 0 && gloss.opacity === 0.25 && gloss.rotation === 180, "Launcher gloss must render above content at the shared strength and correct orientation");
                        const pixel = gloss.getContext("2d").getImageData(5, Math.floor(gloss.height / 2), 1, 1).data;
                        root.check(pixel[3] > 0, "Launcher gloss must paint a nontransparent edge after opening/reopening");
                        scene.screenState.launcher = false;
                        break;
                    case 2:
                        scene.screenState.launcher = true;
                        break;
                    case 4:
                        console.log("TASKBAR TEST PASS");
                        Qt.quit();
                        break;
                    }
                    root.step++;
                    return;
                }

                if (Quickshell.env("TASKBAR_TEST_MODE") === "recorder-delete") {
                    const scene = fullSceneLoader.item;
                    const card = root.find(scene.contentItem, "overviewRecorder")?.item;
                    switch (root.step) {
                    case 0:
                        scene.screenState.dashboardTab = 0;
                        scene.screenState.dashboard = true;
                        break;
                    case 1:
                        if (!card && root.mediaWaitTicks++ < 10)
                            return;
                        root.check(!!card, "Recorder card must load for isolated deletion testing");
                        card.recorder = root.recorderFixture;
                        break;
                    case 2:
                        if (!root.find(card, "recordingDelete") && root.mediaWaitTicks++ < 20)
                            return;
                        root.check(!!root.find(card, "recordingDelete"), "Disposable recording must appear in history");
                        root.find(card, "recordingDelete").clicked();
                        break;
                    case 3:
                        root.check(card.props.recordingConfirmDelete.length > 0 && root.find(card, "recordingDeleteCancel").visible, "Delete must request confirmation before removing a file");
                        root.find(card, "recordingDeleteCancel").clicked();
                        break;
                    case 4:
                        root.check(card.props.recordingConfirmDelete === "" && !!root.find(card, "recordingDelete"), "Cancel must leave the disposable recording intact");
                        root.find(card, "recordingDelete").clicked();
                        break;
                    case 5:
                        root.find(card, "recordingDelete").clicked();
                        break;
                    case 6:
                        if (root.find(card, "recordingDelete") && root.mediaWaitTicks++ < 30)
                            return;
                        root.check(card.props.recordingConfirmDelete === "" && !root.find(card, "recordingDelete"), "Confirmed deletion must remove the file and refresh the recording history");
                        const history = root.find(card, "recorderCardHistory").item;
                        const missing = `${Quickshell.env("CAELESTIA_RECORDINGS_DIR")}/missing.mp4`;
                        card.props.recordingConfirmDelete = missing;
                        history.confirmDelete(missing);
                        root.check(history.deleteError.length > 0 && card.props.recordingConfirmDelete === missing, "A deletion failure must show an error and allow retry or cancellation");
                        card.props.recordingConfirmDelete = "";
                        console.log("TASKBAR TEST PASS");
                        Qt.quit();
                        break;
                    }
                    root.step++;
                    return;
                }

                if (Quickshell.env("TASKBAR_TEST_MODE") === "recorder-card") {
                    const scene = fullSceneLoader.item;
                    const card = root.find(scene.contentItem, "overviewRecorder")?.item;
                    switch (root.step) {
                    case 0:
                        scene.screenState.dashboardTab = 0;
                        scene.screenState.dashboard = true;
                        break;
                    case 1:
                        if (!card && root.mediaWaitTicks++ < 10)
                            return;
                        root.check(!!card, "Redesigned recorder card must load in Overview");
                        card.recorder = root.recorderFixture;
                        break;
                    case 2:
                        const capture = root.find(card, "recorderCardCapture");
                        root.check(capture.visible && capture.menuItems.length === 4, "Idle recorder must expose all four capture modes");
                        for (let index = 0; index < 4; index++) {
                            capture.menuItems[index].clicked();
                            root.check(JSON.stringify(root.recorderFixture.startArgs) === JSON.stringify([[], ["-r"], ["-s"], ["-sr"]][index]), "Capture mode must preserve the CLI arguments using only a mock recorder");
                        }
                        capture.menu.itemSelected(capture.menuItems[3]);
                        root.check(card.props.recordingMode === capture.menuItems[3].icon + capture.menuItems[3].text, "Capture mode selection must persist in dashboard state");
                        break;
                    case 3:
                        root.check(root.find(card, "recorderCardStatus").text === qsTr("Recording") && root.find(card, "recorderCardTimer").text === "01:15", "Running recorder must show a clear status and elapsed timer");
                        root.check(!root.find(card, "recorderCardCapture").visible && !root.find(card, "recorderCardHistory").active, "Running recorder must replace capture/history with live controls");
                        root.find(card, "recorderCardPause").clicked();
                        break;
                    case 4:
                        root.check(root.find(card, "recorderCardStatus").text === qsTr("Paused") && root.find(card, "recorderCardPause").icon === "play_arrow", "Paused recorder must offer resume");
                        root.find(card, "recorderCardPause").clicked();
                        root.check(!root.recorderFixture.paused, "Resume control must resume the mock recorder");
                        root.recorderFixture.elapsed = 3661;
                        root.find(card, "recorderCardStop").clicked();
                        break;
                    case 5:
                        root.check(!root.recorderFixture.running && root.find(card, "recorderCardCapture").visible && root.find(card, "recorderCardHistory").active, "Stop must restore capture and recordings history");
                        root.check(card.elapsedText === "1:01:01", "Recorder timer must handle recordings over one hour");
                        console.log("TASKBAR TEST PASS");
                        Qt.quit();
                        break;
                    }
                    root.step++;
                    return;
                }

                if (Quickshell.env("TASKBAR_TEST_MODE") === "overview") {
                    const scene = fullSceneLoader.item;
                    const panels = scene.interactionWrapper.panels;
                    const dashPanel = panels.dashboard;
                    const dashBg = root.findBackground(scene.contentItem, dashPanel);
                    const curtain = root.find(dashPanel, "dashboardCurtain");
                    switch (root.step) {
                    case 0:
                        Taskbar.orientation = "top";
                        scene.screenState.dashboardTab = 0;
                        root.check(!dashPanel.visible && dashPanel.implicitWidth === dashPanel.pillWidth && dashPanel.implicitHeight === dashPanel.pillHeight, "Closed dashboard must be a 190x34 pill");
                        root.check(dashPanel.y === -dashPanel.topInset && Math.abs(dashPanel.x + dashPanel.width / 2 - panels.width / 2) < 1, "Closed pill must stay pinned to the top centre");
                        root.check(dashPanel.surfaceRadius === Math.min(dashPanel.height / 2, dashPanel.maxSurfaceRadius) && dashBg.radius === dashPanel.surfaceRadius, "Closed pill must use the shared animated radius");
                        root.dashMorphSamples = [];
                        root.dashMorphStarted = Date.now();
                        root.dashMorphPhase = "open";
                        scene.screenState.dashboard = true;
                        root.sampleDashboardMorph();
                        root.check(dashPanel.revealProgress < 0.1 && dashPanel.height < 100, "Dashboard must start opening from the collapsed pill instead of snapping open");
                        break;
                    case 1:
                        root.dashMorphPhase = "";
                        const openSamples = root.morphPhase("open");
                        root.check(openSamples.length > 8, `Opening dashboard must be sampled while the spring runs (n=${openSamples.length})`);
                        for (const sample of openSamples)
                            root.checkMorphSample(sample);
                        const openPeak = root.morphMax(openSamples, "p");
                        root.check(openPeak > 1.02 && openPeak < 1.08, `Opening spring must overshoot slightly then settle (peak=${openPeak})`);
                        const openMotion = openSamples.find(sample => sample.p > 0.001);
                        const openFirstContent = openSamples.find(sample => sample.stage > 0.001);
                        // The first open creates the dashboard Loader, which can
                        // block the test shell before the spring gets its first
                        // frame. Measure staging from the first animated frame.
                        root.check(!!openMotion && !!openFirstContent && openFirstContent.t - openMotion.t >= 0 && openFirstContent.t - openMotion.t < 180, `Content must start staging shortly into the open (relative=${openFirstContent && openMotion ? openFirstContent.t - openMotion.t : Number.NaN})`);
                        const dashOpenSpread = openSamples.reduce((max, sample) => Number.isFinite(sample.tabStage) ? Math.max(max, sample.tabStage - sample.paneStage) : max, 0);
                        root.check(dashOpenSpread > 0.05, `Opening dashboard must stagger tabs ahead of the pane (spread=${dashOpenSpread})`);
                        if (!root.find(scene.contentItem, "overviewSessionControls") && root.mediaWaitTicks++ < 10)
                            return;
                        const overview = root.find(scene.contentItem, "dashboardOverview");
                        const gloss = root.find(scene.interactionWrapper.panels.dashboard, "dashboardGloss");
                        root.check(!!gloss && gloss.opacity === 0.25 && gloss.width === scene.interactionWrapper.panels.dashboard.width && gloss.height === scene.interactionWrapper.panels.dashboard.height, "Dashboard must share the island's edge-to-edge gloss and strength");
                        root.check(Taskbar.style === "unified" && dashPanel.topInset === scene.bar.thickness && dashPanel.y === -dashPanel.topInset, "Unified dashboard must use the clock's vacated bar band instead of leaving an empty strip above it");
                        root.check(root.findBackground(scene.contentItem, dashPanel).y < 0, "Unified dashboard surface must bridge to the shell's top edge");
                        const profile = root.find(overview, "overviewProfileCard");
                        if (root.find(profile, "overviewAvatar").width <= 0 && root.mediaWaitTicks++ < 10)
                            return;
                        root.check(overview.width === Tokens.sizes.dashboard.mediaTabWidth && overview.scale === 1 && profile.width <= 260, "Overview must retain its normal width and scale while matching Performance's height");
                        const performance = root.find(scene.contentItem, "dashboardPerformance");
                        root.check(!!performance && Math.abs(overview.implicitHeight - performance.implicitHeight) < 0.1, `Overview must match the actual Performance tab height without clipping its contents (overview=${overview.implicitHeight}, performance=${performance?.implicitHeight}, preferred=${overview.preferredHeight})`);
                        const avatar = root.find(profile, "overviewAvatar");
                        root.check(avatar.width >= 160 && Math.abs(avatar.width - avatar.height) < 0.01, "Profile picture must remain a large, unscaled cover-art-style square");
                        const avatarPosition = avatar.mapToItem(profile, 0, 0);
                        root.check(Math.abs(avatarPosition.x + avatar.width / 2 - profile.width / 2) < 0.01, "Large profile artwork must remain horizontally centered");
                        root.check(!root.find(profile, "overviewClock"), "Overview must save height by removing the clock instead of scaling the card");
                        for (const name of ["overviewAvatar", "overviewUpdates", "overviewSessionControls"]) {
                            const item = root.find(profile, name);
                            root.check(!!item, `Compact profile must retain ${name}`);
                            const pos = item.mapToItem(profile, 0, 0);
                            root.check(pos.x >= 0 && pos.y >= 0 && pos.x + item.width <= profile.width + 0.01 && pos.y + item.height <= profile.height + 0.01, `${name} must fit inside the compact profile card`);
                        }
                        const branding = root.find(overview, "overviewBranding");
                        root.check(!!branding && !root.find(profile, "overviewBranding"), "Orange OS branding must be its own dashboard card, not part of the profile card");
                        root.check(root.find(branding, "overviewBrandName").text === "Orange OS" && root.find(branding, "overviewBrandVersion").text === "AYUSH_GOAT_V5", "Branding card must show the Orange OS name and release version");
                        const brandRow = root.find(branding, "overviewBrandRow");
                        const brandRowPos = brandRow.mapToItem(branding, 0, 0);
                        root.check(Math.abs(brandRowPos.x + brandRow.width / 2 - branding.width / 2) < 1, "Branding row must be centered inside its card");
                        const brandLogo = root.find(branding, "overviewBrandLogo");
                        const brandName = root.find(branding, "overviewBrandName");
                        const logoEnd = brandLogo.mapToItem(branding, brandLogo.width, 0).x;
                        const nameStart = brandName.mapToItem(branding, 0, 0).x;
                        root.check(!!brandLogo && brandLogo.status === Image.Ready && logoEnd <= nameStart + 1, "Orange logo must sit left of the Orange OS name/version");
                        const recorder = root.find(scene.contentItem, "overviewRecorder");
                        const brandPos = branding.mapToItem(overview, 0, 0);
                        const recorderPos = recorder.mapToItem(overview, 0, 0);
                        root.check(brandPos.y + branding.height <= recorderPos.y + 0.01, "Branding card must sit above the recorder row");
                        root.check(recorderPos.y + recorder.height <= overview.height + 0.01, "Recorder must stay inside the dashboard after adding the branding card");
                        root.check(root.find(overview, "overviewSessionControls").children.filter(child => child.icon !== undefined).length === 5, "The minimal profile must retain all five session actions");
                        const sleepButton = root.find(profile, "overviewSessionSleep");
                        const powerButton = root.find(profile, "overviewSessionShutdown");
                        root.check(!!sleepButton && Qt.colorEqual(sleepButton.label.color, Colours.palette.m3tertiary), "Sleep must use its semantic tertiary accent");
                        root.check(!!powerButton && Qt.colorEqual(powerButton.label.color, Colours.palette.m3error), "Power off must use the error accent");
                        root.check(!!root.find(overview, "overviewQuickControls") && !!root.find(overview, "overviewRecorder") && !!root.find(overview, "overviewWeather"), "Overview must retain utilities, recorder and weather");
                        Weather.dataQuery = Weather.locationQuery;
                        Weather.weather = {
                            temperature: 22, feelsLike: 23, humidity: 55, windSpeed: 12,
                            code: 1, isDay: true,
                            days: [
                                { date: "2026-10-30", code: 1, high: 24, low: 16, rainChance: 10 },
                                { date: "2026-10-31", code: 2, high: 23, low: 15, rainChance: 25 },
                                { date: "2026-11-01", code: 3, high: 21, low: 14, rainChance: 30 }
                            ]
                        };
                        break;
                    case 2:
                        const weatherCard = root.find(scene.contentItem, "overviewWeather").item;
                        const forecast = root.find(weatherCard, "overviewWeatherForecast");
                        root.check(root.find(weatherCard, "overviewWeatherConditions").visible && !root.find(weatherCard, "overviewWeatherStatus").visible, "Weather must show current conditions when data is available");
                        root.check(root.find(weatherCard, "overviewWeatherTemperature").text === Weather.temperature(22), "Weather hero must show the current temperature");
                        root.check(forecast.children.filter(child => child.objectName === "overviewWeatherForecastDay").length === 3, "Weather must retain the compact three-day forecast");
                        const forecastPosition = forecast.mapToItem(weatherCard, 0, 0);
                        root.check(forecastPosition.y >= 0 && forecastPosition.y + forecast.height <= weatherCard.height, "Weather forecast must fit inside the redesigned card");
                        const sky = root.find(weatherCard, "overviewWeatherSky");
                        root.check(sky.visible && sky.isDay && sky.width === weatherCard.width && sky.height === weatherCard.height && sky.radius === weatherCard.radius, "Daytime sky must fill the weather card and match its rounded corners");
                        Weather.weather = Object.assign({}, Weather.weather, { isDay: false });
                        break;
                    case 3:
                        root.check(!root.find(scene.contentItem, "overviewWeatherSky").isDay, "Illustrated sky must follow the weather location's nighttime status");
                        Weather.weather = null;
                        break;
                    case 4:
                        root.check(root.find(scene.contentItem, "overviewWeatherStatus").visible, "Weather must retain its setup and unavailable-data state");
                        root.check(!root.find(scene.contentItem, "overviewWeatherSky").visible, "Weather without data must retain its neutral setup background");
                        root.dashOpenHeight = dashPanel.height;
                        root.dashMorphSamples = [];
                        root.dashMorphStarted = Date.now();
                        root.dashMorphPhase = "close";
                        scene.screenState.dashboard = false;
                        root.sampleDashboardMorph();
                        root.check(dashPanel.revealProgress > 0.9 && dashPanel.height > root.dashOpenHeight * 0.9, "Closing must start from the open surface instead of snapping to the pill");
                        break;
                    case 5:
                        root.dashMorphPhase = "";
                        const closeSamples = root.morphPhase("close");
                        root.check(closeSamples.length > 5, "Closing dashboard must be sampled while the spring runs");
                        for (const sample of closeSamples)
                            root.checkMorphSample(sample);
                        const closeFirst = closeSamples[0];
                        root.check(closeFirst.p > 0.9 && Math.abs(closeFirst.lift) < 0.001, "First close frame must keep the open size and no lift jump");
                        const dashCloseSpread = closeSamples.reduce((max, sample) => Number.isFinite(sample.tabStage) ? Math.max(max, sample.tabStage - sample.paneStage) : max, 0);
                        root.check(dashCloseSpread > 0.05, `Closing dashboard must stagger the pane out ahead of the tabs (spread=${dashCloseSpread})`);
                        const closeAt120 = root.morphNear(closeSamples, 120);
                        root.check(closeAt120.stage < 0.05 && closeAt120.p > 0.15 && closeAt120.h > dashPanel.pillHeight, `Content must clear before the container finishes collapsing (t=${closeAt120.t}, stage=${closeAt120.stage}, p=${closeAt120.p}, h=${closeAt120.h}, pill=${dashPanel.pillHeight})`);
                        const liftPeak = root.morphMin(closeSamples, "lift");
                        root.check(liftPeak < -dashPanel.pillHeight, `Closing must lift the whole panel past the edge (peak=${liftPeak}, pill=${dashPanel.pillHeight})`);
                        const closeExit = root.morphNear(closeSamples, 280);
                        root.check(closeExit.bottom <= closeExit.screenTop + 1, `Closing panel must carry the notch out of the viewport (bottom=${closeExit.bottom}, top=${closeExit.screenTop})`);
                        const closeLast = closeSamples[closeSamples.length - 1];
                        root.check(Math.abs(closeLast.lift) < 0.01 && Math.abs(closeLast.y + closeLast.topInset) < 0.01, "Finished close must rest at the pinned pill before the next open");
                        console.log("TASKBAR TEST PASS");
                        Qt.quit();
                        break;
                    }
                    root.step++;
                    return;
                }

                if (Quickshell.env("TASKBAR_TEST_MODE") === "media-dashboard") {
                    const scene = fullSceneLoader.item;
                    switch (root.step) {
                    case 0:
                        GlobalConfig.dashboard.showMedia = true;
                        scene.screenState.dashboardTab = 0;
                        scene.screenState.dashboard = true;
                        break;
                    case 1:
                        root.check(!!root.find(scene.contentItem, "dashboardMediaEmpty"), "The redesigned Media tab must retain its empty state");
                        // Exercise layout regardless of playback availability;
                        // never click controls or change a real player's state.
                        root.find(scene.contentItem, "dashboardMediaContent").opacity = 1;
                        break;
                    case 2:
                        if (!root.find(scene.contentItem, "dashboardMediaRepeat") && root.mediaWaitTicks++ < 10)
                            return;
                        root.check(!!root.find(scene.contentItem, "dashboardMediaArtwork"), "Media tab must show rounded artwork instead of a click wheel");
                        const visualizer = root.find(scene.contentItem, "dashboardMediaVisualizer");
                        root.check(!!visualizer && visualizer.width > 0 && visualizer.height === 28 && visualizer.barCount > 2, "Media tab must show a compact spectrum beneath the artwork");
                        root.check(visualizer.playing === (Players.active?.isPlaying ?? false), "Visualizer must follow playback state");
                        const capabilities = { Shuffle: "shuffleSupported", Previous: "canGoPrevious", PlayPause: "canTogglePlaying", Next: "canGoNext", Repeat: "loopSupported" };
                        for (const name of Object.keys(capabilities)) {
                            const control = root.find(scene.contentItem, `dashboardMedia${name}`);
                            root.check(!!control && control.disabled === !Players.active?.[capabilities[name]], `${name} must respect the player's capabilities`);
                            const position = control.mapToItem(scene.interactionWrapper.panels.dashboard, 0, 0);
                            root.check(position.y >= 0 && position.y + control.height <= scene.interactionWrapper.panels.dashboard.height, `${name} must fit within the dashboard height (y=${position.y}, height=${control.height}, dashboard=${scene.interactionWrapper.panels.dashboard.height})`);
                        }
                        const artwork = root.find(scene.contentItem, "dashboardMediaArtwork");
                        root.check(scene.testEvents.mouseClick(artwork, artwork.width / 2, artwork.height / 2, Qt.LeftButton, Qt.NoModifier, 0), "Artwork click must reach the media card's Spotify scratchpad action");
                        break;
                    case 3:
                        root.check(!scene.screenState.dashboard, "Opening Spotify's scratchpad must dismiss the dashboard");
                        console.log("TASKBAR TEST PASS");
                        Qt.quit();
                        break;
                    }
                    root.step++;
                    return;
                }

                if (Quickshell.env("TASKBAR_TEST_MODE") === "media-island") {
                    const scene = fullSceneLoader.item;
                    const island = scene.mediaIsland;
                    switch (root.step) {
                    case 0:
                        root.check(island.displayDuration === 5000, "Media island must default to a five-second timeout");
                        Taskbar.style = "unified";
                        Taskbar.orientation = "top";
                        island.displayDuration = 1500;
                        island.activeScreen = true;
                        island.fullscreen = false;
                        root.islandMorphSamples = [];
                        root.islandMorphStarted = Date.now();
                        root.islandCloseStarted = 0;
                        root.islandMorphPhase = "open";
                        island.player = root.islandPlayer;
                        scene.screenState.dashboard = false;
                        root.sampleIslandMorph();
                        break;
                    case 1:
                        root.islandMorphPhase = "";
                        const openIslandSamples = root.islandPhase("open");
                        root.check(openIslandSamples.length > 8, `Opening island must be sampled while the spring runs (n=${openIslandSamples.length})`);
                        for (const sample of openIslandSamples)
                            root.checkIslandMorphSample(sample);
                        const islandOpenPeak = root.morphMax(openIslandSamples, "p");
                        root.check(islandOpenPeak > 1.02 && islandOpenPeak < 1.08, `Opening island spring must overshoot slightly then settle (peak=${islandOpenPeak})`);
                        const islandOpenMotion = openIslandSamples.find(sample => sample.p > 0.001);
                        const islandFirstContent = openIslandSamples.find(sample => sample.stage > 0.001);
                        root.check(!!islandOpenMotion && !!islandFirstContent && islandFirstContent.t - islandOpenMotion.t >= 0 && islandFirstContent.t - islandOpenMotion.t < 180, `Island content must start staging shortly into the open (relative=${islandFirstContent && islandOpenMotion ? islandFirstContent.t - islandOpenMotion.t : Number.NaN})`);
                        const islandOpenSpread = openIslandSamples.reduce((max, sample) => Math.max(max, sample.staggerFirst - sample.staggerLast), 0);
                        root.check(islandOpenSpread > 0.05, `Opening island must stagger nested content (spread=${islandOpenSpread})`);
                        root.check(island.expanded && island.visible && !scene.screenState.dashboard, "Playback must reveal only the separate island");
                        const clock = root.find(scene.contentItem, "taskbarClock");
                        root.check(!!clock && clock.hideProgress > 0.99 && clock.opacity < 0.01 && clock.implicitWidth < 1, "A top taskbar clock must animate out and collapse while the media island is expanded");
                        const progress = root.find(island, "islandProgress");
                        root.check(progress.enabled && Math.abs(progress.value - 0.25) < 0.001 && progress.width > 0, "Island progress must reflect the active player's position");
                        root.check(root.find(island, "islandElapsed").text === "1:00" && root.find(island, "islandDuration").text === "4:00", "Island must show elapsed and total playback times");
                        progress.interaction(0.5);
                        root.check(root.islandPlayer.position === 120, "Seeking in the island must update the active player");
                        root.check(root.find(island, "mediaIslandGloss").opacity === 0.25, "Island must retain the subtle shared gloss strength");
                        const islandEq = root.find(island, "mediaIslandEq");
                        root.check(!!islandEq && islandEq.height === 12 && islandEq.width > 0 && islandEq.barCount === 3 && islandEq.playing, "Island must show its fixed three-band equaliser while playing");
                        const background = root.findBackground(scene.contentItem, island);
                        const dashboardBackground = root.findBackground(scene.contentItem, scene.interactionWrapper.panels.dashboard);
                        root.check(background.group === dashboardBackground.group && background.group.color === scene.surfaceColour, "Island and dashboard must share the actual shell background renderer, not separate transparent windows");
                        root.check(island.parent === scene.interactionWrapper.panels && island.topInset === scene.interactionWrapper.panels.y && Math.abs(island.y + island.topInset) < 0.01 && island.hideInset === scene.interactionWrapper.panels.y, "A top taskbar island must lift into the bar band at the screen edge");
                        root.check(island.collapsedHeight === island.topInset && island.collapsedHeight > 0, "A unified bar must start the island flush with the bar's bottom edge so its reveal is not hidden behind the bar");
                        root.find(island, "islandNext").clicked(null);
                        break;
                    case 2:
                        root.check(island.expanded && root.islandPlayer.trackTitle === "Second track" && !scene.screenState.dashboard, "Next track must renew the island without opening the dashboard");
                        root.find(island, "islandPlayPause").clicked(null);
                        Taskbar.style = "notches";
                        break;
                    case 3:
                        root.check(island.expanded && !root.islandPlayer.isPlaying, "Pausing must reveal the island with working playback controls");
                        root.check(!root.find(island, "mediaIslandEq").playing, "Island equaliser must settle when playback pauses");
                        root.islandPlayer.canSeek = false;
                        root.check(!root.find(island, "islandProgress").enabled, "Island seeking must respect player capabilities");
                        root.find(island, "islandProgress").interaction(0.75);
                        root.check(root.islandPlayer.position === 120, "Unsupported seeking must not change playback position");
                        root.islandPlayer.length = 0;
                        root.check(root.find(island, "islandDuration").text === "--:--" && root.find(island, "islandProgress").value === 0, "Unknown-duration streams must have a safe empty progress bar");
                        const islandBackground = root.findBackground(scene.contentItem, island);
                        root.check(islandBackground.y < 0 && island.hideInset === scene.interactionWrapper.panels.y, "Notched shells must bridge the island surface all the way to the screen edge");
                        root.check(island.collapsedHeight === 0, "Notched shells must keep growing from zero inside the open centre notch");
                        root.check(island.topInset === scene.interactionWrapper.panels.y && Math.abs(island.mapToItem(scene.interactionWrapper, 0, 0).y) < 0.01, "Notched shells must lift the island content to the screen edge instead of leaving a bar-height gap");
                        root.islandMorphSamples = [];
                        root.islandMorphStarted = Date.now();
                        root.islandCloseStarted = 0;
                        root.islandMorphPhase = "close";
                        break;
                    case 4:
                        root.islandMorphPhase = "";
                        const closeIslandSamples = root.islandPhase("close");
                        root.check(closeIslandSamples.length > 5, `Closing island must be sampled while the spring runs (n=${closeIslandSamples.length})`);
                        for (const sample of closeIslandSamples)
                            root.checkIslandMorphSample(sample);
                        const islandCloseMotion = closeIslandSamples.find(sample => sample.p < 0.999);
                        root.check(!!islandCloseMotion && islandCloseMotion.p > 0.9 && Math.abs(islandCloseMotion.lift) < 0.05, `First island close frame must keep the open size and no lift jump (motion=${islandCloseMotion ? `t=${islandCloseMotion.t}, p=${islandCloseMotion.p}, lift=${islandCloseMotion.lift}` : "none"}, first=${closeIslandSamples[0] ? `t=${closeIslandSamples[0].t}, p=${closeIslandSamples[0].p}, lift=${closeIslandSamples[0].lift}` : "none"})`);
                        if (islandCloseMotion) {
                            const islandAt120 = root.morphNear(closeIslandSamples, islandCloseMotion.t + 120);
                            root.check(islandAt120.stage < 0.05 && islandAt120.p > 0.15 && islandAt120.h > island.pillHeight, `Island content must clear before the container finishes collapsing (t=${islandAt120.t}, stage=${islandAt120.stage}, p=${islandAt120.p}, h=${islandAt120.h}, pill=${island.pillHeight})`);
                            const islandCloseSpread = closeIslandSamples.reduce((max, sample) => Math.max(max, sample.staggerFirst - sample.staggerLast), 0);
                            root.check(islandCloseSpread > 0.05, `Closing island must stagger nested content in reverse (spread=${islandCloseSpread})`);
                            const islandLiftPeak = root.morphMin(closeIslandSamples, "lift");
                            root.check(islandLiftPeak < -island.pillHeight, `Closing island must lift the whole panel past the edge (peak=${islandLiftPeak}, pill=${island.pillHeight})`);
                            const islandCloseExit = root.morphNear(closeIslandSamples, islandCloseMotion.t + 280);
                            root.check(islandCloseExit.bottom <= islandCloseExit.screenTop + 1, `Closing island must carry the notch out of the viewport (bottom=${islandCloseExit.bottom}, top=${islandCloseExit.screenTop})`);
                        }
                        const islandCloseLast = closeIslandSamples[closeIslandSamples.length - 1];
                        root.check(!!islandCloseLast && Math.abs(islandCloseLast.lift) < 0.01 && Math.abs(islandCloseLast.y + islandCloseLast.topInset) < 0.01, `Finished island close must rest at the pinned pill before the next reveal (last=${islandCloseLast ? `t=${islandCloseLast.t}, p=${islandCloseLast.p}, lift=${islandCloseLast.lift}, y=${islandCloseLast.y}` : "none"})`);
                        root.check(!island.expanded, "The island must automatically dismiss after its timeout");
                        root.check(!root.find(island, "mediaIslandEq"), "Hidden island must unload its equaliser");
                        const restoredClock = root.find(scene.contentItem, "taskbarClock");
                        root.check(!!restoredClock && restoredClock.hideProgress < 0.01 && restoredClock.opacity > 0.99 && restoredClock.implicitWidth > 0, "The top taskbar clock must animate back once the media island dismisses");
                        root.islandPlayer.trackArtist = "Late artist metadata";
                        scene.screenState.dashboardTab = 1;
                        scene.screenState.dashboard = true;
                        break;
                    case 5:
                        root.check(!island.expanded, "Late artist metadata must not retrigger the island");
                        const dashboardClock = root.find(scene.contentItem, "taskbarClock");
                        root.check(!!dashboardClock && dashboardClock.hideProgress > 0.99 && dashboardClock.opacity < 0.01 && dashboardClock.implicitWidth < 1, "Opening the dashboard must hide the top clock/date just like the media island");
                        root.check(scene.bar.notchRects[1].width < 1, "The centre notch must collapse with the clock instead of leaving an empty notch behind the dashboard");
                        root.islandPlayer.togglePlaying();
                        break;
                    case 6:
                        root.check(!island.expanded && scene.screenState.dashboard && scene.screenState.dashboardTab === 1, "Playback events must not reveal the island or change tabs while the dashboard is open");
                        root.islandPlayer.previous();
                        break;
                    case 7:
                        root.check(!island.expanded, "Track changes must also stay suppressed while the dashboard is open");
                        scene.screenState.dashboard = false;
                        island.fullscreen = true;
                        root.check(!island.expanded, "Fullscreen must immediately dismiss the island");
                        island.fullscreen = false;
                        island.activeScreen = false;
                        root.islandPlayer.next();
                        break;
                    case 8:
                        root.check(!island.expanded, "An unfocused screen must not reveal an island");
                        const afterDashboardClock = root.find(scene.contentItem, "taskbarClock");
                        root.check(!!afterDashboardClock && afterDashboardClock.hideProgress < 0.01 && afterDashboardClock.opacity > 0.99 && afterDashboardClock.implicitWidth > 0, "Closing the dashboard must restore the top clock/date");
                        root.check(scene.bar.notchRects[1].width > 0, "The centre notch must return with the clock so closing never uncovers an empty notch");
                        island.activeScreen = true;
                        root.islandPlayer.previous();
                        break;
                    case 9:
                        root.check(island.expanded, "A fresh track event on the focused screen must reveal the island");
                        island.player = null;
                        break;
                    case 10:
                        root.check(!island.expanded && !island.visible && island.revealProgress < 0.001 && island.contentStage < 0.001, "Player removal must dismiss and settle the island");
                        root.check(island.surfaceRadius === Math.min(island.height / 2, island.maxSurfaceRadius) && root.findBackground(scene.contentItem, island).radius === island.surfaceRadius, "Closed island must use the shared animated radius");
                        break;
                    case 11:
                        const playerContent = root.find(island, "mediaIslandContent");
                        root.check(Math.abs(island.width - island.pillWidth) < 0.01 && Math.abs(island.height - island.pillHeight) < 0.01, "Settled island must return to its clipped pill endpoint");
                        root.check(Math.abs(island.y + island.topInset) < 0.01 && Math.abs(island.pullHint) < 0.01, "Closed island must rest at the screen edge without a leftover lift");
                        root.check(playerContent.width === island.fullWidth - 32, "Island content must remain full-sized inside the clipped surface");
                        island.expanded = true;
                        break;
                    case 12:
                        root.check(island.expanded && island.visible && island.revealProgress > 0.99 && Math.abs(island.width - island.fullWidth) < 0.01 && Math.abs(island.height - island.expandedHeight) < 0.01, "Forcing the island open must settle at the expanded surface");
                        root.check(Math.abs(island.y + island.topInset) < 0.01 && island.contentStage > 0.99, "Open island must settle with content fully revealed");
                        console.log("TASKBAR TEST PASS");
                        Qt.quit();
                        break;
                    }
                    root.step++;
                    return;
                }

                if (Quickshell.env("TASKBAR_TEST_MODE") === "attachments") {
                    const scene = fullSceneLoader.item;
                    const panels = scene.interactionWrapper.panels;
                    const popup = panels.popouts;
                    const index = Math.floor(root.step / 5);
                    const phase = root.step % 5;
                    if (index >= root.hoverCases.length) {
                        console.log("TASKBAR TEST PASS");
                        Qt.quit();
                        return;
                    }
                    const entry = root.hoverCases[index];
                    const dashBg = root.findBackground(scene.contentItem, panels.dashboard);
                    const popupBg = root.findBackground(scene.contentItem, panels.popoutsWrapper);
                    if (phase === 0) {
                        Taskbar.style = "notches";
                        Taskbar.orientation = entry.orientation;
                        GlobalConfig.bar.persistent = true;
                        GlobalConfig.dashboard.scale = index % 2 === 0 ? 60 : 140;
                        scene.screenState.dashboard = true;
                    } else if (phase === 1) {
                        const dashboard = panels.dashboard;
                        const requestedScale = index % 2 === 0 ? 0.6 : 1.4;
                        root.check(dashboard.dashboardScale > 0 && dashboard.dashboardScale <= requestedScale + 0.001, `Dashboard scale must respect the requested size and screen bounds (case=${index}, actual=${dashboard.dashboardScale}, requested=${requestedScale}, config=${GlobalConfig.dashboard.scale}, screenConfig=${GlobalConfig.forScreen(scene.screen.name).dashboard.scale})`);
                        root.check(Math.abs(dashboard.fullWidth - dashboard.naturalWidth * dashboard.dashboardScale) < 0.01, "Dashboard background and input width must follow the scaled content");
                        root.check(dashboard.fullWidth <= panels.width + 0.01 && dashboard.height <= panels.height + 0.01, "Scaled dashboard must fit inside the screen");
                        root.check(dashboard.y === -dashboard.topInset, "Open dashboard must stay pinned to the top-centre instead of sliding down");
                        root.check(dashboard.surfaceRadius === Math.min(dashboard.height / 2, dashboard.maxSurfaceRadius) && dashBg.radius === dashboard.surfaceRadius, "Shared dashboard surface must follow the animated pill-to-card radius");
                        root.check(panels.dashboard.visible && dashBg.width === panels.dashboard.width, "Dashboard background must span its full width");
                        root.dashOpenHeight = dashboard.height;
                        root.check(dashBg.y < 0 && dashBg.y + dashBg.height >= panels.y + panels.dashboard.y + panels.dashboard.height - 1, "Dashboard must connect directly to the shell's top edge");
                        scene.screenState.dashboard = false;
                        popup.currentName = entry.name;
                        popup.hasCurrent = true;
                    } else if (phase === 2) {
                        root.check(dashBg.width === 0 && dashBg.height === 0, "Closed dashboard must leave no ghost background");
                        root.check(!panels.dashboard.visible && panels.dashboard.y === -panels.dashboard.topInset && panels.dashboard.height < root.dashOpenHeight, "Closed dashboard must settle hidden back at the pinned pill after its offscreen close lift");
                        root.check(popupBg.width > 0 && popupBg.height > 0, "Popout must have a background");
                        if (Taskbar.horizontal)
                            root.check(popupBg.y < 0 && popupBg.width === popup.width, `${entry.name}: top popout must attach to the shell across its full width`);
                        else
                            root.check(popupBg.x < 0 && popupBg.height === popup.height, `${entry.name}: left popout must attach to the shell across its full height`);
                        popup.close();
                    } else if (phase === 4) {
                        root.check(popupBg.width === 0 && popupBg.height === 0, `${entry.name}: closed popout must leave no ghost background`);
                    }
                    root.step++;
                    return;
                }

                if (Quickshell.env("TASKBAR_TEST_MODE") === "styles") {
                    const scene = fullSceneLoader.item;
                    const selector = root.find(settings, "taskbarStyle");
                    switch (root.step++) {
                    case 0:
                        root.check(Taskbar.style === "unified", "Unified must remain the default");
                        const unifiedStatus = root.find(scene.contentItem, "taskbarStatusIcons");
                        const unifiedEnd = unifiedStatus.mapToItem(scene.bar, unifiedStatus.width, unifiedStatus.height);
                        root.unifiedStatusInset = Taskbar.horizontal ? scene.bar.width - unifiedEnd.x : scene.bar.height - unifiedEnd.y;
                        root.check(Math.abs(root.unifiedStatusInset - Tokens.padding.large) <= 1, "Unified status icons must have an outer inset despite the legacy trailing power entry");
                        GlobalConfig.bar.clock.showDate = false;
                        selector.selected(settings.styleItems[1]);
                        root.find(settings, "taskbarCenterNotchSize").moved(320);
                        break;
                    case 1:
                    case 3: {
                        root.check(Taskbar.notched, "Nexus must switch to Three notches");
                        root.check(Taskbar.centerNotchSize === 320, "Nexus must update center notch size");
                        const realBar = scene.bar;
                        const status = root.find(scene.contentItem, "taskbarStatusIcons");
                        const statusEnd = status.mapToItem(realBar, status.width, status.height);
                        root.check(Math.abs((Taskbar.horizontal ? realBar.width - statusEnd.x : realBar.height - statusEnd.y) - root.unifiedStatusInset) <= 1, "Unified and Three notches must have identical status-group edge insets");
                        const clock = root.find(scene.contentItem, "taskbarClock");
                        root.check(clock && clock.showDate, "The center notch must show date and time");
                        root.check(!root.find(scene.contentItem, "taskbarActiveWindow"), "Notches must hide the active-window entry");
                        const center = clock.mapToItem(realBar, clock.width / 2, clock.height / 2);
                        root.check(Math.abs((Taskbar.horizontal ? center.x - realBar.width / 2 : center.y - realBar.height / 2)) < 2, "Clock notch must be centered on the screen axis");
                        const names = ["taskbarNotchStart", "taskbarNotchClock", "taskbarNotchStatus"];
                        let end = 0;
                        for (const name of names) {
                            const shape = root.find(scene.contentItem, name);
                            root.check(shape && shape.width > 0 && shape.height > 0, `${name} must have a background`);
                            const start = Taskbar.horizontal ? shape.x : shape.y;
                            root.check(start >= end, "Notch backgrounds must not overlap");
                            end = start + (Taskbar.horizontal ? shape.width : shape.height);
                            root.check(Taskbar.horizontal ? shape.y < 0 : shape.x < 0, "Each notch must extend behind the shell edge");
                            if (name === "taskbarNotchClock")
                                root.check((Taskbar.horizontal ? shape.width : shape.height) >= 319, "Center notch must honor its requested minimum length");
                        }
                        // Island side angle: 90° keeps straight walls, lower values
                        // taper the desktop-facing end through the native Blobs taper.
                        const notch = root.find(scene.contentItem, "taskbarNotchClock");
                        Taskbar.notchAngle = 70;
                        root.check(notch.taper > 0 && notch.taperStart > 0, "Island angle must taper the notch sides");
                        Taskbar.notchAngle = 90;
                        root.check(notch.taper === 0, "Straight island angle must disable the taper");
                        // Exercise the Nexus corner-rounding scale on the shell surface and
                        // notches; the check lands on the next step after config sync.
                        GlobalConfig.appearance.rounding.scale = 0;
                        if (root.step === 2)
                            Taskbar.orientation = "top";
                        else {
                            GlobalConfig.bar.persistent = false;
                            scene.bar.isHovered = false;
                        }
                        break;
                    }
                    case 2:
                        // Allow the orientation-dependent layouts to polish, then verify the
                        // corner-rounding scale reached the shell chrome and not just tokens.
                        root.check(scene.borderRounding === 0 && root.find(scene.contentItem, "taskbarNotchClock").radius === 0, "Corner rounding must square the shell corners and taskbar notches");
                        root.check(scene.interactionWrapper.panels.dashboard.maxSurfaceRadius === 0, "Corner rounding must square the dashboard surface");
                        root.check(root.find(scene.contentItem, "taskbarClock").radius === 0, "Corner rounding must square the taskbar entry pills");
                        GlobalConfig.appearance.rounding.scale = 1;
                        break;
                    case 4:
                        root.check(scene.borderRounding === 0 && root.find(scene.contentItem, "taskbarNotchClock").radius === 0, "Corner rounding must keep squaring the notches");
                        GlobalConfig.appearance.rounding.scale = 1;
                        root.check(!scene.bar.visible && scene.bar.notchRects.length === 0, "Auto-hide must hide the notch backgrounds too");
                        GlobalConfig.bar.persistent = true;
                        break;
                    case 5:
                        root.check(scene.bar.notchRects.length === 3, "Showing the taskbar must restore all notches");
                        root.check(scene.borderRounding === Config.border.rounding && scene.interactionWrapper.panels.dashboard.maxSurfaceRadius === 44, "Restoring corner rounding must restore the shell and dashboard radii");
                        root.check(root.find(scene.contentItem, "taskbarClock").radius > 0, "Restoring corner rounding must restore the taskbar entry pills");
                        root.find(settings, "taskbarCenterNotchSize").moved(1200);
                        bar.fullscreen = true;
                        break;
                    case 6: {
                        root.check(!bar.visible && bar.notchRects.length === 0, "Fullscreen must hide notches");
                        const rects = scene.bar.notchRects;
                        root.check(Taskbar.horizontal ? rects[0].x + rects[0].width < rects[1].x && rects[1].x + rects[1].width < rects[2].x : rects[0].y + rects[0].height < rects[1].y && rects[1].y + rects[1].height < rects[2].y, "An oversized center notch must leave gaps before adjacent notches");
                        root.find(settings, "taskbarCenterNotchSize").moved(320);
                        bar.fullscreen = false;
                        selector.selected(settings.styleItems[0]);
                        Taskbar.orientation = "left";
                        break;
                    }
                    case 7:
                        root.check(!Taskbar.notched && scene.bar.notchRects.length === 0, "Unified must remove the notch shapes");
                        root.check(!!root.find(scene.contentItem, "taskbarActiveWindow"), "Unified must restore the original entries");
                        root.check(!GlobalConfig.bar.clock.showDate && !root.find(scene.contentItem, "taskbarClock").showDate, "Switching styles must preserve the original date preference");
                        console.log("TASKBAR TEST PASS");
                        Qt.quit();
                    }
                    return;
                }

                if (["tint", "tint-load"].includes(Quickshell.env("TASKBAR_TEST_MODE"))) {
                    if (!ShellTint.loaded)
                        return;
                    if (Quickshell.env("TASKBAR_TEST_MODE") === "tint-load") {
                        const expected = JSON.parse(Quickshell.env("TINT_EXPECT") || '{"enabled":true,"colour":"#173f3b","strength":0.72}');
                        root.check(ShellTint.enabled === expected.enabled && ShellTint.colour === expected.colour && Math.abs(ShellTint.strength - expected.strength) < 0.0001, "Saved tint settings must restore safely");
                        console.log("TASKBAR TEST PASS");
                        Qt.quit();
                        return;
                    }
                    switch (root.step++) {
                    case 0:
                        root.check(!ShellTint.enabled, "Custom tint should be off by default");
                        GlobalConfig.bar.persistent = true;
                        for (const key of Object.keys(Colours.current).filter(key => /^(m3|term[0-9])/.test(key) && !key.endsWith("Changed")))
                            root.check(Qt.colorEqual(Colours.palette[key], Colours.sourcePalette[key]), `Untinted palette must preserve ${key}`);
                        root.tintBaseline = {
                            surface: Colours.current.m3surface,
                            primary: Colours.current.m3primary,
                            secondary: Colours.current.m3secondary,
                            shadow: Colours.current.m3shadow
                        };
                        root.nexusStack = PageComponents.pageComps[0].createObject(window.contentItem, {
                            nState: root.navigationState,
                            width: 800,
                            height: 600,
                            visible: false
                        });
                        break;
                    case 1:
                        root.find(root.nexusStack.currentItem, "shellColorsSettings").clicked();
                        break;
                    case 2:
                        root.check(root.nexusStack.currentItem.title === qsTr("Shell Colors"), "Nexus should expose the unified Shell Colors page");
                        root.find(root.nexusStack.currentItem, "shellTintColour").editingFinished("#173f3b");
                        root.find(root.nexusStack.currentItem, "shellTintStrength").moved(0.72);
                        break;
                    case 3: {
                        root.check(ShellTint.enabled && ShellTint.colour === "#173f3b" && ShellTint.strength === 0.72, "Nexus colour and strength edits must update the tint");
                        root.check(!Qt.colorEqual(Colours.palette.m3surface, root.tintBaseline.surface), "Tint must change the shell surface live");
                        root.check(Qt.colorEqual(Colours.current.m3surface, root.tintBaseline.surface), "Tint must not overwrite the source wallpaper palette");
                        root.check(Qt.colorEqual(Colours.palette.m3primary, root.tintBaseline.primary) && Qt.colorEqual(Colours.palette.m3secondary, root.tintBaseline.secondary), "Tint must preserve accent colours");
                        root.check(Qt.colorEqual(Colours.palette.m3shadow, root.tintBaseline.shadow), "Tint must not recolour shadows");
                        const status = root.find(window.contentItem, "taskbarStatusIcons");
                        root.check(Qt.colorEqual(status.color, Colours.tPalette.m3surfaceContainer), "Existing shell widgets should pick up the tinted palette automatically");
                        Colours.load(JSON.stringify({
                            name: "Tint test theme",
                            flavour: "test",
                            mode: "dark",
                            colours: { surface: "101820", primary: "ffb86b" }
                        }), false);
                        Colours.preview.m3surface = "#222222";
                        Colours.showPreview = true;
                        ShellTint.strength = 0;
                        break;
                    }
                    case 4:
                        root.check(Qt.colorEqual(Colours.palette.m3surface, Colours.preview.m3surface), "Zero strength should preserve wallpaper previews exactly");
                        Colours.showPreview = false;
                        ShellTint.setColour("#fff");
                        ShellTint.strength = 1;
                        break;
                    case 5:
                        root.check(ShellTint.colour === "#ffffff" && Qt.colorEqual(Colours.palette.m3surface, "#ffffff"), "Full strength should apply the selected background colour");
                        root.check(Qt.colorEqual(Colours.palette.m3primary, Colours.current.m3primary) && Colours.scheme === "Tint test theme", "Wallpaper scheme reloads should still update accents beneath the tint");
                        root.check(ShellTint.contrast(Colours.palette.m3onSurface, Colours.palette.m3surface) >= 4.5, "A light tint must retain readable foreground text");
                        root.check(root.nexusStack.currentItem.presets.length === 2, "Shell tint must expose exactly two presets");
                        root.nexusStack.currentItem.applyPreset(root.nexusStack.currentItem.presets.find(preset => preset.name === qsTr("VOID")));
                        root.check(ShellTint.voidMode && ShellTint.enabled, "The VOID preset must be independent of the custom tint toggle");
                        root.check(Qt.colorEqual(Colours.palette.m3surface, "#000000"), "The VOID preset should apply pure black at full strength");
                        GlobalConfig.appearance.transparency.enabled = true;
                        break;
                    case 6:
                        root.check(Number.isFinite(Colours.tPalette.m3surface.r) && Number.isFinite(Colours.tPalette.m3surfaceContainer.r), "Pure-black tint must be safe with transparency enabled");
                        root.check(Math.abs(Colours.tPalette.m3surface.a - Colours.transparency.base) < 0.01, "Tint must preserve the existing transparency setting");
                        root.find(root.nexusStack.currentItem, "shellTintRed").moved(0.5);
                        root.check(!ShellTint.voidMode && ShellTint.colour === "#800000", "Custom colour edits should leave the VOID preset");
                        root.check(!ShellTint.setColour("invalid") && ShellTint.colour === "#800000", "Invalid hex input must leave the colour unchanged");
                        ShellTint.strength = 2;
                        root.check(ShellTint.strength === 1, "Strength should clamp above one");
                        ShellTint.strength = -1;
                        root.check(ShellTint.strength === 0, "Strength should clamp below zero");
                        ShellTint.reset();
                        break;
                    case 7:
                        root.check(!ShellTint.enabled && Qt.colorEqual(Colours.palette.m3surface, Colours.current.m3surface), "Reset must restore the wallpaper-derived palette");
                        GlobalConfig.appearance.transparency.enabled = false;
                        ShellTint.setColour("#173f3b");
                        ShellTint.strength = 0.72;
                        break;
                    case 8:
                        root.nexusStack.destroy();
                        console.log("TASKBAR TEST PASS");
                        Qt.quit();
                    }
                    return;
                }

                if (["recorder", "recorder-load"].includes(Quickshell.env("TASKBAR_TEST_MODE"))) {
                    if (!RecorderSettings.loaded)
                        return;

                    if (Quickshell.env("TASKBAR_TEST_MODE") === "recorder-load") {
                        root.check(RecorderSettings.quality === "ultra" && RecorderSettings.codec === "h264" && RecorderSettings.frameRate === "display" && RecorderSettings.tune === "quality" && RecorderSettings.cursor, "Missing or invalid recorder settings must fall back to maximum-quality defaults");
                        root.check(RecorderSettings.unknownArgs.length === 0, "Invalid recorder args must not leak into rewritten settings");
                        console.log("TASKBAR TEST PASS");
                        Qt.quit();
                        return;
                    }

                    switch (root.step++) {
                    case 0:
                        root.check(RecorderSettings.quality === "medium" && RecorderSettings.codec === "hevc", "Saved quality and codec must load");
                        root.check(RecorderSettings.frameRate === "60" && RecorderSettings.tune === "performance", "Saved frame rate and tune must load");
                        root.check(!RecorderSettings.cursor, "Saved cursor preference must load");
                        root.check(RecorderSettings.resolution === "native", "Recorder resolution must always stay native");
                        root.check(RecorderSettings.unknownArgs.join(" ") === "-bm vbr", "Unrelated recorder arguments must be preserved");
                        root.check(!RecorderSettings.isDefault, "Saved settings should differ from the maximum-quality defaults");
                        root.nexusStack = PageComponents.pageComps[PageRegistry.pages.findIndex(page => page.id === "services")].createObject(window.contentItem, {
                            nState: root.navigationState,
                            width: 800,
                            height: 600,
                            visible: false
                        });
                        break;
                    case 1:
                        root.find(root.nexusStack.currentItem, "servicesRecorder").clicked(null);
                        break;
                    case 2: {
                        const page = root.nexusStack.currentItem;
                        root.check(page.title === qsTr("Screen recorder"), "Services should open the Screen recorder page");
                        root.check(root.find(page, "recorderResolution").value === qsTr("Native (maximum)"), "The recorder page must advertise native resolution");
                        root.check(!root.find(page, "recorderReset").disabled, "Reset should be available for non-default settings");
                        root.find(page, "recorderReset").clicked(null);
                        break;
                    }
                    case 3: {
                        const page = root.nexusStack.currentItem;
                        root.check(RecorderSettings.isDefault, "Reset must restore maximum-quality defaults");
                        root.check(root.find(page, "recorderQuality").active.text === qsTr("Ultra"), "The quality selector must follow the reset");
                        root.find(page, "recorderQuality").selected(page.qualityItems[1]);
                        root.find(page, "recorderCodec").selected(page.codecItems[2]);
                        root.find(page, "recorderFrameRate").selected(page.frameRateItems[1]);
                        root.find(page, "recorderTune").selected(page.tuneItems[1]);
                        RecorderSettings.setCursor(false);
                        break;
                    }
                    case 4: {
                        const page = root.nexusStack.currentItem;
                        root.check(RecorderSettings.quality === "high" && RecorderSettings.codec === "av1" && RecorderSettings.frameRate === "30" && RecorderSettings.tune === "performance" && !RecorderSettings.cursor, "Recorder selectors and cursor toggle must update the service");
                        root.check(!root.find(page, "recorderReset").disabled, "Changed settings should enable reset");
                        root.find(page, "recorderReset").clicked(null);
                        break;
                    }
                    case 5:
                        root.check(RecorderSettings.isDefault && root.find(root.nexusStack.currentItem, "recorderCursor").checked, "Reset must restore the cursor and all defaults");
                        root.nexusStack.destroy();
                        console.log("TASKBAR TEST PASS");
                        Qt.quit();
                    }
                    return;
                }

                if (Quickshell.env("TASKBAR_TEST_MODE") === "nexus") {
                    switch (root.step++) {
                    case 0: {
                        root.check(PageRegistry.pages.length === PageComponents.pageComps.length, "Nexus navigation and page components must remain aligned");
                        root.check(!PageRegistry.pages.some(page => [qsTr("Updates"), qsTr("Plugins")].includes(page.label)), "Empty Updates and Plugins pages should be removed");
                        root.check(new Set(PageRegistry.pages.map(page => page.id)).size === PageRegistry.pages.length, "Remaining Nexus pages should have unique stable IDs");
                        const index = PageRegistry.pages.findIndex(page => page.id === "panels");
                        root.check(index >= 0, "Nexus Panels category must remain registered");
                        root.nexusStack = PageComponents.pageComps[index].createObject(window.contentItem, {
                            nState: root.navigationState,
                            width: 800,
                            height: 600,
                            visible: false
                        });
                        root.check(!!root.nexusStack, "Nexus Panels navigation stack must load");
                        break;
                    }
                    case 1: {
                        const page = root.nexusStack.currentItem;
                        root.check(page.title === qsTr("Panels"), "Panels should remain the root page");
                        const labels = page.contentChild.children.filter(child => typeof child.text === "string").map(child => child.text);
                        root.check(!labels.includes(qsTr("Notification shade")) && !labels.includes(qsTr("Utilities")), "Moved settings must not remain separate Panels entries");
                        root.find(page, "panelsTaskbar").clicked(null);
                        break;
                    }
                    case 2:
                        root.check(root.nexusStack.currentItem.title === qsTr("Taskbar"), "Taskbar navigation should open the taskbar page");
                        root.find(root.nexusStack.currentItem, "taskbarNotificationShade").clicked(null);
                        break;
                    case 3:
                        root.check(root.nexusStack.depth === 3 && root.nexusStack.currentItem.title === qsTr("Notification shade"), "Notification shade must be nested beneath Taskbar");
                        root.navigationState.closeSubPage();
                        break;
                    case 4:
                        root.check(root.nexusStack.currentItem.title === qsTr("Taskbar"), "Back from the shade should return to Taskbar");
                        root.navigationState.closeSubPage();
                        break;
                    case 5:
                        root.check(root.nexusStack.currentItem.title === qsTr("Panels"), "Back from Taskbar should return to Panels");
                        root.find(root.nexusStack.currentItem, "panelsDashboard").clicked(null);
                        break;
                    case 6:
                        root.check(root.nexusStack.currentItem.title === qsTr("Dashboard"), "Dashboard navigation should remain intact");
                        root.check(!!root.find(root.nexusStack.currentItem, "weatherDataLicense"), "Weather provider and license must remain accessible in Nexus rather than cluttering the card");
                        root.check(root.find(root.nexusStack.currentItem, "dashboardScale").value === 100, "Dashboard scale must default to 100 percent");
                        root.find(root.nexusStack.currentItem, "dashboardScale").moved(90);
                        root.check(GlobalConfig.dashboard.scale === 90, "Nexus scale control must update dashboard preferences");
                        root.check(!root.find(root.nexusStack.currentItem, "dashboardUtilities"), "Dashboard must not link to the removed Utilities page");
                        break;
                    case 7:
                        root.check(root.nexusStack.depth === 2 && root.nexusStack.currentItem.title === qsTr("Dashboard"), "Dashboard card settings must live directly on Dashboard");
                        break;
                    case 8:
                        root.check(root.nexusStack.currentItem.title === qsTr("Dashboard"), "Back from Utilities should return to Dashboard");
                        root.check(root.find(root.nexusStack.currentItem, "dashboardScale").value === 90, "Dashboard scale must survive settings page navigation");
                        root.find(root.nexusStack.currentItem, "dashboardScaleReset").clicked(null);
                        root.check(GlobalConfig.dashboard.scale === 100, "Dashboard size reset must restore 100 percent");
                        root.check(!root.find(root.nexusStack.currentItem, "dashboardCalendarSettings"), "Calendar settings must not remain under Dashboard");
                        break;
                    case 9:
                        root.check(root.nexusStack.currentItem.title === qsTr("Dashboard"), "Removed modules must not create additional dashboard subpages");
                        break;
                    case 10:
                        root.check(root.nexusStack.currentItem.title === qsTr("Dashboard"), "Dashboard settings must remain accessible after cleanup");
                        root.navigationState.closeSubPage();
                        break;
                    case 11:
                        root.check(root.nexusStack.currentItem.title === qsTr("Panels"), "Back from Dashboard should return to Panels");
                        root.find(root.nexusStack.currentItem, "panelsAi").clicked(null);
                        break;
                    case 12: {
                        const overview = root.nexusStack.currentItem;
                        root.check(overview.title === qsTr("Sidebar") && !!root.find(overview, "sidebarLeftSettings") && !!root.find(overview, "sidebarRightSettings") && !!root.find(overview, "sidebarModulesSettings"), "Sidebar settings must expose Left, Right and centralized Modules");
                        const page = root.nexusStack.pages[13].createObject(window.contentItem, { nState: root.navigationState, width: 800, height: 600, visible: false });
                        const placement = root.find(page, "sidebarPlacement_ai");
                        placement.selected(page.placements[1]);
                        root.check(SidebarConfig.leftModules.includes("ai") && !SidebarConfig.enabledModules.includes("ai"), "Central module placement must move a module exclusively to the left");
                        placement.selected(page.placements[0]);
                        root.check(SidebarConfig.placement("ai") === "off", "Central placement must allow modules to be disabled");
                        placement.selected(page.placements[2]);
                        SidebarConfig.setDefault("right", "ai");
                        const sidePage = root.nexusStack.pages[12].createObject(window.contentItem, { nState: root.navigationState, width: 800, height: 600, visible: false });
                        root.find(sidePage, "sidebarHeightSetting").moved(900);
                        root.check(AiConfig.panelHeight === 900, "Nexus height control must configure the AI panel");
                        sidePage.destroy();
                        const approvalToggle = root.find(page, "aiAutoApproveSetting");
                        approvalToggle.checked = false;
                        approvalToggle.toggled();
                        root.check(!AiConfig.autoApproveTools, "Nexus must allow explicit approvals to be restored");
                        const selector = root.find(page, "aiProviderSetting");
                        root.check(selector.menuItems.length === 4, "AI settings must expose OpenCode, Codex, Claude Code and Ollama");
                        const effort = root.find(page, "aiEffortSetting");
                        effort.selected(page.efforts[3]);
                        root.check(AiConfig.opencodeEffort === "high", "Nexus must expose independent provider effort settings");
                        selector.selected(page.providers[3]);
                        root.check(AiConfig.ollamaEffort === "", "Other providers must retain their own default effort");
                        root.check(AiConfig.provider === "ollama", "Nexus provider selection must configure the sidebar backend");
                        AiConfig.ollamaModel = "test-local-model";
                        page.destroy();
                        root.navigationState.closeSubPage();
                        break;
                    }
                    case 13:
                        root.find(root.nexusStack.currentItem, "panelsAi").clicked(null);
                        break;
                    case 14:
                        root.check(AiConfig.provider === "ollama" && AiConfig.ollamaModel === "test-local-model", "AI provider/model preferences must survive page navigation");
                        root.check(AiConfig.panelHeight === 900 && !AiConfig.autoApproveTools, "AI height and approval preferences must survive page navigation");
                        root.nexusStack.destroy();
                        root.nexusStack = PageComponents.pageComps[PageRegistry.pages.findIndex(page => page.id === "about")].createObject(window.contentItem, {
                            nState: root.navigationState,
                            width: 800,
                            height: 600,
                            visible: false
                        });
                        break;
                    case 15: {
                        const about = root.nexusStack.currentItem;
                        root.check(root.find(about, "aboutShellName").text === "Orange OS", "About should show the Orange OS name");
                        root.check(root.find(about, "aboutShellVersion").text === "AYUSH_GOAT_V5", "About should show the custom release version");
                        root.check(root.find(about, "aboutShellSoftware").value === "AYUSH_GOAT_V5", "The software version should match the About heading");
                        root.check(typeof about.pluginCount === "undefined", "The unused fake plugin counter should be removed");
                        root.nexusStack.destroy();
                        root.nexusStack = PageComponents.pageComps[PageRegistry.pages.findIndex(page => page.id === "appearance")].createObject(window.contentItem, {
                            nState: root.navigationState,
                            width: 800,
                            height: 600,
                            visible: false
                        });
                        break;
                    }
                    case 16: {
                        const page = root.nexusStack.currentItem;
                        root.check(page.title === qsTr("Desktop & style"), "Appearance must remain the Desktop & style root");
                        root.check(!!root.find(page, "shellColorsSettings") && !!root.find(page, "interfaceSettings") && !!root.find(page, "desktopSettings"), "Appearance must expose Shell Colors, Interface and Desktop pages");
                        root.check(!root.find(page, "coloursSettings"), "The old standalone Colours entry must be removed");
                        root.find(page, "shellColorsSettings").clicked(null);
                        break;
                    }
                    case 17: {
                        const page = root.nexusStack.currentItem;
                        root.check(page.title === qsTr("Shell Colors"), "Appearance should open the unified Shell Colors page");
                        if (page.schemeEntries.length === 0) {
                            root.check(++root.colourWaitTicks < 10, "The scheme library must finish loading");
                            root.step--;
                            return;
                        }
                        root.colourWaitTicks = 0;
                        root.check(page.schemeEntries.length > 0, "The Shell Colors page must load schemes from the caelestia CLI");
                        const schemeNames = page.visibleSchemes.map(entry => entry.name);
                        root.check(["dynamic", "catppuccin", "nord", "everforest"].every(name => schemeNames.includes(name)), "The scheme library must expose the wallpaper default, Catppuccin, Nord and Everforest schemes");
                        root.check(page.visibleSchemes.every(entry => entry.name !== "dynamic" || entry.flavour === "default"), "The scheme library must keep only the default wallpaper-extracted flavour");
                        root.check(page.variantItems.length === 9, "The Shell Colors page must expose all nine Material 3 variants");
                        root.check(root.find(page, "coloursDarkMode").checked === !Colours.light, "The dark theme toggle must follow the active scheme");
                        root.check(page.presets.length === 2 && !!root.find(page, "shellTintEnabled"), "The Shell Colors page must also expose shell tint presets");
                        root.check(!root.find(page, "coloursRefresh") && !root.find(page, "coloursRandom") && !!root.find(page, "colorsReset"), "The scheme library must drop refresh/random in favour of Reset colors");
                        root.navigationState.closeSubPage();
                        break;
                    }
                    case 18: {
                        const page = root.nexusStack.currentItem;
                        root.check(page.title === qsTr("Desktop & style"), "Back from Shell Colors should return to Desktop & style");
                        root.find(page, "interfaceSettings").clicked(null);
                        break;
                    }
                    case 19: {
                        const page = root.nexusStack.currentItem;
                        root.check(page.title === qsTr("Interface"), "Appearance should open the Interface page");
                        const previousAnimScale = GlobalConfig.appearance.anim.durations.scale;
                        root.find(page, "interfaceRoundingScale").moved(120);
                        root.check(Math.abs(GlobalConfig.appearance.rounding.scale - 1.2) < 0.001, "Interface rounding must update the live scale");
                        root.find(page, "interfaceRoundingScale").moved(100);
                        root.find(page, "interfaceReset").clicked(null);
                        root.check(Math.abs(GlobalConfig.appearance.rounding.scale - 1) < 0.001, "Reset must restore interface scales");
                        GlobalConfig.appearance.anim.durations.scale = previousAnimScale;
                        root.navigationState.closeSubPage();
                        break;
                    }
                    case 20: {
                        const page = root.nexusStack.currentItem;
                        root.check(page.title === qsTr("Desktop & style"), "Back from Interface should return to Desktop & style");
                        root.find(page, "desktopSettings").clicked(null);
                        break;
                    }
                    case 21: {
                        const page = root.nexusStack.currentItem;
                        root.check(page.title === qsTr("Desktop"), "Appearance should open the Desktop page");
                        const previousClockScale = GlobalConfig.background.desktopClock.scale;
                        root.find(page, "desktopClockScale").moved(125);
                        root.check(Math.abs(GlobalConfig.background.desktopClock.scale - 1.25) < 0.001, "Desktop clock size must update");
                        GlobalConfig.background.desktopClock.scale = previousClockScale;
                        const toggle = root.find(page, "desktopVisualiserEnabled");
                        const previous = GlobalConfig.background.visualiser.enabled;
                        toggle.checked = !previous;
                        toggle.toggled();
                        root.check(GlobalConfig.background.visualiser.enabled === !previous, "Desktop visualiser visibility must update");
                        toggle.checked = previous;
                        toggle.toggled();
                        root.navigationState.closeSubPage();
                        break;
                    }
                    case 22:
                        root.check(root.nexusStack.currentItem.title === qsTr("Desktop & style"), "Back from Desktop should return to Desktop & style");
                        root.nexusStack.destroy();
                        root.nexusStack = PageComponents.pageComps[PageRegistry.pages.findIndex(page => page.id === "power")].createObject(window.contentItem, {
                            nState: root.navigationState,
                            width: 800,
                            height: 600,
                            visible: false
                        });
                        break;
                    case 23: {
                        const page = root.nexusStack.currentItem;
                        root.check(page.title === qsTr("Power & sleep"), "Power & sleep must remain the system root");
                        root.find(page, "powerLockScreen").clicked(null);
                        break;
                    }
                    case 24: {
                        const page = root.nexusStack.currentItem;
                        root.check(page.title === qsTr("Lock screen"), "Power & sleep should open the Lock screen page");
                        root.check(!!root.find(page, "lockFingerprint") && !!root.find(page, "lockFace"), "Lock screen must expose fingerprint and face unlock");
                        const toggle = root.find(page, "lockFingerprint");
                        const previous = GlobalConfig.lock.enableFprint;
                        toggle.checked = !previous;
                        toggle.toggled();
                        root.check(GlobalConfig.lock.enableFprint === !previous, "Fingerprint unlock must update");
                        toggle.checked = previous;
                        toggle.toggled();
                        root.navigationState.closeSubPage();
                        break;
                    }
                    case 25:
                        root.check(root.nexusStack.currentItem.title === qsTr("Power & sleep"), "Back from Lock screen should return to Power & sleep");
                        root.nexusStack.destroy();
                        root.nexusStack = PageComponents.pageComps[PageRegistry.pages.findIndex(page => page.id === "services")].createObject(window.contentItem, {
                            nState: root.navigationState,
                            width: 800,
                            height: 600,
                            visible: false
                        });
                        break;
                    case 26:
                        root.check(root.nexusStack.currentItem.title === qsTr("Services"), "Services must remain the shell services root");
                        root.find(root.nexusStack.currentItem, "servicesOsd").clicked(null);
                        break;
                    case 27: {
                        const page = root.nexusStack.currentItem;
                        root.check(page.title === qsTr("On-screen display"), "Services should open the On-screen display page");
                        const previousHideDelay = GlobalConfig.osd.hideDelay;
                        root.find(page, "osdHideDelay").moved(3000);
                        root.check(GlobalConfig.osd.hideDelay === 3000, "The OSD hide delay must update");
                        GlobalConfig.osd.hideDelay = previousHideDelay;
                        const previousPosition = GlobalConfig.osd.position;
                        const positionRow = root.find(page, "osdPosition");
                        positionRow.selected(positionRow.menuItems[1]);
                        root.check(GlobalConfig.osd.position === "center-bottom", "The OSD position must update");
                        GlobalConfig.osd.position = previousPosition;
                        root.nexusStack.destroy();
                        root.searchNavigation = null;
                        root.navigationState.navigationRequested.connect((page, subPages) => {
                            root.searchNavigation = { page, subPages };
                        });
                        root.searchNav = settingsNavigationFixture.createObject(window.contentItem, {
                            width: 320,
                            height: 560,
                            visible: false
                        });
                        root.navigationState.searchQuery = "history";
                        break;
                    }
                    case 28: {
                        const lockLink = PageRegistry.searchResults("lock screen").find(result => result.kind === "link" && result.pageId === "power" && result.subPages[0] === 1);
                        root.check(!!lockLink, "Search must deep-link to the Lock screen page");
                        root.check(!!root.searchNav, "The settings navigation search surface must load");
                        const result = root.find(root.searchNav, "settingsSearchResult");
                        root.check(!!result, "Search must render matching settings");
                        root.check(result.modelData.pageId === "panels" && result.modelData.subPages[0] === 2 && result.modelData.subPages[1] === 9, "History search must target the notification shade");
                        result.activate();
                        root.check(root.searchNavigation?.page === "panels", "Selecting a search result must request the target page");
                        root.check(root.searchNavigation?.subPages?.[0] === 2 && root.searchNavigation?.subPages?.[1] === 9, "Search results must preserve the nested page chain");
                        root.check(root.navigationState.searchQuery === "", "Selecting a search result must clear the query");
                        root.searchNav.destroy();
                        console.log("TASKBAR TEST PASS");
                        Qt.quit();
                    }
                    }
                    return;
                }

                if (Quickshell.env("TASKBAR_TEST_MODE") === "calendar") {
                    const scene = fullSceneLoader.item;
                    const interactions = scene.interactionWrapper;
                    const dashboard = interactions.panels.dashboard;
                    const calendar = root.find(scene.contentItem, "sidebarCalendar");
                    const notes = calendar ? root.find(calendar, "calendarNotes") : null;
                    if ((root.step === 1 || root.step === 14) && (!calendar || root.find(calendar, "calendarAgenda").count !== 2)) {
                        root.check(++root.calendarWaitTicks < 10, "The local iCal fixture and agenda model must finish loading");
                        return;
                    }
                    root.calendarWaitTicks = 0;
                    switch (root.step++) {
                    case 0:
                        Taskbar.orientation = "top";
                        GlobalConfig.sidebar.enabled = true;
                        GlobalConfig.dashboard.showOnHover = false;
                        GlobalConfig.launcher.showOnHover = false;
                        scene.screenState.dashboard = false;
                        scene.screenState.ai = false;
                        GlobalConfig.sidebar.showAgenda = true;
                        GlobalConfig.sidebar.showNotes = true;
                        SidebarConfig.assignModule("ai", "off");
                        SidebarConfig.assignModule("calendar", "right");
                        root.calendarIpc = calendarShortcuts.item.drawers;
                        root.check(!!root.calendarIpc, "The real drawer IPC handler must be available");
                        root.calendarIpc.toggle("utilitySidebar");
                        break;
                    case 1: {
                        root.check(!!calendar && scene.screenState.ai && !scene.screenState.dashboard, `Calendar IPC must open its sidebar without opening Dashboard (calendar=${!!calendar}, right=${scene.screenState.ai}, dashboard=${scene.screenState.dashboard})`);
                        const agenda = root.find(calendar, "calendarAgenda");
                        root.check(agenda.count === 2 && GoogleCalendar.events.length === 2, "The dashboard must display all-day and timed events from the isolated local iCal fixture, excluding cancelled events");
                        root.check(root.find(calendar, "calendarRefresh").visible, "A configured calendar must retain its refresh control");
                        const timed = GoogleCalendar.events.find(event => !event.allDay);
                        calendar.now = new Date((timed.start.getTime() + timed.end.getTime()) / 2);
                        notes.insert(0, root.calendarNote);
                        break;
                    }
                    case 2: {
                        root.check(CalendarNotes.text === root.calendarNote, "The calendar sidebar must save its scratchpad");
                        const agenda = root.find(calendar, "calendarAgenda");
                        const timedEntries = agenda.contentItem.children.filter(child => child.objectName === "calendarAgendaEvent" && !child.modelData.allDay);
                        root.check(timedEntries.every(child => child.ongoing === (child.modelData.start <= calendar.now && calendar.now < child.modelData.end)), "Instantiated sidebar events must retain correct current-event highlighting");
                        root.check(scene.screenState.ai, "Editing scratchpad text must not close its sidebar");
                        scene.screenState.ai = false;
                        break;
                    }
                    case 3:
                        root.check(!calendar && CalendarNotes.text === root.calendarNote, "Closing the sidebar must unload Calendar's view without losing its scratchpad");
                        root.calendarIpc.toggle("utilitySidebar");
                        break;
                    case 4:
                        root.check(notes.text === root.calendarNote, "The scratchpad must survive lazy tab unloading and reloading");
                        scene.screenState.ai = false;
                        break;
                    case 5:
                        root.check(!interactions.panels.rightSidebar.visible && CalendarNotes.text === root.calendarNote, "Closing the sidebar must preserve the scratchpad");
                        root.calendarIpc.toggle("utilitySidebar");
                        break;
                    case 6:
                        root.check(!!calendar && notes.text === root.calendarNote && root.calendarIpc.isOpen("utilitySidebar") === "1", "The legacy sidebar alias must select Calendar on its assigned side");
                        root.calendarIpc.toggle("utilitySidebar");
                        break;
                    case 7:
                        root.check(!scene.screenState.ai && root.calendarIpc.isOpen("utilitySidebar") === "0", "The legacy sidebar alias must toggle its sidebar closed");
                        root.check(typeof interactions.inUtilitySidebarCorner === "undefined" && typeof interactions.panels.utilitySidebar === "undefined", "The obsolete bottom-right trigger and separate sidebar must be removed");
                        root.check(!scene.screenState.dashboard, "Hovering the former bottom-right corner must not reopen the calendar");
                        root.calendarIpc.toggle("utilitySidebar");
                        GlobalConfig.sidebar.showAgenda = false;
                        break;
                    case 8:
                        root.check(!root.find(calendar, "calendarAgenda").visible && notes.visible, `Sidebar agenda visibility must follow preferences (agenda=${root.find(calendar, "calendarAgenda").visible}, notes=${notes.visible}, open=${scene.screenState.ai}, selected=${calendar.selected}, showAgenda=${GlobalConfig.sidebar.showAgenda}, showNotes=${GlobalConfig.sidebar.showNotes})`);
                        GlobalConfig.sidebar.showAgenda = true;
                        GlobalConfig.sidebar.showNotes = false;
                        break;
                    case 9:
                        root.check(root.find(calendar, "calendarAgenda").visible && !notes.visible, "The existing notes visibility preference must remain independent of the agenda");
                        scene.screenState.ai = false;
                        SidebarConfig.assignModule("calendar", "off");
                        break;
                    case 10: {
                        root.check(!calendar && calendarShortcuts.item.dashboardTabIndex("calendar") === -1, "Calendar must have no dashboard tab or named dashboard mapping");
                        scene.screenState.dashboard = false;
                        root.calendarIpc.toggle("utilitySidebar");
                        root.check(!scene.screenState.ai && !scene.screenState.dashboard, "IPC must not open a disabled Calendar module");
                        SidebarConfig.assignModule("calendar", "right");
                        GlobalConfig.sidebar.showNotes = true;
                        break;
                    }
                    case 11:
                        // Let the native per-screen configuration mirror the
                        // preference changes before invoking a named shortcut.
                        root.calendarIpc.toggle("utilitySidebar");
                        break;
                    case 12:
                        root.check(scene.screenState.ai && !!calendar && notes.text === root.calendarNote, "Reassigning Calendar must restore its sidebar scratchpad");
                        GoogleCalendar._url = "";
                        GoogleCalendar._rawIcs = "";
                        break;
                    case 13:
                        root.check(root.find(calendar, "calendarAgenda").count === 0 && !root.find(calendar, "calendarRefresh").visible, "An unconfigured calendar must not display stale events or a refresh button");
                        root.check(root.find(calendar, "calendarEmptyMessage").text.includes("Nexus"), "The unconfigured state must point to the Calendar module's Nexus settings");
                        GoogleCalendar.refresh();
                        break;
                    case 14:
                        root.check(root.find(calendar, "calendarAgenda").count === 2, "Manual refresh must reload the original iCal source inside the dashboard");
                        calendar.closeRequested();
                        break;
                    case 15:
                        root.check(!scene.screenState.ai && CalendarNotes.text === root.calendarNote, "Escape must close the Calendar sidebar without erasing notes");
                        console.log("TASKBAR TEST PASS");
                        Qt.quit();
                    }
                    return;
                }

                if (Quickshell.env("TASKBAR_TEST_MODE") === "clock-center") {
                    const index = Math.floor(root.step / 3);
                    const phase = root.step % 3;
                    if (index >= root.clockCenterCases.length) {
                        console.log("TASKBAR TEST PASS");
                        Qt.quit();
                        return;
                    }
                    const entry = root.clockCenterCases[index];
                    if (phase === 0) {
                        Taskbar.orientation = "top";
                        Taskbar.style = entry.style;
                        // Exercise synthetic monitor widths without changing
                        // the desktop's real screen geometry or input region.
                        bar.width = entry.width;
                        GlobalConfig.bar.clock.showDate = true;
                        GlobalConfig.bar.workspaces.shown = 3;
                        GlobalConfig.services.useTwelveHourClock = false;
                    } else {
                        const clock = root.find(bar, "taskbarClock");
                        const center = clock.mapToItem(bar, clock.width / 2, clock.height / 2);
                        root.check(Math.abs(center.x - entry.width / 2) < 0.001, `${entry.style}/${entry.width}: clock/date must be at the exact screen midpoint, not between unequal side groups (${center.x})`);
                        if (Taskbar.notched) {
                            const range = clock.parent.parent.notchRanges[1];
                            root.check(Math.abs(range.start + range.length / 2 - entry.width / 2) < 0.001, `${entry.style}/${entry.width}: the clock's notch background must share the exact screen midpoint`);
                        }
                        const clockLeft = center.x - clock.width / 2;
                        const clockRight = center.x + clock.width / 2;
                        for (const name of ["taskbarLogo", "taskbarWorkspaces", "taskbarActiveWindow", "taskbarTray", "taskbarStatusIcons"]) {
                            const item = root.find(bar, name);
                            if (!item)
                                continue;
                            const left = item.mapToItem(bar, 0, 0).x;
                            const right = item.mapToItem(bar, item.width, 0).x;
                            root.check(right <= clockLeft || left >= clockRight, `${entry.style}/${entry.width}: ${name} must not overlap the centered clock/date`);
                        }
                        if (phase === 1) {
                            GlobalConfig.bar.workspaces.shown = 7;
                            GlobalConfig.services.useTwelveHourClock = true;
                        } else if (index === root.clockCenterCases.length - 1) {
                            // Leave the shared isolated state in its default
                            // style before the next integration test starts.
                            Taskbar.style = "unified";
                        }
                    }
                    root.step++;
                    return;
                }

                if (Quickshell.env("TASKBAR_TEST_MODE") === "hover") {
                    const scene = fullSceneLoader.item;
                    const interactions = scene.interactionWrapper;
                    const panel = interactions.panels.popoutsWrapper;
                    const popup = panel.content;
                    const realBar = scene.bar;
                    const index = Math.floor(root.step / 5);
                    const phase = root.step % 5;
                    if (index >= root.hoverCases.length) {
                        console.log("TASKBAR TEST PASS");
                        Qt.quit();
                        return;
                    }
                    const entry = root.hoverCases[index];
                    if (phase === 0) {
                        popup.close();
                        if (index === 0) {
                            scene.screenState.dashboard = false;
                            GlobalConfig.dashboard.showMedia = true;
                            GlobalConfig.dashboard.showDashboard = true;
                        }
                        Taskbar.orientation = entry.orientation;
                        GlobalConfig.notifs.shadeShowOnHover = true;
                        GlobalConfig.bar.persistent = index % 2 === 0;
                        realBar.isHovered = true;
                    } else if (phase === 1) {
                        if (index === 0) {
                            // Screen-scoped Config follows GlobalConfig asynchronously.
                            const dashboard = interactions.panels.dashboard;
                            dashboard.selectDefaultTab(true);
                            root.check(scene.screenState.dashboardTab === 0, "Playing media must default to the Media tab");
                            dashboard.selectDefaultTab(false);
                            root.check(scene.screenState.dashboardTab === 1, "Paused or absent media must default to Overview");
                            GlobalConfig.dashboard.showMedia = false;
                        }
                        if (entry.name !== "clock") {
                            if (Taskbar.horizontal) {
                                scene.screenState.ai = true;
                                root.check(scene.screenState.ai, "Right sidebar must be open before the status hover");
                            } else {
                                scene.screenState.leftSidebar = true;
                                root.check(scene.screenState.leftSidebar, "Left sidebar must be open before the status hover");
                            }
                        } else if (!Taskbar.horizontal) {
                            scene.screenState.leftSidebar = true;
                            root.check(scene.screenState.leftSidebar, "Left sidebar must be open before the calendar hover");
                        }
                        let icon;
                        if (entry.name === "clock" || entry.name === "notifications") {
                            icon = root.find(scene.contentItem, entry.name === "clock" ? "taskbarClock" : "taskbarNotifications");
                        } else {
                            const status = root.find(scene.contentItem, "taskbarStatusIcons");
                            icon = status.items.children.find(child => child.name === entry.name);
                        }
                        root.check(!!icon, `Missing hover-test icon ${entry.name}`);
                        if (entry.name === "clock" && realBar.horizontal) {
                            const center = icon.mapToItem(scene.contentItem, icon.width / 2, icon.height / 2);
                            root.check(Math.abs(center.x - scene.width / 2) <= 0.5, `Top clock/date must be centered on the screen in ${Taskbar.style} style: ${center.x} vs ${scene.width / 2}`);
                            for (const fraction of [0.01, 0.24, 0.26, 0.5, 0.74, 0.76, 0.99]) {
                                popup.close();
                                const point = icon.mapToItem(interactions, icon.width * fraction, icon.height / 2);
                                interactions.updatePopoutHover(point.x, point.y);
                                root.check(!popup.hasCurrent && !popup.anchorHovered, `Top clock: hovering must never open the calendar (${fraction})`);
                                root.check(!realBar.blocksDashboardHover(point.x, point.y), "The click-only top clock must not block dashboard hover");
                            }
                            GlobalConfig.dashboard.showOnHover = true;
                            const point = icon.mapToItem(interactions, icon.width / 2, icon.height / 2);
                            root.check(pointerEvents.mouseMove(icon, icon.width / 2, icon.height / 2, 0, Qt.NoButton, Qt.NoModifier), "Qt must deliver a local clock hover event");
                            if (interactions.inTopPanel(interactions.panels.dashboard, point.x, point.y))
                                root.check(scene.screenState.dashboard, "Hovering the clock inside the dashboard trigger must open the dashboard instead of the calendar");
                            for (const shouldOpen of [true, false, true]) {
                                root.check(pointerEvents.mouseClick(icon, icon.width / 2, icon.height / 2, Qt.LeftButton, Qt.NoModifier, 0), "Qt must deliver a local clock click");
                                root.check(popup.hasCurrent === shouldOpen, "Clicking the top clock must toggle the calendar");
                                if (shouldOpen)
                                    root.check(!scene.screenState.dashboard, "Opening the calendar by click must hide the dashboard");
                                else {
                                    interactions.updatePopoutHover(point.x, point.y);
                                    root.check(!popup.hasCurrent, "Hover must not reopen a calendar dismissed by click");
                                }
                            }
                            root.check(pointerEvents.mouseMove(icon, icon.width / 2 + 1, icon.height / 2, 0, Qt.NoButton, Qt.NoModifier), "Qt must deliver hover over the clicked-open calendar anchor");
                            root.check(!scene.screenState.dashboard, "Dashboard hover must not cover a calendar explicitly opened by click");
                        }
                        root.hoverAnchor = icon.mapToItem(interactions, icon.width / 2, icon.height / 2);
                        interactions.updatePopoutHover(root.hoverAnchor.x, root.hoverAnchor.y);
                        if (entry.name !== "clock") {
                            if (Taskbar.horizontal)
                                root.check(!scene.screenState.ai, `${entry.orientation}/${entry.name}: hovering a top status icon must close the right sidebar`);
                            else
                                root.check(!scene.screenState.leftSidebar, `${entry.orientation}/${entry.name}: hovering a left-bar status icon must close the left sidebar`);
                        } else if (!Taskbar.horizontal) {
                            root.check(!scene.screenState.leftSidebar, "Hovering the left-bar calendar must close the left sidebar");
                        }
                        // Status hovers are throttled: the intent is queued here and
                        // committed after the dwell. Clock/click paths open directly.
                        root.check(popup.hasCurrent || popup.pendingHoverName === entry.name,
                            `${entry.orientation}/${entry.name}: hover must queue a popout intent`);
                    } else if (phase === 2) {
                        root.check(popup.hasCurrent && popup.currentName === entry.name, `${entry.orientation}/${entry.name}: popout must be open after the hover dwell`);
                        if (entry.name !== "clock") {
                            const status = root.find(scene.contentItem, "taskbarStatusIcons");
                            const pill = root.find(status, "taskbarStatusHoverPill");
                            const highlighted = status.highlightedEntry;
                            root.check(!!highlighted && highlighted.name === entry.name, `${entry.orientation}/${entry.name}: the magnetic pill must stay on the hovered status cell`);
                            root.check(!!pill && pill.opacity > 0.99, `${entry.orientation}/${entry.name}: the hover pill must fade in behind the icon`);
                            const pos = highlighted.mapToItem(status, 0, 0);
                            root.check(!!pill && Math.abs(pill.x - pos.x) < 1 && Math.abs(pill.y - pos.y) < 1 && Math.abs(pill.width - highlighted.width) < 1 && Math.abs(pill.height - highlighted.height) < 1, `${entry.orientation}/${entry.name}: the pill must settle exactly on the hovered cell (pill=${pill ? `${pill.x},${pill.y} ${pill.width}x${pill.height}` : "none"}, cell=${pos.x},${pos.y} ${highlighted.width}x${highlighted.height})`);
                            if (Taskbar.horizontal)
                                root.check(panel.x >= -1 && panel.x + panel.width <= scene.width + 1, `${entry.orientation}/${entry.name}: top popout anchor must stay within the screen (${panel.x} + ${panel.width} of ${scene.width})`);
                            else
                                root.check(panel.y >= -1 && panel.y + panel.height <= scene.height + 1, `${entry.orientation}/${entry.name}: left popout anchor must stay within the screen`);

                            // The visible padding between cells must not be a
                            // hover dead zone: the neighbouring icon takes over.
                            const siblings = status.items.children.filter(child => child.visible && child.present);
                            const idx = siblings.indexOf(highlighted);
                            const neighbour = siblings[idx + 1] ?? siblings[idx - 1];
                            if (neighbour) {
                                const mid = {
                                    x: (highlighted.x + highlighted.width / 2 + neighbour.x + neighbour.width / 2) / 2,
                                    y: (highlighted.y + highlighted.height / 2 + neighbour.y + neighbour.height / 2) / 2
                                };
                                const gapPoint = status.items.mapToItem(interactions, mid.x, mid.y);
                                interactions.updatePopoutHover(gapPoint.x, gapPoint.y);
                                root.check(popup.hasCurrent && !!status.highlightedEntry, `${entry.orientation}/${entry.name}: the gap between status icons must keep a hover target and the menu open`);
                            }
                        }
                        // Walk every pixel from the icon through the bar padding.
                        // The old exact-icon hit test closed the popout here.
                        const start = realBar.horizontal ? root.hoverAnchor.y : root.hoverAnchor.x;
                        for (let distance = Math.ceil(start); distance < realBar.thickness; distance++) {
                            interactions.updatePopoutHover(realBar.horizontal ? root.hoverAnchor.x : distance, realBar.horizontal ? distance : root.hoverAnchor.y);
                            root.check(popup.hasCurrent && popup.anchorHovered, `${entry.orientation}/${entry.name}: padding must retain the icon's hover`);
                        }
                        const point = panel.mapToItem(interactions, panel.hoverWidth / 2, panel.hoverHeight / 2);
                        interactions.updatePopoutHover(point.x, point.y);
                        root.check(popup.hasCurrent && !popup.anchorHovered && popup.pointerInHoverRegion, `${entry.orientation}/${entry.name}: hover should transfer into the panel`);
                    } else if (phase === 3) {
                        root.check(popup.hasCurrent && realBar.visible, `${entry.orientation}/${entry.name}: popout and bar must remain open over the panel`);
                        const point = panel.mapToItem(interactions, panel.hoverWidth + 80, panel.hoverHeight + 80);
                        interactions.updatePopoutHover(point.x, point.y);
                        root.check(popup.hasCurrent, `${entry.orientation}/${entry.name}: leaving should allow a short handoff grace period`);
                    } else {
                        root.check(!popup.hasCurrent, `${entry.orientation}/${entry.name}: popout should close after leaving both icon and panel`);
                        if (entry.name !== "clock") {
                            const status = root.find(scene.contentItem, "taskbarStatusIcons");
                            // An auto-hidden bar unloads its content entirely,
                            // which is also a valid way for the pill to vanish.
                            if (status) {
                                root.check(!status.highlightedEntry, `${entry.orientation}/${entry.name}: magnetic pill must clear once the pointer leaves the icon and menu`);
                                const pill = root.find(status, "taskbarStatusHoverPill");
                                root.check(!!pill && pill.opacity < 0.01, `${entry.orientation}/${entry.name}: magnetic pill must fade out after leaving`);
                            }
                        }
                        if (!GlobalConfig.bar.persistent)
                            root.check(!realBar.visible, "An auto-hidden bar should collapse after its popout closes");
                    }
                    root.step++;
                    return;
                }

                if (Quickshell.env("TASKBAR_TEST_MODE") === "status-wide-hover") {
                    const scene = fullSceneLoader.item;
                    const interactions = scene.interactionWrapper;
                    const popup = interactions.panels.popoutsWrapper.content;
                    if (root.step === 0) {
                        Taskbar.orientation = "top";
                        GlobalConfig.bar.persistent = true;
                        scene.screenState.bar = true;
                        popup.close();
                        const status0 = root.find(scene.contentItem, "taskbarStatusIcons");
                        // A previous test may have left the bar auto-hidden;
                        // wait for its content to reload before injecting.
                        if (!status0)
                            return;
                        root.step++;
                        const layout0 = status0.items.children.find(c => c.name === "bluetooth").item.layout;
                        // Never depend on how many devices happen to be paired
                        // on the test machine: widen the Bluetooth cell with
                        // synthetic device glyphs to mimic several connected
                        // headphones/mice.
                        layout0.columns = 40;
                        const glyph = 'import QtQuick; import qs.components; MaterialIcon { fill: 1; text: "headphones"; color: "white" }';
                        for (let i = 0; i < 8; i++)
                            root.check(!!Qt.createQmlObject(glyph, layout0, `wideStatusGlyph${i}`), "The wide-status fixture must create device glyphs");
                        return;
                    }
                    if (root.step++ === 1)
                        return; // Let the layout settle with the new glyphs.

                    const status = root.find(scene.contentItem, "taskbarStatusIcons");
                    const bluetooth = status.items.children.find(child => child.name === "bluetooth");
                    root.check(!!bluetooth, "The wide-status fixture needs a Bluetooth cell");
                    const glyphs = bluetooth.item.layout.children.filter(child => child.fill === 1 && child.visible);
                    root.check(glyphs.length >= 8, "The Bluetooth cell must contain the synthetic device glyphs");
                    root.check(bluetooth.width > glyphs[0].width * 3, "The Bluetooth cell must be wider than a single status icon");

                    for (const device of glyphs) {
                        const point = device.mapToItem(interactions, device.width / 2, device.height / 2);
                        popup.close();
                        interactions.updatePopoutHover(point.x, point.y);
                        root.check(status.highlightedEntry === bluetooth, `Hovering any device glyph must target the Bluetooth cell (glyph x=${device.x})`);
                        root.check(popup.pendingHoverName === "bluetooth" || popup.currentName === "bluetooth", `Hovering any device glyph must queue the Bluetooth menu (glyph x=${device.x})`);
                    }

                    console.log("TASKBAR TEST PASS");
                    Qt.quit();
                    return;
                }

                if (Quickshell.env("TASKBAR_TEST_MODE") === "notes") {
                    const scene = fullSceneLoader.item;
                    const panel = scene.interactionWrapper.panels.ai;
                    switch (root.step++) {
                    case 0:
                        GlobalConfig.dashboard.showOnHover = false;
                        SidebarConfig.setModuleEnabled("notes", true);
                        SidebarConfig.setDefault("right", "notes");
                        AiConfig.panelWidth = 360;
                        scene.screenState.ai = true;
                        break;
                    case 1:
                        const notes = root.find(panel, "sidebarNotes");
                        root.check(!!notes, "Notes must load in the minimum-width sidebar");
                        const flick = root.find(notes, "notesFlick");
                        const content = root.find(notes, "notesContent");
                        root.check(!!flick && !!content, "Notes must expose its single scroll area");
                        root.check(flick.contentWidth <= flick.width + 1, `Notes must not need horizontal scrolling at 360px (content=${flick.contentWidth}, view=${flick.width})`);
                        for (const child of content.children) {
                            root.check(child.x >= -0.5 && child.x + child.width <= content.width + 0.5, `Notes child must stay inside the 360px sidebar (${child.x}+${child.width} of ${content.width})`);
                        }
                        const composerArea = root.find(notes, "notesComposerArea");
                        root.check(!!composerArea && composerArea.height >= flick.height * 0.4, `Notes composer must take almost half the panel height (${composerArea ? composerArea.height : "none"} of ${flick.height})`);
                        const tabHighlight = root.find(panel, "sidebarTabHighlight");
                        const notesTab = root.find(panel, "sidebarTab_notes");
                        root.check(!!tabHighlight && !!notesTab, "Sidebar module tabs must have a magnetic highlight");
                        root.check(Math.abs(tabHighlight.x - notesTab.x) < 1 && Math.abs(tabHighlight.width - notesTab.width) < 1, `The magnetic highlight must rest on the selected module tab (pill=${tabHighlight ? `${tabHighlight.x}+${tabHighlight.width}` : "none"}, tab=${notesTab ? `${notesTab.x}+${notesTab.width}` : "none"})`);
                        QuickNotes.draftText = "A plain note";
                        root.check(QuickNotes.saveDraft(), "Notes must save without a kind selector");
                        root.check(QuickNotes.entries.length === 1 && QuickNotes.entries[0].kind === "note", "Saved entries must be plain notes");
                        console.log("TASKBAR TEST PASS");
                        Qt.quit();
                        break;
                    }
                    return;
                }

                if (Quickshell.env("TASKBAR_TEST_MODE") === "notifications") {
                    const scene = fullSceneLoader.item;
                    const panels = scene.interactionWrapper.panels;
                    const popup = panels.popouts;
                    const realBar = scene.bar;
                    const realState = scene.screenState;
                    switch (root.step++) {
                    case 0:
                        Taskbar.orientation = "top";
                        GlobalConfig.bar.persistent = true;
                        root.sampleNotification = notificationFixture.createObject(root);
                        Notifs.list = [root.sampleNotification];
                        break;
                    case 1: {
                        root.check(panels.notifications.visible, "New-notification banner should still appear independently");
                        root.bannerPosition = panels.notifications.mapToItem(scene.contentItem, 0, 0);
                        const bell = root.find(scene.contentItem, "taskbarNotifications");
                        root.check(!!bell, "Existing bar configurations should gain a notification bell");
                        const status = root.find(scene.contentItem, "taskbarStatusIcons");
                        root.check(status.notificationIcon() === bell, "The notification bell must live inside the shared status-icon group");
                        const point = bell.mapToItem(realBar, bell.width / 2, bell.height / 2);
                        realBar.checkPopout(point.x, point.y);
                        break;
                    }
                    case 2: {
                        root.check(popup.notificationsOpen && realState.notifShade, "Hover should open the taskbar shade and synchronize drawer state");
                        root.check(!popup.notificationShortcutActive, "Hover must not grab keyboard focus");
                        root.check(!!root.find(scene.contentItem, "taskbarNotificationShade"), "The shade should render inside the shared taskbar popout");
                        const shade = root.find(scene.contentItem, "taskbarNotificationShade");
                        const shadeLayout = root.find(shade, "notificationShadeLayout");
                        root.check(shadeLayout.x === 0 && shadeLayout.y === 0 && shadeLayout.width === shade.width, "The notification shade must use shared popout padding without a second inner inset");
                        root.check(root.findBackground(scene.contentItem, panels.notifications).width === 0, "Hidden banners must not leave a ghost background in their old corner");
                        root.check(panels.popoutsWrapper.y === 0, "Top shade should attach below the taskbar");
                        const bg = root.findBackground(scene.contentItem, panels.popoutsWrapper);
                        root.check(bg.width >= popup.implicitWidth && bg.height >= popup.implicitHeight, "Shade background should cover the full content");
                        popup.close();
                        break;
                    }
                    case 3:
                        root.check(!realState.notifShade && panels.notifications.visible, "Closing the shade should restore the separate banner");
                        root.check(Notifs.notClosed.length === 1, "Opening the shade must not dismiss notification history");
                        Taskbar.orientation = "left";
                        break;
                    case 4: {
                        const bell = root.find(scene.contentItem, "taskbarNotifications");
                        const point = bell.mapToItem(realBar, bell.width / 2, bell.height / 2);
                        realBar.checkPopout(point.x, point.y);
                        break;
                    }
                    case 5:
                        root.check(popup.notificationsOpen && panels.popoutsWrapper.x === 0, "Left shade should attach to the taskbar and open rightwards");
                        root.check(Math.abs(panels.popoutsWrapper.y + panels.popoutsWrapper.height - panels.height) < 1, "Left notification shade must sit flush with the shell's inner bottom edge");
                        Notifs.list = [...Notifs.list, notificationFixture.createObject(root, {
                            notificationId: "taskbar-shade-test-2",
                            appName: "More taskbar tests",
                            popup: false
                        })];
                        break;
                    case 6:
                        root.check(Math.abs(panels.popoutsWrapper.y + panels.popoutsWrapper.height - panels.height) < 1, "Changing notification-list height must preserve the bottom attachment");
                        popup.currentName = "clock";
                        root.check(!realState.notifShade, "Switching to another popout must clear notification-shade state");
                        GlobalConfig.notifs.shadeEnabled = false;
                        break;
                    case 7:
                        root.check(!root.find(scene.contentItem, "taskbarNotifications"), "Disabling the shade should hide its taskbar bell");
                        GlobalConfig.notifs.shadeEnabled = true;
                        GlobalConfig.notifs.shadeShowOnHover = false;
                        popup.close();
                        break;
                    case 8: {
                        const bell = root.find(scene.contentItem, "taskbarNotifications");
                        const point = bell.mapToItem(realBar, bell.width / 2, bell.height / 2);
                        realBar.checkPopout(point.x, point.y);
                        root.check(!popup.notificationsOpen, "Disabling hover should leave the shade closed on hover");
                        realState.notifShade = true;
                        break;
                    }
                    case 9:
                        root.check(popup.notificationsOpen && popup.notificationShortcutActive, `Drawer IPC should open and pin the taskbar shade: open=${popup.notificationsOpen}, pin=${popup.notificationShortcutActive}, current=${popup.currentName}, hasCurrent=${popup.hasCurrent}, state=${realState.notifShade}`);
                        realState.notifShade = false;
                        GlobalConfig.bar.persistent = false;
                        realBar.isHovered = false;
                        break;
                    case 10:
                        root.check(!popup.notificationsOpen && !realBar.visible, "Closing a pinned shade should allow auto-hide again");
                        realState.notifShade = true;
                        break;
                    case 11:
                        root.check(popup.notificationsOpen && realBar.visible, "Opening via drawer IPC should reveal an auto-hidden taskbar");
                        realState.notifShade = false;
                        Taskbar.orientation = "top";
                        GlobalConfig.bar.persistent = true;
                        break;
                    case 12:
                        root.check(typeof scene.interactionWrapper.inNotifShadeCorner === "undefined", "The obsolete screen-corner trigger must be removed");
                        root.check(panels.notifications.visible, "New-notification banners should remain available after using the taskbar shade");
                        const position = panels.notifications.mapToItem(scene.contentItem, 0, 0);
                        root.check(position.x === root.bannerPosition.x && position.y === root.bannerPosition.y, "Banner placement must not move to the taskbar");
                        console.log("TASKBAR TEST PASS");
                        Qt.quit();
                    }
                    return;
                }

                if (Quickshell.env("TASKBAR_TEST_MODE") === "background") {
                    const scene = fullSceneLoader.item;
                    const panels = scene.interactionWrapper.panels;
                    const popup = panels.popouts;
                    if (root.step === 0) {
                        Taskbar.orientation = "top";
                    } else if (root.step === 1) {
                        popup.currentName = "clock";
                        popup.hasCurrent = true;
                    } else if (root.step === 5) {
                        popup.currentName = "clock";
                        popup.hasCurrent = true;
                    } else {
                        const bg = root.findBackground(scene.contentItem, panels.popoutsWrapper);
                        console.log(`BACKGROUND ${popup.currentName}: ${bg.width}x${bg.height}; content ${popup.width}x${popup.height}; implicit ${popup.implicitWidth}x${popup.implicitHeight}; current ${popup.current?.width}x${popup.current?.height}`);
                        root.check(popup.width >= popup.implicitWidth, "Popout wrapper is stuck narrower than its intrinsic content width");
                        root.check(popup.height >= popup.implicitHeight, "Popout wrapper is stuck shorter than its intrinsic content height");
                        root.check(bg.width >= popup.implicitWidth, "Popout background is narrower than its intrinsic content width");
                        root.check(bg.height >= popup.implicitHeight, "Popout background is shorter than its intrinsic content height");
                        if (root.step === 2 || root.step === 6) {
                            popup.currentName = "audio";
                        } else if (root.step === 3 || root.step === 7) {
                            popup.currentName = "network";
                        } else if (root.step === 4) {
                            Taskbar.orientation = "left";
                        } else {
                            console.log("TASKBAR TEST PASS");
                            Qt.quit();
                        }
                    }
                    root.step++;
                    return;
                }

                switch (root.step++) {
                case 0:
                    root.check(Taskbar.orientation === Quickshell.env("TASKBAR_EXPECT_INITIAL"), "Initial orientation/default is incorrect");
                    if (Quickshell.env("TASKBAR_TEST_MODE") === "load") {
                        root.check(Taskbar.style === (Quickshell.env("TASKBAR_EXPECT_STYLE") || "unified"), "Initial style/default is incorrect");
                        root.check(Taskbar.centerNotchSize === Number(Quickshell.env("TASKBAR_EXPECT_NOTCH_SIZE") || "0"), "Center notch size must restore safely");
                        root.check(Taskbar.notchAngle === Number(Quickshell.env("TASKBAR_EXPECT_ANGLE") || "90"), "Island side angle must clamp safely");
                        console.log("TASKBAR TEST PASS");
                        Qt.quit();
                        return;
                    }
                    root.find(settings, "taskbarOrientation").selected(settings.orientationItems[0]);
                    break;
                case 1:
                    root.check(!bar.horizontal && bar.width === bar.contentWidth && bar.height === window.height, "Left bar geometry is incorrect");
                    root.check(panelArea.x === bar.thickness && panelArea.y === GlobalConfig.border.thickness, "Left panel insets are incorrect");
                    root.check(root.find(window.contentItem, "taskbarClock").implicitHeight > root.find(window.contentItem, "taskbarClock").implicitWidth, "Left clock should be vertical");
                    root.find(settings, "taskbarOrientation").selected(settings.orientationItems[1]);
                    break;
                case 2: {
                    root.check(bar.horizontal && bar.width === window.width && bar.height === bar.contentWidth, `Top bar geometry is incorrect: ${bar.width}x${bar.height}, window ${window.width}x${window.height}, thickness ${bar.thickness}, expected ${bar.contentWidth}`);
                    root.check(panelArea.y === bar.thickness && panelArea.x === GlobalConfig.border.thickness, "Top panel insets are incorrect");
                    for (const name of ["taskbarClock", "taskbarWorkspaces", "taskbarActiveWindow", "taskbarStatusIcons"]) {
                        const widget = root.find(window.contentItem, name);
                        root.check(!!widget && widget.implicitWidth > widget.implicitHeight, `${name} should be horizontal: ${widget?.implicitWidth}x${widget?.implicitHeight}, horizontal ${widget?.horizontal}`);
                        root.check(widget.width >= widget.implicitWidth, `${name}'s background must cover its intrinsic width`);
                    }
                    const clock = root.find(window.contentItem, "taskbarClock");
                    const point = clock.mapToItem(bar, clock.width / 2, clock.height / 2);
                    root.check(Math.abs(point.x - bar.width / 2) <= 0.5, `Top clock/date must be exactly screen-centered: ${point.x} vs ${bar.width / 2}`);
                    root.check(!bar.blocksDashboardHover(point.x, 0), "The click-only top clock must leave screen-edge dashboard hover available");
                    root.check(root.find(settings, "taskbarOrientation").active === settings.orientationItems[1], "Nexus should show Top as selected");
                    const status = root.find(window.contentItem, "taskbarStatusIcons");
                    const bluetooth = status.items.children.find(child => child.name === "bluetooth")?.item;
                    root.check(bluetooth && bluetooth.layout.rows === 1, "Top Bluetooth devices must form one row in Unified style, not stack vertically");
                    root.check(bluetooth.height <= status.height, "Top status pill must fit the Bluetooth row");
                    const tray = root.find(window.contentItem, "taskbarTray");
                    root.check(tray.nonAnimHeight >= tray.layout.implicitHeight, "Top tray must reserve enough height for its icons");
                    if (tray.layout.implicitHeight > 0)
                        root.check(tray.layout.y >= 0 && tray.layout.y + tray.layout.height <= tray.height + 1, "Top tray icons must stay inside their clip after rotating");
                    root.check(status.parent.Layout.rightMargin === Tokens.padding.large, "Unified status icons must have trailing padding even with an unsupported power entry");
                    root.check(Math.abs(bar.width - status.mapToItem(bar, status.width, 0).x - Tokens.padding.large) <= 1, "Unified status icons must not stick to the screen's right edge");
                    bar.checkPopout(point.x, point.y);
                    root.check(!popouts.content.hasCurrent, "Hovering the top clock must leave the calendar closed");
                    root.check(pointerEvents.mouseClick(clock, clock.width / 2, clock.height / 2, Qt.LeftButton, Qt.NoModifier, 0), "Qt must deliver a local clock click");
                    break;
                }
                case 3:
                    root.check(popouts.content.hasCurrent && popouts.content.currentName === "clock", "Clicking the top clock did not open its popout");
                    root.check(popouts.y === 0 && popouts.height > 0, "Top popout should expand downwards");
                    root.check(popouts.x >= 0 && popouts.x + popouts.width <= panelArea.width, "Top popout should stay within the screen");
                    popouts.content.close();
                    GlobalConfig.bar.persistent = false;
                    break;
                case 4:
                    root.check(bar.height === GlobalConfig.border.thickness && !bar.visible, "Hidden top bar should collapse to the border");
                    bar.isHovered = true;
                    break;
                case 5:
                    root.check(bar.visible && bar.height === bar.contentWidth, "Hover should reveal the top bar");
                    bar.fullscreen = true;
                    break;
                case 6:
                    root.check(bar.thickness === 0 && !bar.visible, "Fullscreen should hide the bar");
                    bar.fullscreen = false;
                    GlobalConfig.bar.persistent = true;
                    Taskbar.orientation = "left";
                    break;
                case 7: {
                    root.check(!popouts.content.hasCurrent, "Changing orientation should dismiss stale popouts");
                    const battery = root.find(window.contentItem, "taskbarBatteryStatus");
                    const glyph = root.find(battery, "taskbarBatteryGlyph");
                    const percentage = root.find(battery, "taskbarBatteryPercentage");
                    root.check(Math.abs(glyph.x + glyph.width / 2 - battery.width / 2) < 1 && glyph.y === 0, "Battery glyph must recenter after Top → Left without restarting");
                    if (percentage.visible) {
                        root.check(Math.abs(percentage.x + percentage.width / 2 - battery.width / 2) < 1 && percentage.y === glyph.height, "Battery percentage must move below its glyph after Top → Left");
                        root.check(battery.width >= percentage.width, "Vertical battery must fit the percentage width");
                    }
                    const clock = root.find(window.contentItem, "taskbarClock");
                    const point = clock.mapToItem(bar, clock.width / 2, clock.height / 2);
                    bar.checkPopout(point.x, point.y);
                    break;
                }
                case 8:
                    root.check(popouts.content.hasCurrent && popouts.width > 0 && popouts.x === 0, "Left popout should expand rightwards");
                    root.check(popouts.y >= 0 && popouts.y + popouts.height <= panelArea.height, "Left popout should stay within the screen");
                    Taskbar.orientation = "invalid";
                    root.check(Taskbar.orientation === "left", "Invalid orientation should fall back to Left");
                    Taskbar.orientation = "top";
                    break;
                default:
                    console.log("TASKBAR TEST PASS");
                    Qt.quit();
                }
            } catch (error) {
                console.error(`TASKBAR TEST FAIL (step ${root.step}): ${error.message}`);
                Qt.quit();
            }
        }
    }
}
