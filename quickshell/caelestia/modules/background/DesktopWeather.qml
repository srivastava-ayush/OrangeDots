pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import M3Shapes
import Caelestia.Config
import qs.components
import qs.components.misc
import qs.services

// Material 3 weather widget: tonal expressiveness shape for the condition,
// oversized temperature, and the location/condition metadata in a compact card.
Item {
    id: root

    required property Item wallpaper
    required property real absX
    required property real absY

    property real widgetScale: DesktopWidgets.weatherScale
    property real widgetWidth: DesktopWidgets.weatherWidth
    readonly property bool hasCard: DesktopWidgets.cardBackground
    readonly property bool hasData: Weather.hasData
    readonly property bool hasLocation: Weather.locationQuery.length > 0
    readonly property bool loading: Weather.loading
    readonly property int code: Weather.weather?.code ?? -1
    readonly property bool isDay: Weather.weather?.isDay ?? true
    readonly property var condition: Weather.condition(root.code, root.isDay)
    readonly property var today: Weather.hasData && Weather.weather.days.length > 0 ? Weather.weather.days[0] : null
    readonly property color ink: root.hasCard ? Colours.palette.m3onSurface : Colours.palette.m3primary
    readonly property color inkMuted: root.hasCard ? Colours.palette.m3onSurfaceVariant : Colours.palette.m3secondary
    readonly property color accent: root.hasCard ? Colours.palette.m3primary : Colours.palette.m3primaryContainer
    readonly property color shapeColour: root.hasCard ? Colours.palette.m3primaryContainer : Qt.alpha(Colours.palette.m3surfaceContainer, 0.72)
    readonly property color shapeInk: root.hasCard ? Colours.palette.m3onPrimaryContainer : Colours.palette.m3primary

    implicitWidth: content.width
    implicitHeight: content.height * root.widgetScale

    Ref {
        service: Weather
    }

    DesktopWidgetCard {
        anchors.fill: parent
        wallpaper: root.wallpaper
        absX: root.absX
        absY: root.absY
        radius: Tokens.rounding.extraLargeIncreased * root.widgetScale
    }

    Item {
        id: content

        anchors.centerIn: parent
        width: DesktopWidgets.baseWidgetWidth * root.widgetWidth
        height: layout.implicitHeight + Tokens.padding.extraLarge * 2

        transform: Scale {
            origin.x: content.width / 2
            origin.y: content.height / 2
            xScale: root.widgetScale
            yScale: root.widgetScale
        }

        ColumnLayout {
            id: layout

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            width: DesktopWidgets.baseContentWidth * root.widgetWidth / root.widgetScale
            spacing: Tokens.spacing.medium

            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spacing.small

                MaterialIcon {
                    Layout.alignment: Qt.AlignVCenter
                    text: "location_on"
                    color: root.accent
                    fontStyle: Tokens.font.icon.small
                    fill: 1
                }

                StyledText {
                    Layout.fillWidth: true
                    text: root.hasLocation ? (Weather.locationName || qsTr("Weather")) : qsTr("Weather")
                    color: root.inkMuted
                    font: Tokens.font.body.builders.medium.weight(Font.Medium).build()
                    elide: Text.ElideRight
                }

                StyledText {
                    visible: root.hasData
                    text: root.hasData ? root.condition.text : ""
                    color: root.inkMuted
                    font: Tokens.font.label.small
                    elide: Text.ElideRight
                }
            }

            // Loading / missing-location state.
            RowLayout {
                Layout.fillWidth: true
                visible: !root.hasData
                spacing: Tokens.spacing.medium

                Item {
                    Layout.preferredWidth: 56
                    Layout.preferredHeight: 56

                    MaterialShape {
                        anchors.centerIn: parent
                        implicitSize: 56
                        shape: MaterialShape.Cookie4Sided
                        color: root.shapeColour
                    }

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: !root.hasLocation ? "location_off" : (root.loading ? "cloud_sync" : "cloud_off")
                        color: root.shapeInk
                        fontStyle: Tokens.font.icon.builders.large.scale(1.35).build()
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    StyledText {
                        Layout.fillWidth: true
                        text: !root.hasLocation ? qsTr("Set a location") : (root.loading ? qsTr("Updating weather…") : qsTr("Weather unavailable"))
                        color: root.ink
                        font: Tokens.font.title.small
                        elide: Text.ElideRight
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: {
                            if (!root.hasLocation)
                                return qsTr("Choose a weather location in Nexus");
                            if (root.loading)
                                return qsTr("Fetching the latest forecast");
                            return Weather.error || qsTr("Check your connection and try again");
                        }
                        color: root.inkMuted
                        font: Tokens.font.label.small
                        wrapMode: Text.WordWrap
                    }
                }
            }

            // Current conditions.
            RowLayout {
                Layout.fillWidth: true
                visible: root.hasData
                spacing: Tokens.spacing.medium

                Item {
                    Layout.preferredWidth: 56
                    Layout.preferredHeight: 56

                    MaterialShape {
                        anchors.centerIn: parent
                        implicitSize: 56
                        shape: {
                            if (root.code === 0)
                                return root.isDay ? MaterialShape.Sunny : MaterialShape.Cookie12Sided;
                            if (root.code >= 51)
                                return MaterialShape.SoftBurst;
                            return MaterialShape.Cookie4Sided;
                        }
                        color: root.shapeColour

                        Behavior on color {
                            CAnim {}
                        }
                    }

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: root.condition.icon
                        color: root.shapeInk
                        fontStyle: Tokens.font.icon.builders.large.scale(1.35).build()
                        fill: 1
                    }
                }

                StyledText {
                    text: Weather.temperature(Weather.weather?.temperature)
                    color: root.ink
                    font: Tokens.font.headline.builders.large.weight(Font.Medium).build()
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    StyledText {
                        Layout.fillWidth: true
                        text: qsTr("Feels like %1").arg(Weather.temperature(Weather.weather?.feelsLike))
                        color: root.inkMuted
                        font: Tokens.font.label.small
                        elide: Text.ElideRight
                    }

                    StyledText {
                        Layout.fillWidth: true
                        visible: root.today !== null
                        text: root.today ? qsTr("H %1  L %2").arg(Weather.temperature(root.today.high, false)).arg(Weather.temperature(root.today.low, false)) : ""
                        color: root.inkMuted
                        font: Tokens.font.label.small
                        elide: Text.ElideRight
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                visible: root.hasData
                spacing: Tokens.spacing.small

                MaterialIcon {
                    text: "humidity_percentage"
                    color: root.accent
                    fontStyle: Tokens.font.icon.small
                }

                StyledText {
                    text: Weather.weather?.humidity == null ? "—" : `${Weather.weather.humidity}%`
                    color: root.inkMuted
                    font: Tokens.font.label.small
                }

                Item {
                    Layout.preferredWidth: Tokens.spacing.small
                }

                MaterialIcon {
                    text: "air"
                    color: root.accent
                    fontStyle: Tokens.font.icon.small
                }

                StyledText {
                    Layout.fillWidth: true
                    text: Weather.wind(Weather.weather?.windSpeed)
                    color: root.inkMuted
                    font: Tokens.font.label.small
                    elide: Text.ElideRight
                }
            }
        }
    }

    Behavior on widgetScale {
        Anim {}
    }

    Behavior on implicitWidth {
        Anim {
            type: Anim.StandardSmall
        }
    }

    Behavior on implicitHeight {
        Anim {
            type: Anim.StandardSmall
        }
    }
}
