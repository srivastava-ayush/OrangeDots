pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services
import qs.modules.settings.common

PageBase {
    id: root

    title: qsTr("Shell Colors")
    isSubPage: true

    // Scheme state (formerly the standalone Colours page).
    property var schemeEntries: []
    property string variant: ""
    readonly property bool loading: schemesProcess.running
    readonly property int variantIndex: variantValues.indexOf(variant)

    // Curated scheme library: the wallpaper-extracted default plus Catppuccin,
    // Nord and Everforest. The rest of the bundled themes stay hidden.
    readonly property var visibleSchemeNames: ["dynamic", "catppuccin", "nord", "everforest"]
    readonly property var visibleSchemes: root.schemeEntries.filter(entry => entry.name === "dynamic" ? entry.flavour === "default" : root.visibleSchemeNames.includes(entry.name))

    function schemeName(entry: var): string {
        switch (entry.name) {
        case "dynamic":
            return qsTr("Default (dynamic)");
        case "catppuccin":
            return qsTr("Catppuccin");
        case "nord":
            return qsTr("Nord");
        case "everforest":
            return qsTr("Everforest");
        default:
            return entry.name;
        }
    }

    function schemeDetail(entry: var): string {
        return entry.name === "dynamic" ? qsTr("Extracted from the current wallpaper") : entry.flavour;
    }

    readonly property var variantValues: ["tonalspot", "vibrant", "expressive", "fidelity", "fruitsalad", "monochrome", "neutral", "rainbow", "content"]
    readonly property list<MenuItem> variantItems: [
        MenuItem {
            text: qsTr("Tonal spot")
        },
        MenuItem {
            text: qsTr("Vibrant")
        },
        MenuItem {
            text: qsTr("Expressive")
        },
        MenuItem {
            text: qsTr("Fidelity")
        },
        MenuItem {
            text: qsTr("Fruit salad")
        },
        MenuItem {
            text: qsTr("Monochrome")
        },
        MenuItem {
            text: qsTr("Neutral")
        },
        MenuItem {
            text: qsTr("Rainbow")
        },
        MenuItem {
            text: qsTr("Content")
        }
    ]

    // Shell tint state (formerly the standalone Shell tint page).
    readonly property var presets: [
        { name: qsTr("VOID"), void: true, colour: "#000000", strength: 1 },
        {
            name: qsTr("DEFAULT"),
            reset: true,
            transparency: { base: 0.7, layers: 0.3 }
        }
    ]

    function applyScheme(name: string, flavour: string): void {
        Quickshell.execDetached(["orangeos", "scheme", "set", "-n", name, "-f", flavour]);
    }

    function applyVariant(value: string): void {
        root.variant = value;
        Quickshell.execDetached(["orangeos", "scheme", "set", "-v", value]);
    }

    function loadSchemes(text: string): void {
        try {
            const data = JSON.parse(text);
            const entries = [];
            for (const [name, flavours] of Object.entries(data))
                for (const [flavour, colours] of Object.entries(flavours))
                    entries.push({ name, flavour, colours });

            entries.sort((a, b) => `${a.name} ${a.flavour}`.localeCompare(`${b.name} ${b.flavour}`));
            root.schemeEntries = entries;
        } catch (e) {
            console.warn(logCat, "Failed to parse the scheme list", e);
        }
    }

    function applyPreset(preset: var): void {
        if (preset.void) {
            // VOID is its own black shell mode: toggled here, never through the
            // custom tint switch. Selecting it again turns the effect off.
            ShellTint.voidMode = !ShellTint.voidMode;
        } else if (preset.reset) {
            ShellTint.reset();
        }

        // DEFAULT keeps the wallpaper theme but renders it as frosted glass,
        // so presets also drive the global transparency. VOID keeps the theme's
        // normal opacity.
        const transparency = preset.transparency;
        if (transparency) {
            GlobalConfig.appearance.transparency.enabled = true;
            GlobalConfig.appearance.transparency.base = transparency.base;
            GlobalConfig.appearance.transparency.layers = transparency.layers;
        }
    }

    function isActive(preset: var): bool {
        if (preset.void)
            return ShellTint.voidMode;

        const transparency = preset.transparency;
        if (transparency) {
            const current = GlobalConfig.appearance.transparency;
            if (!current.enabled
                || Math.abs(current.base - transparency.base) >= 0.001
                || Math.abs(current.layers - transparency.layers) >= 0.001)
                return false;
        }

        if (preset.reset)
            return !ShellTint.active;
        return ShellTint.active
            && ShellTint.colour === preset.colour
            && (preset.strength === undefined || Math.abs(ShellTint.strength - preset.strength) < 0.001);
    }

    // Transparency defaults: 70% base and 30% layer opacity.
    function resetTransparency(): void {
        GlobalConfig.appearance.transparency.base = 0.7;
        GlobalConfig.appearance.transparency.layers = 0.3;
    }

    // Full colour reset: pure-black shell with transparency off, and accents
    // generated from the current wallpaper (the "default" dynamic flavour).
    function resetColors(): void {
        ShellTint.enabled = false;
        ShellTint.voidMode = true;
        GlobalConfig.appearance.transparency.enabled = false;
        Quickshell.execDetached(["orangeos", "scheme", "set", "-n", "dynamic", "-f", "default"]);
    }

    Component.onCompleted: getVariant.running = true

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        Process {
            id: schemesProcess

            running: true
            command: ["orangeos", "scheme", "list"]
            stdout: StdioCollector {
                onStreamFinished: root.loadSchemes(text)
            }
        }

        Process {
            id: getVariant

            command: ["orangeos", "scheme", "get", "-v"]
            stdout: StdioCollector {
                onStreamFinished: root.variant = text.trim()
            }
        }

        LoggingCategory {
            id: logCat

            name: "caelestia.nexus"
            defaultLogLevel: LoggingCategory.Info
        }

        SectionHeader {
            first: true
            text: qsTr("Current theme")
        }

        InfoRow {
            first: true
            label: qsTr("Scheme")
            value: Colours.scheme || qsTr("Loading…")
            subtext: Colours.flavour ? qsTr("Flavour: %1").arg(Colours.flavour) : qsTr("Set by the wallpaper or scheme picker")
        }

        ToggleRow {
            objectName: "coloursDarkMode"
            text: qsTr("Dark theme")
            subtext: qsTr("Switch the active scheme between dark and light")
            checked: !Colours.light
            onToggled: Colours.setMode(checked ? "dark" : "light")
        }

        SelectRow {
            objectName: "coloursVariant"
            last: true
            label: qsTr("Scheme variant")
            subtext: qsTr("Controls how accent colours are generated")
            menuItems: root.variantItems
            active: root.variantIndex >= 0 ? root.variantItems[root.variantIndex] : null
            fallbackText: root.variant || qsTr("Loading…")
            onSelected: item => root.applyVariant(root.variantValues[root.variantItems.indexOf(item)])
        }

        SectionHeader {
            text: qsTr("Transparency")
        }

        ToggleRow {
            objectName: "coloursTransparency"
            first: true
            text: qsTr("Transparency")
            subtext: qsTr("Frosted glass panels (base %1%, layers %2%)").arg(Math.round(Colours.transparency.base * 100)).arg(Math.round(Colours.transparency.layers * 100))
            checked: Colours.transparency.enabled
            onToggled: GlobalConfig.appearance.transparency.enabled = checked
        }

        SliderRow {
            objectName: "coloursTransparencyBase"
            icon: "opacity"
            label: qsTr("Base opacity")
            valueLabel: `${Math.round(GlobalConfig.appearance.transparency.base * 100)}%`
            value: GlobalConfig.appearance.transparency.base
            enabled: Colours.transparency.enabled
            opacity: enabled ? 1 : 0.5
            onMoved: value => GlobalConfig.appearance.transparency.base = value
        }

        SliderRow {
            objectName: "coloursTransparencyLayers"
            icon: "layers"
            label: qsTr("Layer opacity")
            valueLabel: `${Math.round(GlobalConfig.appearance.transparency.layers * 100)}%`
            value: GlobalConfig.appearance.transparency.layers
            enabled: Colours.transparency.enabled
            opacity: enabled ? 1 : 0.5
            onMoved: value => GlobalConfig.appearance.transparency.layers = value
        }

        RowButton {
            objectName: "coloursTransparencyReset"
            last: true
            icon: "restart_alt"
            text: qsTr("Reset transparency")
            subtext: qsTr("Restore 70% base and 30% layer opacity")
            onClicked: root.resetTransparency()
        }

        SectionHeader {
            text: qsTr("Preset colours")
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 3
            columnSpacing: Tokens.spacing.small
            rowSpacing: Tokens.spacing.small

            Repeater {
                model: root.presets

                StyledRect {
                    id: swatch

                    required property var modelData
                    readonly property bool isDefault: swatch.modelData.reset === true

                    Layout.fillWidth: true
                    implicitHeight: 46
                    radius: Tokens.rounding.medium
                    color: swatch.isDefault ? Colours.palette.m3surfaceContainer : swatch.modelData.colour
                    border.width: root.isActive(swatch.modelData) ? 2 : 0
                    border.color: Colours.on(color)
                    Accessible.name: modelData.name

                    StyledText {
                        anchors.centerIn: parent
                        text: swatch.modelData.name
                        color: Colours.on(swatch.color)
                        font: Tokens.font.label.small
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.applyPreset(swatch.modelData)
                    }
                }
            }
        }

        SectionHeader {
            text: qsTr("Custom colour")
        }

        ToggleRow {
            objectName: "shellTintEnabled"
            first: true
            text: qsTr("Custom shell tint")
            subtext: qsTr("Tint the taskbar, popouts, dashboard and other shell backgrounds")
            checked: ShellTint.enabled
            onToggled: {
                ShellTint.enabled = checked;
                if (checked)
                    ShellTint.voidMode = false;
            }
        }

        TextFieldRow {
            objectName: "shellTintColour"
            enabled: ShellTint.enabled
            opacity: enabled ? 1 : 0.5
            label: qsTr("Tint colour")
            subtext: qsTr("Any hex colour, such as #243447 or #345")
            errorText: qsTr("Use #RRGGBB or #RGB")
            placeholderText: "#243447"
            maximumLength: 7
            value: ShellTint.colour
            validate: value => ShellTint.normaliseColour(value).length > 0
            onEditingFinished: value => ShellTint.setColour(value)
        }

        SliderRow {
            objectName: "shellTintStrength"
            icon: "opacity"
            label: qsTr("Tint strength")
            valueLabel: `${Math.round(ShellTint.strength * 100)}%`
            value: ShellTint.strength
            enabled: ShellTint.enabled
            opacity: enabled ? 1 : 0.5
            onMoved: value => ShellTint.strength = value
        }

        SliderRow {
            objectName: "shellTintRed"
            icon: "palette"
            label: qsTr("Red")
            value: ShellTint.colourValue.r
            valueLabel: Math.round(value * 255)
            enabled: ShellTint.enabled
            opacity: enabled ? 1 : 0.5
            onMoved: value => ShellTint.setChannel("r", value)
        }

        SliderRow {
            objectName: "shellTintGreen"
            icon: "palette"
            label: qsTr("Green")
            value: ShellTint.colourValue.g
            valueLabel: Math.round(value * 255)
            enabled: ShellTint.enabled
            opacity: enabled ? 1 : 0.5
            onMoved: value => ShellTint.setChannel("g", value)
        }

        SliderRow {
            objectName: "shellTintBlue"
            last: true
            icon: "palette"
            label: qsTr("Blue")
            value: ShellTint.colourValue.b
            valueLabel: Math.round(value * 255)
            enabled: ShellTint.enabled
            opacity: enabled ? 1 : 0.5
            onMoved: value => ShellTint.setChannel("b", value)
        }

        SectionHeader {
            text: qsTr("Scheme library")
        }

        GridLayout {
            Layout.fillWidth: true
            columns: Math.max(1, Math.min(2, root.visibleSchemes.length))
            columnSpacing: Tokens.spacing.small
            rowSpacing: Tokens.spacing.small

            Repeater {
                model: root.visibleSchemes

                StyledRect {
                    id: tile

                    required property var modelData

                    readonly property bool current: modelData.name === Colours.scheme && modelData.flavour === Colours.flavour

                    Layout.fillWidth: true
                    implicitHeight: 74
                    color: Colours.tPalette.m3surfaceContainer
                    radius: Tokens.rounding.large
                    border.width: current ? 2 : 0
                    border.color: Colours.palette.m3primary

                    StateLayer {
                        onClicked: root.applyScheme(tile.modelData.name, tile.modelData.flavour)
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: Tokens.padding.medium
                        anchors.leftMargin: Tokens.padding.large
                        spacing: Tokens.spacing.medium

                        Row {
                            spacing: Tokens.spacing.extraSmall

                            Repeater {
                                model: [tile.modelData.colours.primary, tile.modelData.colours.secondary, tile.modelData.colours.tertiary]

                                StyledRect {
                                    required property string modelData

                                    implicitWidth: 14
                                    implicitHeight: 34
                                    radius: Tokens.rounding.small
                                    color: `#${modelData}`
                                    border.width: 1
                                    border.color: Qt.alpha(Colours.palette.m3onSurface, 0.08)
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            StyledText {
                                Layout.fillWidth: true
                                text: root.schemeName(tile.modelData)
                                font: Tokens.font.body.small
                                elide: Text.ElideRight
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: root.schemeDetail(tile.modelData)
                                color: Colours.palette.m3onSurfaceVariant
                                font: Tokens.font.label.small
                                elide: Text.ElideRight
                            }
                        }

                        MaterialIcon {
                            visible: tile.current
                            text: "check_circle"
                            color: Colours.palette.m3primary
                            fontStyle: Tokens.font.icon.small
                        }
                    }
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            visible: root.visibleSchemes.length === 0
            Layout.margins: Tokens.padding.medium
            text: root.loading ? qsTr("Loading available schemes…") : qsTr("No schemes available. Make sure the orangeos CLI is installed.")
            color: Colours.palette.m3outline
            font: Tokens.font.body.small
            wrapMode: Text.WordWrap
        }

        RowButton {
            objectName: "colorsReset"
            first: true
            last: true
            icon: "settings_backup_restore"
            text: qsTr("Reset colors")
            subtext: qsTr("VOID shell tint, transparency off, and the wallpaper-extracted default scheme")
            onClicked: root.resetColors()
        }
    }
}
