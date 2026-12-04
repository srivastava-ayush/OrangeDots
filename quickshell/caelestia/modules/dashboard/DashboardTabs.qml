pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Templates
import Quickshell
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

Item {
    id: root

    required property real nonAnimWidth
    required property ScreenState screenState
    required property var tabs
    required property real revealStage

    readonly property alias count: bar.count

    // Each tab takes a delayed slice of the wrapper's content stage. A fixed
    // order means the strip cascades left-to-right on open and right-to-left on
    // close, and a mid-flight reversal never moves a tab discontinuously.
    readonly property real staggerSpan: 0.6
    function nestedStage(order: int, steps: int): real {
        const last = Math.max(1, steps);
        const delay = Math.min(Math.max(order, 0), last) / last * staggerSpan;
        return Math.min(1, Math.max(0, (root.revealStage - delay) / (1 - staggerSpan)));
    }

    implicitHeight: bar.implicitHeight + bar.anchors.topMargin + indicator.implicitHeight + indicator.anchors.topMargin + separator.implicitHeight

    TabBar {
        id: bar

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: Tokens.sizes.dashboard.tabIndicatorSpacing

        // Clamp a stale persisted index after tabs are removed.
        currentIndex: Math.max(0, Math.min(root.screenState.dashboardTab, bar.count - 1))
        onCountChanged: {
            // Repeater builds buttons one at a time. Clamp against the final
            // model, not a temporary count of one while reopening a later tab.
            const finalCount = root.tabs.length;
            if (finalCount > 0 && root.screenState.dashboardTab >= finalCount)
                root.screenState.dashboardTab = finalCount - 1;
        }

        implicitHeight: contentHeight
        background: null
        contentItem: RowLayout {
            spacing: 0

            Repeater {
                model: bar.contentModel
            }
        }

        Repeater {
            model: ScriptModel {
                values: root.tabs
            }

            delegate: Tab {
                required property var modelData

                iconName: modelData.iconName
                text: modelData.text
            }
        }
    }

    Item {
        id: indicator

        anchors.top: bar.bottom
        anchors.topMargin: 5

        implicitWidth: {
            const tab = bar.currentItem;
            if (tab)
                return tab.implicitWidth;
            const width = (root.nonAnimWidth - bar.spacing * (bar.count - 1)) / bar.count;
            return width;
        }
        implicitHeight: 3

        x: {
            const tab = bar.currentItem;
            const width = (root.nonAnimWidth - bar.spacing * (bar.count - 1)) / bar.count;
            const tabWidth = tab?.implicitWidth ?? width;
            return width * bar.currentIndex + (width - tabWidth) / 2;
        }

        clip: true

        StyledRect {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            implicitHeight: parent.implicitHeight * 2

            color: Colours.palette.m3primary
            radius: Tokens.rounding.full
        }

        Behavior on x {
            Anim {
                type: Anim.Emphasized
            }
        }

        Behavior on implicitWidth {
            Anim {
                type: Anim.Emphasized
            }
        }
    }

    StyledRect {
        id: separator

        anchors.top: indicator.bottom
        anchors.left: parent.left
        anchors.right: parent.right

        implicitHeight: 1
        color: Colours.palette.m3outlineVariant
    }

    component Tab: TabButton {
        id: tab

        required property string iconName
        readonly property bool current: TabBar.tabBar.currentItem === this

        Layout.fillWidth: true
        Layout.preferredWidth: 1 // Uniform width across all tabs
        implicitWidth: implicitContentWidth
        implicitHeight: implicitContentHeight
        background: null

        // Hover-to-switch: resting on a tab selects it after a short dwell, so
        // a pointer merely crossing the strip on its way into the pane does not
        // flip tabs. Clicking, the wheel and keyboard navigation still work.
        // Can be turned off in Settings → Panels → Dashboard.
        readonly property bool hoverSwitch: Config.dashboard.hoverTabs ?? true

        // Use the control's own hover, which covers the whole tab width, rather
        // than the icon/label mouse area inside it.
        hoverEnabled: true

        onHoveredChanged: {
            if (hovered && hoverSwitch && !current)
                hoverSwitchTimer.restart();
            else if (!hovered)
                hoverSwitchTimer.stop();
        }

        Timer {
            id: hoverSwitchTimer
            interval: 80

            onTriggered: {
                if (tab.hovered)
                    root.screenState.dashboardTab = tab.TabBar.index;
            }
        }

        opacity: root.nestedStage(TabBar.index, Math.max(1, bar.count - 1))
        transform: Translate {
            y: (1 - root.nestedStage(TabBar.index, Math.max(1, bar.count - 1))) * 6
        }

        contentItem: CustomMouseArea {
            id: mouse

            function onWheel(event: WheelEvent): void {
                if (event.angleDelta.y < 0)
                    root.screenState.dashboardTab = Math.min(root.screenState.dashboardTab + 1, bar.count - 1);
                else if (event.angleDelta.y > 0)
                    root.screenState.dashboardTab = Math.max(root.screenState.dashboardTab - 1, 0);
            }

            implicitWidth: Math.max(icon.width, label.width)
            implicitHeight: icon.height + label.height

            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor

            onPressed: root.screenState.dashboardTab = tab.TabBar.index

            StateLayer {
                id: stateLayer

                anchors.fill: undefined
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                implicitHeight: parent.height + Tokens.sizes.dashboard.tabIndicatorSpacing * 2

                radius: Tokens.rounding.medium
                color: tab.current ? Colours.palette.m3primary : Colours.palette.m3onSurface
                onClicked: root.screenState.dashboardTab = tab.TabBar.index
            }

            MaterialIcon {
                id: icon

                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: label.top

                text: tab.iconName
                color: tab.current ? Colours.palette.m3primary : Colours.palette.m3onSurfaceVariant
                fill: tab.current ? 1 : 0
                fontStyle: Tokens.font.icon.medium

                Behavior on fill {
                    Anim {
                        type: Anim.DefaultEffects
                    }
                }
            }

            StyledText {
                id: label

                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom

                text: tab.text
                color: tab.current ? Colours.palette.m3primary : Colours.palette.m3onSurfaceVariant
            }
        }
    }
}
