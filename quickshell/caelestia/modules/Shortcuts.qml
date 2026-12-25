import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia
import Caelestia.Config
import qs.components
import qs.components.misc
import qs.services
import qs.modules.settings

Scope {
    id: root

    property bool launcherInterrupted
    readonly property alias drawers: drawers
    readonly property bool hasFullscreen: Hypr.focusedWorkspace?.toplevels.values.some(t => t.lastIpcObject.fullscreen > 1) ?? false

    function activeScreenState(): ScreenState {
        return ShellState.forActive();
    }

    function dashboardTabIndex(tab: string): int {
        // Mirrors the enabled-filtered tab order in dashboard/DashboardContent.qml.
        const screenState = root.activeScreenState();
        const conf = screenState ? GlobalConfig.forScreen(screenState.modelData.name) : GlobalConfig;
        const tabs = [
            ["media", conf.dashboard.showMedia],
            ["dashboard", conf.dashboard.showDashboard],
            ["performance", conf.dashboard.showPerformance],
            ["phone", true]
        ];
        return tabs.filter(t => t[1]).findIndex(t => t[0] === tab);
    }

    function openLauncherAt(query: string, attempts: int): void {
        const screenState = root.activeScreenState();
        screenState.launcher = true;

        const search = ShellState.componentsForActive()?.find("launcherSearch");
        if (search)
            search.text = query;
        else if (attempts > 0)
            Qt.callLater(() => root.openLauncherAt(query, attempts - 1));
    }

    // Single entry point for opening/closing Nexus. Used by the global
    // shortcut and the IPC handler so both behave identically.
    function toggleNexus(): void {
        if (SettingsWindows.windowOpen) {
            SettingsWindows.closeWindow();
            return;
        }
        const fallbackScreen = Quickshell.screens[0];
        const comps = ShellState.componentsForActive()
            ?? (fallbackScreen ? ShellState.componentsFor(fallbackScreen) : null);
        const popouts = comps?.panels?.popouts;
        // Nexus lives in the detached popout overlay, which never sets
        // hasCurrent; detachedMode is the reliable open indicator.
        if (popouts?.detachedMode === "any") {
            popouts.close();
            return;
        }
        // The overlay may be open on another monitor; close that instance
        // instead of opening a second one.
        const openElsewhere = Quickshell.screens
            .map(screen => ShellState.componentsFor(screen)?.panels?.popouts)
            .find(p => p?.detachedMode === "any");
        if (openElsewhere) {
            openElsewhere.close();
            return;
        }
        SettingsWindows.create();
    }

    // In-shell equivalents of the `drawers` IPC commands used by the compositor
    // binds. Calling them directly avoids spawning the orangeos CLI (and its
    // Python startup) on every key press, so the UI reacts immediately.
    function toggleDrawer(name: string): void {
        drawers.toggle(name);
    }

    function setDashboardTab(tab: string): void {
        drawers.setTab(tab);
    }

    function toggleDashboard(): void {
        if (root.hasFullscreen)
            return;
        const screenState = root.activeScreenState();
        screenState.dashboard = !screenState.dashboard;
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "nexus"
        description: "Open nexus"
        onPressed: root.toggleNexus()
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "showall"
        description: "Toggle launcher, dashboard and osd"
        onPressed: {
            if (root.hasFullscreen)
                return;
            const v = root.activeScreenState();
            v.launcher = v.dashboard = v.osd = !(v.launcher || v.dashboard || v.osd);
        }
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "dashboard"
        description: "Toggle dashboard"
        onPressed: root.toggleDashboard()
        // Also wired to released: SUPER+ALT taps are release binds, and a
        // release bind only emits the released event.
        onReleased: root.toggleDashboard()
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "session"
        description: "Toggle session menu"
        onPressed: {
            if (root.hasFullscreen)
                return;
            const screenState = root.activeScreenState();
            screenState.session = !screenState.session;
        }
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "rightSidebar"
        description: "Toggle right sidebar"
        onPressed: root.toggleDrawer("rightSidebar")
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "leftSidebar"
        description: "Toggle left sidebar"
        onPressed: root.toggleDrawer("leftSidebar")
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "emoji"
        description: "Toggle emoji picker"
        onPressed: root.toggleDrawer("emoji")
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "clipboard"
        description: "Toggle clipboard history"
        onPressed: root.toggleDrawer("clipboard")
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "barPersistent"
        description: "Toggle taskbar always visible"
        onPressed: drawers.toggleBarPersistent()
        // Tapped SUPER+SHIFT is a release bind.
        onReleased: drawers.toggleBarPersistent()
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "barStyle"
        description: "Cycle taskbar style"
        onPressed: drawers.cycleBarStyle()
        // SUPER+SHIFT+T is a release bind so the T+O chord doesn't cycle too.
        onReleased: drawers.cycleBarStyle()
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "barOrientation"
        description: "Toggle taskbar orientation"
        onPressed: drawers.toggleBarOrientation()
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "gameMode"
        description: "Toggle game mode"
        onPressed: GameMode.enabled = !GameMode.enabled
    }

    // Direct dashboard tab shortcuts: mirror `drawers setTab` without the CLI.
    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "dashboardTabMedia"
        description: "Open dashboard media tab"
        onPressed: root.setDashboardTab("media")
        // SUPER+ALT+1..4 are release binds (shared with the alt-tap toggle).
        onReleased: root.setDashboardTab("media")
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "dashboardTabDashboard"
        description: "Open dashboard overview tab"
        onPressed: root.setDashboardTab("dashboard")
        onReleased: root.setDashboardTab("dashboard")
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "dashboardTabPerformance"
        description: "Open dashboard performance tab"
        onPressed: root.setDashboardTab("performance")
        onReleased: root.setDashboardTab("performance")
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "dashboardTabPhone"
        description: "Open dashboard phone tab"
        onPressed: root.setDashboardTab("phone")
        onReleased: root.setDashboardTab("phone")
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "launcher"
        description: "Toggle launcher"
        onPressed: root.launcherInterrupted = false
        onReleased: {
            if (!root.launcherInterrupted && !root.hasFullscreen) {
                const screenState = root.activeScreenState();
                screenState.launcher = !screenState.launcher;
            }
            root.launcherInterrupted = false;
        }
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "launcherInterrupt"
        description: "Interrupt launcher keybind"
        onPressed: root.launcherInterrupted = true
    }

    // Escape hatch for Blackout: while the panels are in DPMS off, this global
    // shortcut still fires (HYPRLAND processes input with the display off) and
    // restores the display state.
    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "blackout"
        description: "Toggle blackout"
        onPressed: Blackout.enabled = !Blackout.enabled
    }

    IpcHandler {
        id: drawers

        function cycleBarStyle(): void {
            Taskbar.cycleStyle();
        }

        function toggleBarOrientation(): void {
            Taskbar.orientation = Taskbar.horizontal ? "left" : "top";
        }

        function toggleBarPersistent(): void {
            GlobalConfig.bar.persistent = !GlobalConfig.bar.persistent;
            if (!GlobalConfig.bar.persistent)
                root.activeScreenState().bar = false;
        }

        function toggle(drawer: string): void {
            if (drawer === "rightSidebar") drawer = "ai";
            if (list().split("\n").includes(drawer)) {
                if (root.hasFullscreen && ["launcher", "session", "dashboard", "ai", "leftSidebar", "notifShade", "utilitySidebar", "emoji", "clipboard"].includes(drawer))
                    return;
                const screenState = root.activeScreenState();
                if (drawer === "ai" && !SidebarConfig.layout.enabled)
                    return;
                if (drawer === "leftSidebar" && !SidebarConfig.leftLayout.enabled) return;
                if (drawer === "utilitySidebar") {
                    // Preserve the old IPC name without retaining a Calendar
                    // dashboard tab: open its assigned sidebar module instead.
                    const side = SidebarConfig.placement("calendar");
                    if (side === "off" || !SidebarConfig.layoutFor(side).enabled) return;
                    const panel = ShellState.componentsFor(screenState.modelData)?.panels?.[side === "left" ? "leftSidebar" : "rightSidebar"];
                    if (!panel) return;
                    const key = side === "left" ? "leftSidebar" : "ai";
                    const wasOpen = screenState[key] && panel.selectedModule === "calendar";
                    panel.selectedModule = "calendar";
                    screenState[key] = !wasOpen;
                } else {
                    // Pickers are modal; dismiss the other drawers first.
                    if (drawer === "emoji" && !screenState.emoji) {
                        screenState.launcher = false;
                        screenState.dashboard = false;
                        screenState.session = false;
                        screenState.clipboard = false;
                    }
                    if (drawer === "clipboard" && !screenState.clipboard) {
                        screenState.launcher = false;
                        screenState.dashboard = false;
                        screenState.session = false;
                        screenState.emoji = false;
                    }
                    screenState[drawer] = !screenState[drawer];
                }
            } else {
                console.warn(lc, `Drawer "${drawer}" does not exist`);
            }
        }

        function list(): string {
            const screenState = root.activeScreenState();
            return [...Object.keys(screenState).filter(k => typeof screenState[k] === "boolean"), "rightSidebar", "utilitySidebar"].join("\n");
        }

        function isOpen(drawer: string): string {
            if (drawer === "rightSidebar") drawer = "ai";
            const screenState = root.activeScreenState();
            if (drawer === "utilitySidebar") {
                const side = SidebarConfig.placement("calendar");
                if (side === "off") return "0";
                const panel = ShellState.componentsFor(screenState.modelData)?.panels?.[side === "left" ? "leftSidebar" : "rightSidebar"];
                return screenState[side === "left" ? "leftSidebar" : "ai"] && panel?.selectedModule === "calendar" ? "1" : "0";
            }
            if (typeof screenState[drawer] !== "boolean")
                return "unknown";
            return screenState[drawer] ? "1" : "0";
        }

        function setTab(tab: string): void {
            const index = root.dashboardTabIndex(tab);
            if (index === -1) {
                console.warn(lc, `Dashboard tab "${tab}" does not exist`);
                return;
            }
            if (root.hasFullscreen)
                return;
            const screenState = root.activeScreenState();
            screenState.dashboard = true;
            screenState.dashboardTab = index;
        }

        target: "drawers"
    }

    IpcHandler {
        function open(): void {
            SettingsWindows.create();
        }

        function toggle(): void {
            root.toggleNexus();
        }

        target: "nexus"
    }

    IpcHandler {
        function pick(): void {
            if (root.hasFullscreen)
                return;
            root.openLauncherAt(`${GlobalConfig.launcher.actionPrefix}wallpaper `, 10);
        }

        target: "wallpapers"
    }

    IpcHandler {
        function info(title: string, message: string, icon: string): void {
            Toaster.toast(title, message, icon, Toast.Info);
        }

        function success(title: string, message: string, icon: string): void {
            Toaster.toast(title, message, icon, Toast.Success);
        }

        function warn(title: string, message: string, icon: string): void {
            Toaster.toast(title, message, icon, Toast.Warning);
        }

        function error(title: string, message: string, icon: string): void {
            Toaster.toast(title, message, icon, Toast.Error);
        }

        target: "toaster"
    }

    LoggingCategory {
        id: lc

        name: "caelestia.qml.shortcuts"
        defaultLogLevel: LoggingCategory.Info
    }
}
