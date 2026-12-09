import QtQuick
import Caelestia.Services
import qs.services

HeroCard {
    icon: "desktop_windows"
    label: qsTr("")
    subLabel: Gpu.name + " Jensen Huang"
    usage: Gpu.percentage
    temperature: Gpu.temperature
    accent: Colours.palette.m3secondary
    extraComponent: selectorComponent

    ServiceRef {
        service: Gpu
    }

    Component {
        id: selectorComponent

        GpuSelector {}
    }
}
