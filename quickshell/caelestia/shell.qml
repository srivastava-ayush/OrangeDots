//@ pragma Env QS_CRASHREPORT_URL=https://github.com/caelestia-dots/shell/issues/new?template=crash.yml
//@ pragma DefaultEnv QS_NO_RELOAD_POPUP=1
//@ pragma DefaultEnv QS_DROP_EXPENSIVE_FONTS=1
//@ pragma DefaultEnv QSG_RENDER_LOOP=threaded
//@ pragma DefaultEnv QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000

import "modules"
import "modules/desktop"
import "modules/background"
import "modules/screencapture"
import "modules/lockscreen"
import "modules/switcher"
import "modules/wallpaperswitcher"
import QtQuick
import Quickshell
import qs.services

ShellRoot {
    id: root

    settings.watchFiles: true

    Binding {
        target: ShellState
        property: "shellRoot"
        value: root
    }

    Binding {
        target: ShellState
        property: "wallpaperSwitcher"
        value: wallpaperSwitcher
    }

    GSFLoader {}
    ServiceLoader {}

    Background {}
    Desktop {}
    ScreenCapture {}
    LockScreen {
        id: lock
    }

    Connections {
        target: lock.lock
        function onLockedChanged(): void {
            if (lock.lock.locked)
                for (const screen of Quickshell.screens) {
                    ShellState.forScreen(screen).ai = false;
                    ShellState.forScreen(screen).leftSidebar = false;
                }
        }
    }

    ConfigToasts {}
    Shortcuts {}
    WindowSwitcher {
        blocked: lock.lock.locked
    }
    WallpaperSwitcher {
        id: wallpaperSwitcher
        blocked: lock.lock.locked
    }
    BatteryMonitor {}
    IdleMonitors {
        lock: lock
    }
}
