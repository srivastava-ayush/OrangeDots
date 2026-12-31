pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import qs.components
import qs.services

// Hosts one desktop widget inside a vertical stack. The stack layout passes in
// targetX/targetY; while arrange mode is active the widget can be dragged
// freely and asks the background to resolve the drop into a stack and index.
Item {
    id: root

    property string widgetId: ""
    property string stack: "center"
    property real targetX: 0
    property real targetY: 0
    property Component widget
    property bool active: true
    property bool asynchronous: true
    // Widgets with their own pointer interaction (hover controls) keep the
    // arrange/drag overlay out of the way until arrange mode starts.
    property bool interactive: false

    readonly property bool arrangeMode: DesktopWidgets.arrangingWidget === root.widgetId
    readonly property real widgetWidth: loader.item ? loader.item.implicitWidth : 0
    readonly property real widgetHeight: loader.item ? loader.item.implicitHeight : 0

    property bool dragging: false
    property real dragX: 0
    property real dragY: 0

    signal dropRequested(real centerX, real centerY)

    visible: loader.item !== null
    width: widgetWidth
    height: widgetHeight
    x: root.dragging ? root.dragX : root.targetX
    y: root.dragging ? root.dragY : root.targetY
    z: root.dragging ? 30 : (root.arrangeMode ? 25 : 5)

    onActiveChanged: {
        if (!root.active && root.arrangeMode)
            DesktopWidgets.stopArrange();
    }

    Behavior on x {
        enabled: !root.dragging

        Anim {
            type: Anim.StandardSmall
        }
    }

    Behavior on y {
        enabled: !root.dragging

        Anim {
            type: Anim.StandardSmall
        }
    }

    Loader {
        id: loader

        anchors.fill: parent
        asynchronous: root.asynchronous
        active: root.active
        sourceComponent: root.widget
    }

    StyledRect {
        anchors.fill: parent
        anchors.margins: -Tokens.padding.small
        z: 10
        visible: root.arrangeMode
        radius: Tokens.rounding.extraLargeIncreased + Tokens.padding.small
        color: "transparent"
        border.width: 2
        border.color: Colours.palette.m3primary

        Behavior on opacity {
            Anim {
                type: Anim.FastEffects
            }
        }
    }

    MouseArea {
        id: input

        anchors.fill: parent
        z: 20
        acceptedButtons: Qt.LeftButton
        enabled: root.arrangeMode || !root.interactive
        hoverEnabled: root.arrangeMode || !root.interactive
        cursorShape: root.dragging ? Qt.ClosedHandCursor : (root.arrangeMode ? Qt.OpenHandCursor : Qt.ArrowCursor)

        property real pressX: 0
        property real pressY: 0
        property real startX: 0
        property real startY: 0
        property bool moved: false

        onPressed: mouse => {
            if (!root.arrangeMode)
                return;

            const pos = root.mapToItem(root.parent, mouse.x, mouse.y);
            // Capture the current position before flipping dragging, which
            // switches x/y from targetX/targetY to dragX/dragY.
            const currentX = root.x;
            const currentY = root.y;
            root.dragX = currentX;
            root.dragY = currentY;
            startX = currentX;
            startY = currentY;
            root.dragging = true;
            pressX = pos.x;
            pressY = pos.y;
            moved = false;
        }

        onPositionChanged: mouse => {
            if (!root.dragging || !pressed)
                return;

            // Track the pointer in the parent's coordinate space: the slot
            // moves with the drag, so MouseArea-local coordinates would stop
            // accumulating once the widget starts following the cursor.
            const pos = root.mapToItem(root.parent, mouse.x, mouse.y);
            const dx = pos.x - pressX;
            const dy = pos.y - pressY;
            if (!moved && Math.abs(dx) < 4 && Math.abs(dy) < 4)
                return;

            moved = true;
            const maxX = Math.max(0, (root.parent ? root.parent.width : 0) - root.width);
            const maxY = Math.max(0, (root.parent ? root.parent.height : 0) - root.height);
            root.dragX = Math.max(0, Math.min(maxX, startX + dx));
            root.dragY = Math.max(0, Math.min(maxY, startY + dy));
        }

        onReleased: {
            if (!root.dragging)
                return;

            const centerX = root.dragX + root.width / 2;
            const centerY = root.dragY + root.height / 2;
            root.dragging = false;

            if (moved)
                root.dropRequested(centerX, centerY);
        }

        onCanceled: {
            root.dragging = false;
        }

        onDoubleClicked: {
            DesktopWidgets.toggleArrange(root.widgetId);
        }
    }
}
