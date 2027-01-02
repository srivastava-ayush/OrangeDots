pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import M3Shapes
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.components.misc
import qs.services
import qs.modules.settings

StyledRect {
    id: root

    implicitHeight: layout.implicitHeight + Tokens.padding.large * 2
    radius: Tokens.rounding.extraLarge
    color: Colours.tPalette.m3surfaceContainer

    readonly property int code: Weather.weather?.code ?? -1
    readonly property bool isDay: Weather.weather?.isDay ?? true
    readonly property var condition: Weather.condition(root.code, root.isDay)
    readonly property var today: Weather.hasData && Weather.weather.days.length > 0 ? Weather.weather.days[0] : null

    // Material You colour roles keep the tonal chips and forecast cards in
    // step with the active dynamic scheme; the sky hues stay explicit so the
    // illustrated backdrop remains recognisably weather.
    readonly property color accentCool: Colours.light ? "#1a6da8" : "#8fd0ff"
    readonly property color accentSun: Colours.light ? "#c98200" : "#ffd54a"
    readonly property color ink: Colours.palette.m3onSurface
    readonly property color inkMuted: Colours.palette.m3onSurfaceVariant

    readonly property int heroShape: {
        if (root.code === 0)
            return root.isDay ? MaterialShape.Sunny : MaterialShape.Cookie12Sided;
        if ((root.code >= 51 && root.code <= 67) || (root.code >= 80 && root.code <= 82) || root.code >= 95)
            return MaterialShape.SoftBurst;
        if ((root.code >= 71 && root.code <= 77) || root.code === 85 || root.code === 86)
            return MaterialShape.Cookie12Sided;
        if (root.code === 45 || root.code === 48)
            return MaterialShape.Cookie9Sided;
        return MaterialShape.Cookie4Sided;
    }

    Ref { service: Weather }

    WeatherSky {
        objectName: "overviewWeatherSky"
        anchors.fill: parent
        radius: root.radius
        visible: Weather.hasData
        isDay: root.isDay
        cloudy: root.code > 0
        code: root.code
    }

    ColumnLayout {
        id: layout
        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.extraSmall

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            MaterialIcon {
                Layout.alignment: Qt.AlignVCenter
                text: "location_on"
                color: root.accentCool
                fontStyle: Tokens.font.icon.small
                fill: 1
            }

            StyledText {
                Layout.fillWidth: true
                text: Weather.locationName || qsTr("Weather")
                font: Tokens.font.title.small
                color: root.ink
                elide: Text.ElideRight
            }

            IconButton {
                icon: "refresh"
                type: IconButton.Tonal
                isRound: true
                font: Tokens.font.icon.small
                padding: Tokens.padding.extraSmall
                disabled: Weather.loading || !Weather.locationQuery
                onClicked: Weather.refresh()
            }

        }

        ColumnLayout {
            objectName: "overviewWeatherConditions"
            Layout.fillWidth: true
            visible: Weather.hasData
            spacing: Tokens.spacing.extraSmall

            // Material You hero: oversized temperature + condition, with the
            // condition glyph sitting in an expressive tonal shape.
            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spacing.small

                StyledText {
                    objectName: "overviewWeatherTemperature"
                    Layout.alignment: Qt.AlignVCenter
                    text: Weather.temperature(Weather.weather?.temperature)
                    font: Tokens.font.headline.builders.large.weight(Font.Medium).build()
                    color: root.ink
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 0

                    StyledText {
                        Layout.fillWidth: true
                        text: root.condition.text
                        font: Tokens.font.body.medium
                        color: root.ink
                        elide: Text.ElideRight
                    }

                    StyledText {
                        Layout.fillWidth: true
                        visible: root.today !== null
                        text: root.today ? qsTr("H %1   L %2").arg(Weather.temperature(root.today.high, false)).arg(Weather.temperature(root.today.low, false)) : ""
                        color: root.inkMuted
                        font: Tokens.font.label.small
                        elide: Text.ElideRight
                    }
                }

                Item {
                    Layout.alignment: Qt.AlignVCenter
                    Layout.preferredWidth: 54
                    Layout.preferredHeight: 54

                    MaterialShape {
                        anchors.centerIn: parent
                        implicitSize: 54
                        shape: root.heroShape
                        color: Colours.palette.m3primaryContainer

                        Behavior on color {
                            CAnim {}
                        }
                    }

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: root.condition.icon
                        color: Colours.palette.m3onPrimaryContainer
                        fontStyle: Tokens.font.icon.builders.large.scale(1.05).build()
                        fill: 1
                    }
                }
            }

            // Compact rounded detail pills.
            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spacing.extraSmall

                InfoChip {
                    icon: "thermostat"
                    text: qsTr("Feels %1").arg(Weather.temperature(Weather.weather?.feelsLike))
                }

                InfoChip {
                    icon: "humidity_percentage"
                    text: Weather.weather?.humidity == null ? "—" : `${Weather.weather.humidity}%`
                }

                InfoChip {
                    icon: "air"
                    text: Weather.wind(Weather.weather?.windSpeed)
                }
            }

            // Material You daily forecast cards.
            RowLayout {
                objectName: "overviewWeatherForecast"
                Layout.fillWidth: true
                Layout.topMargin: Tokens.padding.large - Tokens.spacing.extraSmall
                spacing: Tokens.spacing.extraSmall

                Repeater {
                    model: Weather.hasData ? Weather.weather.days : []

                    StyledRect {
                        id: day
                        objectName: "overviewWeatherForecastDay"
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        Layout.preferredWidth: 0
                        implicitHeight: dayLayout.implicitHeight + Tokens.padding.extraSmall
                        radius: Tokens.rounding.large
                        color: Qt.alpha(Qt.lighter(Colours.palette.m3secondaryContainer, Colours.light ? 1.08 : 1.4), 0.5)

                        ColumnLayout {
                            id: dayLayout
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: Tokens.padding.small
                            anchors.rightMargin: Tokens.padding.small
                            spacing: 0

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                StyledText {
                                    Layout.fillWidth: true
                                    text: day.index === 0 ? qsTr("Today") : Qt.formatDate(new Date(`${day.modelData.date}T12:00:00`), "ddd")
                                    font: Tokens.font.label.small
                                    color: Colours.palette.m3onSecondaryContainer
                                    elide: Text.ElideRight
                                }

                                StyledText {
                                    text: day.modelData.rainChance == null ? "—" : qsTr("%1%").arg(day.modelData.rainChance)
                                    font: Tokens.font.label.small
                                    color: root.accentCool
                                }
                            }

                            MaterialIcon {
                                Layout.alignment: Qt.AlignHCenter
                                text: Weather.condition(day.modelData.code).icon
                                color: root.accentCool
                                fontStyle: Tokens.font.icon.small
                                fill: 1
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: `${Weather.temperature(day.modelData.high, false)} / ${Weather.temperature(day.modelData.low, false)}`
                                font: Tokens.font.label.small
                                color: Colours.palette.m3onSecondaryContainer
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                            }
                        }
                    }
                }
            }

            StyledText {
                Layout.fillWidth: true
                visible: Weather.error.length > 0
                text: qsTr("Update failed · showing saved forecast")
                color: Colours.palette.m3error
                font: Tokens.font.label.small
                wrapMode: Text.WordWrap
            }
        }

        ColumnLayout {
            objectName: "overviewWeatherStatus"
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: !Weather.hasData
            spacing: Tokens.spacing.small

            Item { Layout.fillHeight: true }

            Item {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 64
                Layout.preferredHeight: 64

                MaterialShape {
                    anchors.centerIn: parent
                    implicitSize: 64
                    shape: Weather.error ? MaterialShape.SoftBurst : Weather.loading ? MaterialShape.Sunny : MaterialShape.Cookie4Sided
                    color: Weather.error ? Colours.palette.m3errorContainer : Colours.palette.m3primaryContainer

                    Behavior on color {
                        CAnim {}
                    }
                }

                MaterialIcon {
                    anchors.centerIn: parent
                    text: Weather.loading ? "cloud_sync" : Weather.error ? "cloud_off" : "partly_cloudy_day"
                    color: Weather.error ? Colours.palette.m3onErrorContainer : Colours.palette.m3onPrimaryContainer
                    fontStyle: Tokens.font.icon.builders.large.scale(1.2).build()
                    fill: 1
                }
            }

            StyledText {
                Layout.fillWidth: true
                text: !Weather.locationQuery ? qsTr("Set a location") : Weather.loading ? qsTr("Updating weather…") : qsTr("Weather unavailable")
                color: root.ink
                font: Tokens.font.title.medium
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
            }

            StyledText {
                Layout.fillWidth: true
                text: !Weather.locationQuery ? qsTr("Choose a weather location in Nexus") : Weather.loading ? qsTr("Fetching the latest forecast") : Weather.error || qsTr("Check your connection and try again")
                color: Weather.error ? Colours.palette.m3error : root.inkMuted
                font: Tokens.font.body.small
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }

            Item { Layout.fillHeight: true }
        }
    }

    component InfoChip: StyledRect {
        id: chip

        property string icon
        property string text

        Layout.fillWidth: true
        implicitHeight: chipRow.implicitHeight + Tokens.padding.extraSmall
        radius: Tokens.rounding.full
        color: Colours.palette.m3primary

        RowLayout {
            id: chipRow
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 6
            anchors.rightMargin: 6
            spacing: 2

            MaterialIcon {
                Layout.alignment: Qt.AlignVCenter
                text: chip.icon
                color: Colours.palette.m3onPrimary
                fontStyle: Tokens.font.icon.builders.small.scale(0.85).build()
                fill: 1
            }

            StyledText {
                Layout.fillWidth: true
                text: chip.text
                color: Colours.palette.m3onPrimary
                font: Tokens.font.label.small
                elide: Text.ElideRight
            }
        }
    }
}
