pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.services

// Material 3 mini calendar for the desktop: month header, weekday row and a
// compact month grid with the current day highlighted in the primary role.
Item {
    id: root

    required property Item wallpaper
    required property real absX
    required property real absY

    property real widgetScale: DesktopWidgets.calendarScale
    property real widgetWidth: DesktopWidgets.calendarWidth
    readonly property bool hasCard: DesktopWidgets.cardBackground
    readonly property date today: Time.date
    readonly property int todayMonth: root.today.getMonth()
    readonly property int todayYear: root.today.getFullYear()
    readonly property color ink: root.hasCard ? Colours.palette.m3onSurface : Colours.palette.m3primary
    readonly property color inkMuted: root.hasCard ? Colours.palette.m3onSurfaceVariant : Colours.palette.m3secondary
    readonly property color accent: root.hasCard ? Colours.palette.m3primary : Colours.palette.m3primaryContainer
    readonly property color weekend: root.hasCard ? Colours.palette.m3tertiary : Colours.palette.m3tertiaryContainer
    readonly property color todayBg: root.hasCard ? Colours.palette.m3primary : Colours.palette.m3primaryContainer
    readonly property color todayInk: root.hasCard ? Colours.palette.m3onPrimary : Colours.palette.m3onPrimaryContainer

    // Fixed grid metrics keep the MonthGrid from collapsing its rows when the
    // column layout measures it before its delegates are created.
    readonly property int gridColumns: 7
    readonly property int gridRows: 6
    readonly property real gridSpacing: Tokens.spacing.extraSmall / 2
    readonly property real innerWidth: DesktopWidgets.baseContentWidth * root.widgetWidth
    readonly property real layoutWidth: root.innerWidth / root.widgetScale
    readonly property real gridCellWidth: Math.max(4, (root.layoutWidth - root.gridSpacing * (root.gridColumns - 1)) / root.gridColumns)
    readonly property real gridCellHeight: 32

    implicitWidth: content.width
    implicitHeight: content.height * root.widgetScale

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
            width: root.layoutWidth
            spacing: Tokens.spacing.small

            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spacing.small

                MaterialIcon {
                    Layout.alignment: Qt.AlignVCenter
                    text: "calendar_month"
                    color: root.accent
                    fontStyle: Tokens.font.icon.small
                    fill: 1
                }

                StyledText {
                    Layout.fillWidth: true
                    text: root.today.toLocaleDateString(Qt.locale(), "MMMM yyyy")
                    color: root.ink
                    font: Tokens.font.title.builders.medium.weight(Font.Medium).build()
                    elide: Text.ElideRight
                }

                StyledText {
                    text: root.today.toLocaleDateString(Qt.locale(), "ddd")
                    color: root.inkMuted
                    font: Tokens.font.label.small
                }
            }

            DayOfWeekRow {
                objectName: "desktopCalendarWeekdays"
                Layout.fillWidth: true
                locale: grid.locale

                delegate: StyledText {
                    required property var model

                    horizontalAlignment: Text.AlignHCenter
                    text: model.shortName
                    font: Tokens.font.body.builders.small.weight(Font.Medium).build()
                    color: (model.day === 0 || model.day === 6) ? root.weekend : root.inkMuted
                }
            }

            MonthGrid {
                id: grid

                objectName: "desktopCalendarGrid"
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: root.layoutWidth
                Layout.preferredHeight: root.gridCellHeight * root.gridRows + root.gridSpacing * (root.gridRows - 1)
                month: root.todayMonth
                year: root.todayYear
                spacing: root.gridSpacing
                locale: Qt.locale()

                delegate: Item {
                    id: dayItem

                    required property var model

                    implicitWidth: root.gridCellWidth
                    implicitHeight: root.gridCellHeight

                    StyledRect {
                        anchors.centerIn: parent
                        visible: dayItem.model.today
                        implicitWidth: 30
                        implicitHeight: 30
                        radius: Tokens.rounding.full
                        color: root.todayBg
                    }

                    StyledText {
                        anchors.centerIn: parent

                        text: grid.locale.toString(dayItem.model.day)
                        horizontalAlignment: Text.AlignHCenter
                        color: {
                            if (dayItem.model.today)
                                return root.todayInk;
                            const dayOfWeek = dayItem.model.date.getDay();
                            if (dayOfWeek === 0 || dayOfWeek === 6)
                                return root.weekend;
                            return root.ink;
                        }
                        opacity: dayItem.model.today || dayItem.model.month === grid.month ? 1 : 0.38
                        font: Tokens.font.body.builders.small.weight(dayItem.model.today ? Font.DemiBold : Font.Normal).build()
                    }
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
