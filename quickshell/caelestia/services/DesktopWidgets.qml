pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.utils

// Settings for the Material desktop widgets. These live in their own JSON file
// (rather than the native Config singleton) so new widgets can be added without
// rebuilding the Caelestia QML plugin.
Singleton {
    id: root

    readonly property list<string> positions: [
        "top-left", "top-center", "top-right",
        "middle-left", "middle-center", "middle-right",
        "bottom-left", "bottom-center", "bottom-right"
    ]

    property bool weatherEnabled: false
    property string weatherPosition: "top-right"
    property real weatherScale: 1.0

    property bool mediaEnabled: false
    property string mediaPosition: "bottom-left"
    property real mediaScale: 1.0
    property bool mediaHideWhenIdle: false

    property bool batteryEnabled: false
    property string batteryPosition: "top-left"
    property real batteryScale: 1.0

    property bool calendarEnabled: false
    property string calendarPosition: "middle-right"
    property real calendarScale: 1.0

    property bool cardBackground: true
    property real cardOpacity: 0.84
    property bool cardBlur: false
    property bool cardShadow: true

    property bool loaded: false
    property bool loading: false

    // Transient arrange mode: double-click a desktop widget to drag it to a
    // new snap position. Kept out of toJson() so it never persists to disk.
    property string arrangingWidget: ""
    readonly property bool arranging: root.arrangingWidget.length > 0

    function toggleArrange(id: string): void {
        root.arrangingWidget = root.arrangingWidget === id ? "" : id;
    }

    function stopArrange(): void {
        root.arrangingWidget = "";
    }

    function safePosition(value: var, fallback: string): string {
        return root.positions.includes(String(value)) ? String(value) : fallback;
    }

    function safeScale(value: var): real {
        const n = Number(value);
        return Number.isFinite(n) ? Math.max(0.5, Math.min(2.0, n)) : 1.0;
    }

    function safeOpacity(value: var): real {
        const n = Number(value);
        return Number.isFinite(n) ? Math.max(0, Math.min(1, n)) : 0.84;
    }

    function toJson(): var {
        return {
            weather: {
                enabled: root.weatherEnabled,
                position: root.weatherPosition,
                scale: root.weatherScale
            },
            media: {
                enabled: root.mediaEnabled,
                position: root.mediaPosition,
                scale: root.mediaScale,
                hideWhenIdle: root.mediaHideWhenIdle
            },
            battery: {
                enabled: root.batteryEnabled,
                position: root.batteryPosition,
                scale: root.batteryScale
            },
            calendar: {
                enabled: root.calendarEnabled,
                position: root.calendarPosition,
                scale: root.calendarScale
            },
            cards: {
                background: root.cardBackground,
                opacity: root.cardOpacity,
                blur: root.cardBlur,
                shadow: root.cardShadow
            }
        };
    }

    function scheduleSave(): void {
        if (!root.loaded || root.loading)
            return;
        saveTimer.restart();
    }

    onWeatherEnabledChanged: scheduleSave()
    onWeatherPositionChanged: scheduleSave()
    onWeatherScaleChanged: scheduleSave()
    onMediaEnabledChanged: scheduleSave()
    onMediaPositionChanged: scheduleSave()
    onMediaScaleChanged: scheduleSave()
    onMediaHideWhenIdleChanged: scheduleSave()
    onBatteryEnabledChanged: scheduleSave()
    onBatteryPositionChanged: scheduleSave()
    onBatteryScaleChanged: scheduleSave()
    onCalendarEnabledChanged: scheduleSave()
    onCalendarPositionChanged: scheduleSave()
    onCalendarScaleChanged: scheduleSave()
    onCardBackgroundChanged: scheduleSave()
    onCardOpacityChanged: scheduleSave()
    onCardBlurChanged: scheduleSave()
    onCardShadowChanged: scheduleSave()

    Timer {
        id: saveTimer

        interval: 250
        onTriggered: settingsFile.setText(JSON.stringify(root.toJson(), null, 2))
    }

    FileView {
        id: settingsFile

        path: `${Paths.config}/desktop-widgets.json`
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            root.loading = true;
            try {
                const data = JSON.parse(text());
                const weather = data?.weather ?? {};
                const media = data?.media ?? {};
                const battery = data?.battery ?? {};
                const calendar = data?.calendar ?? {};
                const cards = data?.cards ?? {};

                root.weatherEnabled = Boolean(weather.enabled ?? false);
                root.weatherPosition = root.safePosition(weather.position, "top-right");
                root.weatherScale = root.safeScale(weather.scale);

                root.mediaEnabled = Boolean(media.enabled ?? false);
                root.mediaPosition = root.safePosition(media.position, "bottom-left");
                root.mediaScale = root.safeScale(media.scale);
                root.mediaHideWhenIdle = Boolean(media.hideWhenIdle ?? false);

                root.batteryEnabled = Boolean(battery.enabled ?? false);
                root.batteryPosition = root.safePosition(battery.position, "top-left");
                root.batteryScale = root.safeScale(battery.scale);

                root.calendarEnabled = Boolean(calendar.enabled ?? false);
                root.calendarPosition = root.safePosition(calendar.position, "middle-right");
                root.calendarScale = root.safeScale(calendar.scale);

                root.cardBackground = Boolean(cards.background ?? true);
                root.cardOpacity = root.safeOpacity(cards.opacity);
                root.cardBlur = Boolean(cards.blur ?? false);
                root.cardShadow = Boolean(cards.shadow ?? true);
            } catch (error) {
                console.warn("DesktopWidgets: unable to read desktop-widgets.json; using defaults");
            }
            root.loaded = true;
            root.loading = false;
        }
        onLoadFailed: {
            root.loaded = true;
            root.loading = false;
        }
    }
}
