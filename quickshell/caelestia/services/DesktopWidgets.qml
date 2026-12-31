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

    // Desktop widgets are arranged in three vertical stacks. Every widget picks
    // one stack and is laid out top-to-bottom inside it, so cards never overlap.
    readonly property list<string> stacks: ["left", "center", "right"]
    readonly property list<string> stackAlignments: ["top", "center", "bottom"]
    readonly property list<string> widgetIds: ["clock", "weather", "media", "vinyl", "battery", "calendar"]
    readonly property list<string> defaultOrder: ["clock", "weather", "media", "vinyl", "battery", "calendar"]

    // Shared widget width metrics. Every widget defaults to 100% of the
    // calendar card width (268 content + 2 * 28 extraLarge padding); per-widget
    // width factors scale from this reference.
    readonly property real baseContentWidth: 268
    readonly property real baseWidgetWidth: 324

    // Vertical alignment for each stack independently.
    property string leftStackAlignment: "bottom"
    property string centerStackAlignment: "bottom"
    property string rightStackAlignment: "bottom"

    // Global top-to-bottom order. Filtering this list by stack gives the order
    // of widgets inside each of the three stacks.
    property var order: ["clock", "weather", "media", "vinyl", "battery", "calendar"]

    property string clockStack: "center"
    property real clockWidth: 1.0

    property bool weatherEnabled: false
    property string weatherStack: "right"
    property real weatherScale: 1.0
    property real weatherWidth: 1.0

    property bool mediaEnabled: false
    property string mediaStack: "left"
    property real mediaScale: 1.0
    property real mediaWidth: 1.0
    property bool mediaHideWhenIdle: false

    property bool vinylEnabled: false
    property string vinylStack: "left"
    property real vinylScale: 1.0
    property real vinylWidth: 1.0
    property bool vinylHideWhenIdle: false

    property bool batteryEnabled: false
    property string batteryStack: "left"
    property real batteryScale: 1.0
    property real batteryWidth: 1.0

    property bool calendarEnabled: false
    property string calendarStack: "right"
    property real calendarScale: 1.0
    property real calendarWidth: 1.0

    property bool cardBackground: true
    property real cardOpacity: 0.84
    property bool cardBlur: false
    property bool cardShadow: true

    property bool loaded: false
    property bool loading: false

    // Transient arrange mode: double-click a desktop widget to drag it into a
    // stack or reorder it inside one. Kept out of toJson() so it never persists.
    property string arrangingWidget: ""
    readonly property bool arranging: root.arrangingWidget.length > 0

    function toggleArrange(id: string): void {
        root.arrangingWidget = root.arrangingWidget === id ? "" : id;
    }

    function stopArrange(): void {
        root.arrangingWidget = "";
    }

    function safeStack(value: var, fallback: string): string {
        return root.stacks.includes(String(value)) ? String(value) : fallback;
    }

    function safeAlignment(value: var, fallback: string): string {
        return root.stackAlignments.includes(String(value)) ? String(value) : fallback;
    }

    function legacyStack(value: var, fallback: string): string {
        const pos = String(value ?? "");
        if (pos.endsWith("-left"))
            return "left";
        if (pos.endsWith("-center"))
            return "center";
        if (pos.endsWith("-right"))
            return "right";
        return fallback;
    }

    function entryStack(entry: var, fallback: string): string {
        if (entry && entry.stack !== undefined)
            return root.safeStack(entry.stack, fallback);
        if (entry && entry.position !== undefined)
            return root.legacyStack(entry.position, fallback);
        return fallback;
    }

    function safeOrder(value: var): var {
        const result = [];
        if (Array.isArray(value)) {
            for (const item of value) {
                const id = String(item);
                if (root.widgetIds.includes(id) && !result.includes(id))
                    result.push(id);
            }
        }
        for (const id of root.defaultOrder) {
            if (!result.includes(id))
                result.push(id);
        }
        return result;
    }

    function stackAlignmentFor(stack: string): string {
        switch (stack) {
        case "left":
            return root.leftStackAlignment;
        case "right":
            return root.rightStackAlignment;
        default:
            return root.centerStackAlignment;
        }
    }

    function stackOf(id: string): string {
        switch (id) {
        case "clock":
            return root.clockStack;
        case "weather":
            return root.weatherStack;
        case "media":
            return root.mediaStack;
        case "vinyl":
            return root.vinylStack;
        case "battery":
            return root.batteryStack;
        case "calendar":
            return root.calendarStack;
        default:
            return "center";
        }
    }

    function setStack(id: string, stack: string): void {
        switch (id) {
        case "clock":
            root.clockStack = stack;
            break;
        case "weather":
            root.weatherStack = stack;
            break;
        case "media":
            root.mediaStack = stack;
            break;
        case "vinyl":
            root.vinylStack = stack;
            break;
        case "battery":
            root.batteryStack = stack;
            break;
        case "calendar":
            root.calendarStack = stack;
            break;
        }
    }

    // Move a widget into `stack`, inserting it before `beforeId` in the global
    // order (or at the end of the stack when `beforeId` is empty/missing).
    function moveWidget(id: string, stack: string, beforeId: string): void {
        const widget = String(id);
        if (!root.widgetIds.includes(widget))
            return;

        const nextStack = root.safeStack(stack, root.stackOf(widget));
        const nextOrder = root.order.filter(item => item !== widget);
        const target = String(beforeId ?? "");
        const index = target && target !== widget ? nextOrder.indexOf(target) : -1;
        if (index >= 0)
            nextOrder.splice(index, 0, widget);
        else
            nextOrder.push(widget);

        root.setStack(widget, nextStack);
        root.order = nextOrder;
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
            order: root.order,
            stacking: {
                left: root.leftStackAlignment,
                center: root.centerStackAlignment,
                right: root.rightStackAlignment
            },
            clock: {
                stack: root.clockStack,
                width: root.clockWidth
            },
            weather: {
                enabled: root.weatherEnabled,
                stack: root.weatherStack,
                scale: root.weatherScale,
                width: root.weatherWidth
            },
            media: {
                enabled: root.mediaEnabled,
                stack: root.mediaStack,
                scale: root.mediaScale,
                width: root.mediaWidth,
                hideWhenIdle: root.mediaHideWhenIdle
            },
            vinyl: {
                enabled: root.vinylEnabled,
                stack: root.vinylStack,
                scale: root.vinylScale,
                width: root.vinylWidth,
                hideWhenIdle: root.vinylHideWhenIdle
            },
            battery: {
                enabled: root.batteryEnabled,
                stack: root.batteryStack,
                scale: root.batteryScale,
                width: root.batteryWidth
            },
            calendar: {
                enabled: root.calendarEnabled,
                stack: root.calendarStack,
                scale: root.calendarScale,
                width: root.calendarWidth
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

    onOrderChanged: scheduleSave()
    onLeftStackAlignmentChanged: scheduleSave()
    onCenterStackAlignmentChanged: scheduleSave()
    onRightStackAlignmentChanged: scheduleSave()
    onClockStackChanged: scheduleSave()
    onClockWidthChanged: scheduleSave()
    onWeatherEnabledChanged: scheduleSave()
    onWeatherStackChanged: scheduleSave()
    onWeatherScaleChanged: scheduleSave()
    onWeatherWidthChanged: scheduleSave()
    onMediaEnabledChanged: scheduleSave()
    onMediaStackChanged: scheduleSave()
    onMediaScaleChanged: scheduleSave()
    onMediaWidthChanged: scheduleSave()
    onMediaHideWhenIdleChanged: scheduleSave()
    onVinylEnabledChanged: scheduleSave()
    onVinylStackChanged: scheduleSave()
    onVinylScaleChanged: scheduleSave()
    onVinylWidthChanged: scheduleSave()
    onVinylHideWhenIdleChanged: scheduleSave()
    onBatteryEnabledChanged: scheduleSave()
    onBatteryStackChanged: scheduleSave()
    onBatteryScaleChanged: scheduleSave()
    onBatteryWidthChanged: scheduleSave()
    onCalendarEnabledChanged: scheduleSave()
    onCalendarStackChanged: scheduleSave()
    onCalendarScaleChanged: scheduleSave()
    onCalendarWidthChanged: scheduleSave()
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
                const stacking = data?.stacking ?? {};
                const weather = data?.weather ?? {};
                const media = data?.media ?? {};
                const vinyl = data?.vinyl ?? {};
                const battery = data?.battery ?? {};
                const calendar = data?.calendar ?? {};
                const clock = data?.clock ?? {};
                const cards = data?.cards ?? {};

                root.order = root.safeOrder(data?.order);
                const legacyAlignment = root.safeAlignment(stacking.alignment, "bottom");
                root.leftStackAlignment = root.safeAlignment(stacking.left, legacyAlignment);
                root.centerStackAlignment = root.safeAlignment(stacking.center, legacyAlignment);
                root.rightStackAlignment = root.safeAlignment(stacking.right, legacyAlignment);

                root.clockStack = root.entryStack(clock, "center");
                root.clockWidth = root.safeScale(clock.width);

                root.weatherEnabled = Boolean(weather.enabled ?? false);
                root.weatherStack = root.entryStack(weather, "right");
                root.weatherScale = root.safeScale(weather.scale);
                root.weatherWidth = root.safeScale(weather.width);

                root.mediaEnabled = Boolean(media.enabled ?? false);
                root.mediaStack = root.entryStack(media, "left");
                root.mediaScale = root.safeScale(media.scale);
                root.mediaWidth = root.safeScale(media.width);
                root.mediaHideWhenIdle = Boolean(media.hideWhenIdle ?? false);

                root.vinylEnabled = Boolean(vinyl.enabled ?? false);
                root.vinylStack = root.entryStack(vinyl, "left");
                root.vinylScale = root.safeScale(vinyl.scale);
                root.vinylWidth = root.safeScale(vinyl.width);
                root.vinylHideWhenIdle = Boolean(vinyl.hideWhenIdle ?? false);

                root.batteryEnabled = Boolean(battery.enabled ?? false);
                root.batteryStack = root.entryStack(battery, "left");
                root.batteryScale = root.safeScale(battery.scale);
                root.batteryWidth = root.safeScale(battery.width);

                root.calendarEnabled = Boolean(calendar.enabled ?? false);
                root.calendarStack = root.entryStack(calendar, "right");
                root.calendarScale = root.safeScale(calendar.scale);
                root.calendarWidth = root.safeScale(calendar.width);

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
