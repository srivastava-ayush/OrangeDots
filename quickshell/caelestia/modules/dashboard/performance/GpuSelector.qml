import QtQuick
import Caelestia.Config
import qs.components.controls

// GPU backend selector embedded in the GPU hero card. Mirrors the GPU row on
// Settings → Services; values follow Gpu::parseType ("" means Auto) and persist
// via GlobalConfig, which the Gpu service watches at runtime.
SplitButton {
    id: root

    objectName: "dashboardGpuSelector"

    type: SplitButton.Tonal
    // Keep the chip from resizing between backend names.
    minLeftWidth: 112
    horizontalPadding: Tokens.padding.small

    readonly property list<MenuItem> gpuItems: [
        MenuItem {
            text: qsTr("Auto")
            icon: "autorenew"
        },
        MenuItem {
            text: "NVIDIA"
            icon: "developer_board"
        },
        MenuItem {
            text: qsTr("Generic")
            icon: "memory"
        },
        MenuItem {
            text: qsTr("None")
            icon: "block"
        }
    ]
    readonly property list<string> gpuValues: ["", "NVIDIA", "GENERIC", "None"]

    function gpuKeyToIndex(key: string): int {
        const u = (key ?? "").trim().toUpperCase();
        if (u === "")
            return 0; // Auto
        if (u === "NVIDIA")
            return 1;
        if (u === "GENERIC")
            return 2;
        return 3; // None
    }

    menuItems: root.gpuItems
    active: root.gpuItems[root.gpuKeyToIndex(GlobalConfig.services.gpuType)]
    menu.onItemSelected: item => GlobalConfig.services.gpuType = root.gpuValues[root.gpuItems.indexOf(item)]
}
