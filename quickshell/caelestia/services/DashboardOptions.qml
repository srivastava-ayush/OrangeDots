pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.utils

// QML-only dashboard preferences that do not need a native plugin rebuild.
// Stored separately from shell.json like DashboardHover and Taskbar style.
Singleton {
    id: root

    readonly property list<string> mediaSourceStyles: ["tabs", "dropdown"]

    // How the Media tab switches between MPRIS sources: Chrome-style tabs or
    // the compact dropdown above the artwork.
    property string mediaSourceStyle: "tabs"
    property bool loaded

    function safeMediaSourceStyle(value: var): string {
        const style = String(value ?? "");
        return root.mediaSourceStyles.includes(style) ? style : "tabs";
    }

    onMediaSourceStyleChanged: {
        const safe = root.safeMediaSourceStyle(mediaSourceStyle);
        if (mediaSourceStyle !== safe) {
            mediaSourceStyle = safe;
            return;
        }
        if (loaded)
            saveTimer.restart();
    }

    Timer {
        id: saveTimer

        interval: 200
        onTriggered: storage.setText(JSON.stringify({ mediaSourceStyle: root.mediaSourceStyle }))
    }

    FileView {
        id: storage

        path: `${Paths.state}/dashboard-options.json`
        printErrors: false
        onLoaded: {
            try {
                const settings = JSON.parse(text());
                if (settings.mediaSourceStyle !== undefined)
                    root.mediaSourceStyle = root.safeMediaSourceStyle(settings.mediaSourceStyle);
            } catch (error) {
                // Missing or invalid settings keep the default tabbed selector.
            }
            root.loaded = true;
        }
        onLoadFailed: root.loaded = true
    }
}
