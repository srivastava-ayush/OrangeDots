pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.utils

// Lock screen background settings that only the QML side needs. The background
// source itself lives in the native config (`Config.lock.useWallpaper`); how
// strongly that image is blurred is a purely visual knob, so it is kept in its
// own state file and needs no native rebuild. Both sources — the screen capture
// and the desktop wallpaper — are blurred by the same amount.
Singleton {
    id: root

    property real backgroundBlur: 1
    property bool loaded

    readonly property real blurStrength: Math.max(0, Math.min(1, root.backgroundBlur))

    function reset(): void {
        root.backgroundBlur = 1;
    }

    onBackgroundBlurChanged: {
        const clamped = Math.max(0, Math.min(1, root.backgroundBlur));
        if (root.backgroundBlur !== clamped) {
            root.backgroundBlur = clamped;
            return;
        }
        if (root.loaded)
            saveTimer.restart();
    }

    Timer {
        id: saveTimer

        interval: 200
        onTriggered: storage.setText(JSON.stringify({ backgroundBlur: root.backgroundBlur }))
    }

    FileView {
        id: storage

        path: `${Paths.state}/lock-screen.json`
        printErrors: false
        onLoaded: {
            try {
                const settings = JSON.parse(storage.text());
                if (typeof settings.backgroundBlur === "number" && Number.isFinite(settings.backgroundBlur))
                    root.backgroundBlur = Math.max(0, Math.min(1, settings.backgroundBlur));
            } catch (error) {
                // Invalid or missing saved settings keep the fully blurred default.
            }
            root.loaded = true;
        }
        onLoadFailed: root.loaded = true
    }
}
