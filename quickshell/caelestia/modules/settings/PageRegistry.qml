
pragma Singleton

import QtQuick

QtObject {
    id: root

    readonly property list<var> pages: [
        // 1. Desktop & style
        {
            id: "appearance",
            label: qsTr("Desktop & style"),
            icon: "palette",
            description: qsTr("Wallpaper, shell colors, interface, desktop widgets"),
            category: "appearance",
            keywords: ["wallpaper", "background", "theme", "colour", "color", "colors", "scheme", "dark", "light", "tint", "transparency", "interface", "rounding", "spacing", "padding", "font", "animation", "desktop", "widgets", "clock", "visualiser", "visualizer", "appearance"]
        },

        // 2. Panels
        {
            id: "panels",
            label: qsTr("Panels"),
            icon: "dock_to_bottom",
            description: qsTr("Dashboard & utilities, taskbar & notifications, launcher, calendar"),
            category: "shell",
            keywords: ["panel", "dashboard", "taskbar", "bar", "launcher", "all apps", "favourite", "favorite", "hidden", "sidebar", "calendar", "notification", "shade", "tray", "status", "workspace", "clock", "active window"]
        },

        // 3. WiFi
        {
            id: "network",
            label: qsTr("WiFi"),
            icon: "wifi",
            description: qsTr("Wi-Fi, ethernet, VPN"),
            category: "connectivity",
            keywords: ["wifi", "wi-fi", "ethernet", "vpn", "network", "internet", "connection"]
        },

        // 4. Bluetooth
        {
            id: "bluetooth",
            label: qsTr("Bluetooth"),
            icon: "devices_other",
            description: qsTr("Bluetooth, pairing"),
            category: "connectivity",
            noFill: true,
            keywords: ["bluetooth", "device", "pair", "pairing", "headphones", "mouse", "keyboard"]
        },

        // 5. Audio
        {
            id: "audio",
            label: qsTr("Audio"),
            icon: "volume_up",
            description: qsTr("App volumes, sound devices"),
            category: "connectivity",
            keywords: ["audio", "sound", "volume", "speaker", "microphone", "output", "input"]
        },

        // 6. Power & Sleep
        {
            id: "power",
            label: qsTr("Power & sleep"),
            icon: "bedtime",
            description: qsTr("Idle timers, lock, suspend and hibernate"),
            category: "system",
            keywords: ["power", "sleep", "idle", "battery", "suspend", "hibernate", "lock", "screen", "fingerprint", "face", "howdy", "fprint"]
        },

        // 7. Services
        {
            id: "services",
            label: qsTr("Services"),
            icon: "build",
            description: qsTr("Poll intervals, lyrics backend, recorder, on-screen display"),
            category: "shell",
            keywords: ["service", "poll", "lyrics", "recorder", "record", "osd", "on-screen display", "volume", "brightness", "microphone", "notification", "gpu", "weather"]
        },

        // 8. Language & Region
        {
            id: "language",
            label: qsTr("Language & region"),
            icon: "globe",
            description: qsTr("UI language, display units"),
            category: "shell",
            keywords: ["language", "region", "locale", "units", "temperature", "celsius", "fahrenheit", "clock", "twelve", "24 hour"]
        },

        // 9. Apps
        {
            id: "apps",
            label: qsTr("Apps"),
            icon: "apps",
            description: qsTr("Default applications"),
            category: "shell",
            keywords: ["app", "application", "default", "terminal", "audio", "media", "file manager", "browser"]
        },

        // 10. About
        {
            id: "about",
            label: qsTr("About"),
            icon: "info",
            description: qsTr("Orange OS version and system information"),
            category: "about",
            keywords: ["about", "version", "system", "orange", "information", "release"]
        }
    ]

    // Deep links surfaced by the Nexus search. `subPages` is the chain of
    // stack indices opened below the top-level page.
    readonly property list<var> searchEntries: [
        {
            label: qsTr("Wallpapers"),
            description: qsTr("Browse and apply wallpapers"),
            icon: "wallpaper",
            trail: qsTr("Desktop & style"),
            page: "appearance",
            subPages: [1],
            keywords: ["wallpaper", "background", "image", "picture"]
        },
        {
            label: qsTr("Shell Colors"),
            description: qsTr("Scheme library, variant, dark or light mode, transparency, shell tint"),
            icon: "palette",
            trail: qsTr("Desktop & style"),
            page: "appearance",
            subPages: [3],
            keywords: ["shell", "colors", "colours", "tint", "background", "opacity", "transparency", "frosted", "scheme", "theme", "variant", "palette", "dark", "light", "material"]
        },
        {
            label: qsTr("Interface"),
            description: qsTr("Rounding, spacing, fonts, animation"),
            icon: "tune",
            trail: qsTr("Desktop & style"),
            page: "appearance",
            subPages: [4],
            keywords: ["interface", "rounding", "corner", "spacing", "padding", "font", "text", "animation", "deformation", "border", "smoothing"]
        },
        {
            label: qsTr("Desktop widgets"),
            description: qsTr("Material clock, weather, media, vinyl, battery and calendar widgets"),
            icon: "desktop_windows",
            trail: qsTr("Desktop & style"),
            page: "appearance",
            subPages: [5],
            keywords: ["desktop", "widgets", "clock", "visualiser", "visualizer", "audio", "bars", "weather", "media", "vinyl", "disc", "record", "player", "battery", "calendar", "shadow", "wallpaper", "blur", "stack", "position", "top", "center", "bottom"]
        },
        {
            label: qsTr("Desktop clock"),
            description: qsTr("Show, stack and style the desktop clock"),
            icon: "schedule",
            trail: qsTr("Desktop & style · Desktop widgets"),
            page: "appearance",
            subPages: [5, 6],
            keywords: ["clock", "desktop", "widget", "time", "date", "shadow", "blur", "position", "stack", "size"]
        },
        {
            label: qsTr("Audio visualiser"),
            description: qsTr("Show and style the wallpaper audio visualiser"),
            icon: "graphic_eq",
            trail: qsTr("Desktop & style · Desktop widgets"),
            page: "appearance",
            subPages: [5, 7],
            keywords: ["audio", "visualiser", "visualizer", "bars", "music", "desktop", "widget", "blur", "rounding", "spacing"]
        },
        {
            label: qsTr("Weather widget"),
            description: qsTr("Show and stack the desktop weather card"),
            icon: "partly_cloudy_day",
            trail: qsTr("Desktop & style · Desktop widgets"),
            page: "appearance",
            subPages: [5, 8],
            keywords: ["weather", "temperature", "forecast", "desktop", "widget", "position", "stack", "size"]
        },
        {
            label: qsTr("Media widget"),
            description: qsTr("Show and stack the now playing card"),
            icon: "music_note",
            trail: qsTr("Desktop & style · Desktop widgets"),
            page: "appearance",
            subPages: [5, 9],
            keywords: ["media", "music", "now playing", "spotify", "desktop", "widget", "position", "stack", "size"]
        },
        {
            label: qsTr("Vinyl widget"),
            description: qsTr("Show and stack the spinning now playing vinyl"),
            icon: "album",
            trail: qsTr("Desktop & style · Desktop widgets"),
            page: "appearance",
            subPages: [5, 12],
            keywords: ["vinyl", "disc", "record", "media", "music", "now playing", "player", "spotify", "desktop", "widget", "position", "stack", "size"]
        },
        {
            label: qsTr("Battery widget"),
            description: qsTr("Show and stack the desktop battery card"),
            icon: "battery_android_full",
            trail: qsTr("Desktop & style · Desktop widgets"),
            page: "appearance",
            subPages: [5, 10],
            keywords: ["battery", "charge", "power", "desktop", "widget", "position", "stack", "size"]
        },
        {
            label: qsTr("Calendar widget"),
            description: qsTr("Show and stack the desktop mini calendar"),
            icon: "calendar_month",
            trail: qsTr("Desktop & style · Desktop widgets"),
            page: "appearance",
            subPages: [5, 11],
            keywords: ["calendar", "date", "month", "desktop", "widget", "position", "stack", "size"]
        },
        {
            label: qsTr("Dashboard"),
            description: qsTr("Tabs, cards, weather, performance and hover area"),
            icon: "dashboard",
            trail: qsTr("Panels"),
            page: "panels",
            subPages: [1],
            keywords: ["dashboard", "weather", "performance", "card", "tab", "hover", "scale", "hot corner"]
        },
        {
            label: qsTr("Taskbar"),
            description: qsTr("Orientation, style, thickness and scroll actions"),
            icon: "dock_to_bottom",
            trail: qsTr("Panels"),
            page: "panels",
            subPages: [2],
            keywords: ["taskbar", "bar", "orientation", "notch", "thickness", "scroll", "persistent", "hover"]
        },
        {
            label: qsTr("Launcher"),
            description: qsTr("Launcher behaviour, display and search"),
            icon: "apps",
            trail: qsTr("Panels"),
            page: "panels",
            subPages: [3],
            keywords: ["launcher", "search", "apps", "fuzzy", "action prefix", "wallpaper"]
        },
        {
            label: qsTr("All apps"),
            description: qsTr("Browse installed apps, set favourites and hidden"),
            icon: "apps",
            trail: qsTr("Panels · Launcher"),
            page: "panels",
            subPages: [3, 15],
            keywords: ["app", "apps", "all apps", "application", "browse", "favourite", "favorite", "hidden", "install"]
        },
        {
            label: qsTr("Workspaces"),
            description: qsTr("Workspace indicators and window icons"),
            icon: "workspaces",
            trail: qsTr("Panels · Taskbar"),
            page: "panels",
            subPages: [2, 4],
            keywords: ["workspace", "indicator", "window", "icon", "taskbar", "scrolling"]
        },
        {
            label: qsTr("Active window"),
            description: qsTr("Window title display and popout"),
            icon: "web_asset",
            trail: qsTr("Panels · Taskbar"),
            page: "panels",
            subPages: [2, 5],
            keywords: ["active window", "title", "window", "taskbar", "popout"]
        },
        {
            label: qsTr("Tray"),
            description: qsTr("System tray icons"),
            icon: "widgets",
            trail: qsTr("Panels · Taskbar"),
            page: "panels",
            subPages: [2, 6],
            keywords: ["tray", "system tray", "icon", "taskbar"]
        },
        {
            label: qsTr("Status icons"),
            description: qsTr("Visible indicators and the notification bell"),
            icon: "signal_cellular_alt",
            trail: qsTr("Panels · Taskbar"),
            page: "panels",
            subPages: [2, 7],
            keywords: ["status", "icon", "indicator", "bell", "taskbar", "network", "bluetooth", "battery"]
        },
        {
            label: qsTr("Clock"),
            description: qsTr("Date, icon and background for the taskbar clock"),
            icon: "schedule",
            trail: qsTr("Panels · Taskbar"),
            page: "panels",
            subPages: [2, 8],
            keywords: ["clock", "time", "date", "taskbar", "format", "seconds"]
        },
        {
            label: qsTr("Notification shade"),
            description: qsTr("Status-group bell, hover popout and notification history"),
            icon: "notifications",
            trail: qsTr("Panels · Taskbar"),
            page: "panels",
            subPages: [2, 9],
            keywords: ["notification", "shade", "history", "bell", "popout", "hover", "taskbar"]
        },
        {
            label: qsTr("Sidebar"),
            description: qsTr("Left and right sidebars, shared modules and labels"),
            icon: "forum",
            trail: qsTr("Panels"),
            page: "panels",
            subPages: [10],
            keywords: ["sidebar", "panel", "left", "right", "modules", "labels", "calendar", "ai"]
        },
        {
            label: qsTr("Sidebar modules"),
            description: qsTr("Place modules on the left, right or disable them"),
            icon: "view_sidebar",
            trail: qsTr("Panels · Sidebar"),
            page: "panels",
            subPages: [10, 13],
            keywords: ["sidebar", "module", "placement", "left", "right", "calendar", "ai"]
        },
        {
            label: qsTr("Sidebar calendar"),
            description: qsTr("Calendar agenda, notes and visibility"),
            icon: "calendar_month",
            trail: qsTr("Panels · Sidebar · Modules"),
            page: "panels",
            subPages: [10, 13, 14],
            keywords: ["calendar", "agenda", "notes", "sidebar", "events", "ical"]
        },
        {
            label: qsTr("Notifications"),
            description: qsTr("Notification and toast behaviour"),
            icon: "notifications",
            trail: qsTr("Services"),
            page: "services",
            subPages: [1],
            keywords: ["notification", "toast", "timeout", "fullscreen", "history", "expire"]
        },
        {
            label: qsTr("Screen recorder"),
            description: qsTr("Resolution, quality, codec, frame rate and cursor"),
            icon: "screen_record",
            trail: qsTr("Services"),
            page: "services",
            subPages: [2],
            keywords: ["screen", "recorder", "record", "video", "codec", "quality", "frame rate", "cursor"]
        },
        {
            label: qsTr("On-screen display"),
            description: qsTr("Volume, brightness and microphone overlays"),
            icon: "volume_up",
            trail: qsTr("Services"),
            page: "services",
            subPages: [3],
            keywords: ["osd", "on-screen display", "overlay", "volume", "brightness", "microphone", "hide delay", "position", "edge", "bottom", "right"]
        },
        {
            label: qsTr("Lock screen"),
            description: qsTr("Background, fingerprint and face unlock"),
            icon: "lock",
            trail: qsTr("Power & sleep"),
            page: "power",
            subPages: [1],
            keywords: ["lock", "screen", "lock screen", "fingerprint", "face", "howdy", "fprint", "password", "wallpaper"]
        }
    ]

    function normalise(value: var): string {
        return String(value ?? "").toLowerCase();
    }

    function matches(entry: var, query: string): bool {
        const terms = root.normalise(query).trim().split(/\s+/).filter(term => term.length > 0);
        if (terms.length === 0)
            return true;

        const haystack = root.normalise(`${entry.label} ${entry.description ?? ""} ${(entry.keywords ?? []).join(" ")}`);
        return terms.every(term => haystack.includes(term));
    }

    function categoryLabel(category: string): string {
        switch (category) {
        case "appearance":
            return qsTr("Appearance");
        case "connectivity":
            return qsTr("Connectivity");
        case "system":
            return qsTr("System");
        case "shell":
            return qsTr("Shell");
        case "about":
            return qsTr("About");
        default:
            return qsTr("Settings");
        }
    }

    function searchResults(query: string): var {
        if (root.normalise(query).trim().length === 0)
            return [];

        const results = [];

        root.pages.forEach((entry, index) => {
            if (!root.matches(entry, query))
                return;

            results.push({
                kind: "page",
                pageId: entry.id,
                pageIdx: index,
                label: entry.label,
                description: entry.description,
                icon: entry.icon,
                trail: root.categoryLabel(entry.category)
            });
        });

        root.searchEntries.forEach(entry => {
            if (!root.matches(entry, query))
                return;

            results.push({
                kind: "link",
                pageId: entry.page,
                subPages: entry.subPages,
                label: entry.label,
                description: entry.description,
                icon: entry.icon,
                trail: entry.trail
            });
        });

        return results;
    }
}
