pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config
import qs.utils

Singleton {
    id: root

    // Keep this QML-only so changing the bar edge/style needs no native plugin rebuild.
    property string orientation: "left"
    readonly property bool horizontal: orientation === "top"
    property string style: "unified"
    readonly property bool centerOnly: style === "center"
    readonly property bool notched: style === "notches" || centerOnly
    // Minimum main-axis length in logical pixels; zero sizes to the clock.
    property int centerNotchSize: 0
    // Angle in degrees between each notch island's side wall and the screen edge.
    // 90 keeps the original straight walls; lower values slant the desktop-facing
    // end inward, tapering the island. QML-only state like the bar style.
    property int notchAngle: 90
    readonly property real notchTaperSlope: notchAngle >= 90 ? 0 : 1 / Math.tan(notchAngle * Math.PI / 180)
    property bool loaded

    // Radius for the bar's pill-shaped entries (workspaces, clock, tray,
    // status icons...). Rounding.full is a sentinel (INT_MAX) and ignores the
    // Nexus corner-rounding scale, so entries used to stay permanently round
    // while the shell frame followed the setting. Deriving from the scale
    // instead keeps a full pill at 100% and squares entries off as it drops
    // (Game Mode sets the scale to 0). `width`/`height` are the entry's size.
    function entryRadius(width: real, height: real): real {
        return Math.min(width, height) / 2 * Math.min(1, Math.max(0, GlobalConfig.appearance.rounding.scale));
    }

    function cycleStyle(): void {
        const styles = ["unified", "notches", "center"];
        style = styles[(styles.indexOf(style) + 1) % styles.length];
    }

    onOrientationChanged: {
        if (orientation !== "left" && orientation !== "top") {
            orientation = "left";
            return;
        }
        if (loaded)
            saveTimer.restart();
    }

    onStyleChanged: {
        if (style !== "unified" && style !== "notches" && style !== "center") {
            style = "unified";
            return;
        }
        if (loaded)
            saveTimer.restart();
    }

    onCenterNotchSizeChanged: {
        const clamped = Math.max(0, Math.min(1200, centerNotchSize));
        if (centerNotchSize !== clamped) {
            centerNotchSize = clamped;
            return;
        }
        if (loaded)
            saveTimer.restart();
    }

    onNotchAngleChanged: {
        const clamped = Math.max(60, Math.min(90, notchAngle));
        if (notchAngle !== clamped) {
            notchAngle = clamped;
            return;
        }
        if (loaded)
            saveTimer.restart();
    }

    Timer {
        id: saveTimer

        interval: 200
        onTriggered: storage.setText(JSON.stringify({ orientation: root.orientation, style: root.style, centerNotchSize: root.centerNotchSize, notchAngle: root.notchAngle }))
    }

    FileView {
        id: storage

        path: `${Paths.state}/taskbar.json`
        printErrors: false
        onLoaded: {
            try {
                const settings = JSON.parse(text());
                if (settings.orientation === "left" || settings.orientation === "top")
                    root.orientation = settings.orientation;
                if (settings.style === "unified" || settings.style === "notches" || settings.style === "center")
                    root.style = settings.style;
                if (Number.isInteger(settings.centerNotchSize))
                    root.centerNotchSize = Math.max(0, Math.min(1200, settings.centerNotchSize));
                if (Number.isInteger(settings.notchAngle))
                    root.notchAngle = Math.max(60, Math.min(90, settings.notchAngle));
            } catch (error) {
                // Missing or invalid settings retain the default unified, left-edge bar.
            }
            root.loaded = true;
        }
        onLoadFailed: root.loaded = true
    }
}
