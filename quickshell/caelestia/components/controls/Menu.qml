pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import qs.components
import qs.components.effects
import qs.services
import qs.modules.desktop

MouseArea {
    id: root

    enum Side {
        Top,
        Bottom,
        Left,
        Right
    }

    required property Item attachTo
    property int attachSideX: Menu.Right
    property int attachSideY: Menu.Bottom
    property int thisSideX: Menu.Right
    property int thisSideY: Menu.Top
    property real marginX
    property real marginY

    property list<MenuItem> items
    property MenuItem active: items[0] ?? null
    property bool expanded
    // Hover mode: collapse as soon as the pointer leaves both the anchor and the
    // open panel (used by hover-opened dropdowns such as the media selector).
    property bool closeOnHoverExit

    // A menu can outlive the panel that hosts its anchor: panels such as the
    // dashboard keep their content warm while closed, and this item re-parents
    // itself to the window so its card can paint outside the panel. Leaving it
    // expanded then keeps the window-wide dismissal MouseArea enabled, which
    // silently swallows the next click anywhere in the shell (typically on an
    // open bar popout). Collapse as soon as an ancestor of the anchor is no
    // longer visible, i.e. its panel was dismissed.
    readonly property bool anchorVisible: {
        let node = attachTo;
        while (node) {
            if (!node.visible)
                return false;
            node = node.parent;
        }
        return true;
    }
    onAnchorVisibleChanged: {
        if (!anchorVisible)
            expanded = false;
    }

    // The Menu fills its parent window, so it can tell whether the pointer is
    // still over the anchor or the panel even while it covers everything else.
    readonly property bool pointerOverAnchor: {
        if (!closeOnHoverExit || !attachTo)
            return false;
        const p = attachTo.mapToItem(root, 0, 0);
        const m = Tokens.spacing.medium;
        return root.mouseX >= p.x - m && root.mouseX <= p.x + attachTo.width + m && root.mouseY >= p.y - m && root.mouseY <= p.y + attachTo.height + m;
    }
    readonly property bool pointerOverPanel: {
        if (!closeOnHoverExit)
            return false;
        const m = Tokens.spacing.medium;
        return root.mouseX >= menu.x - m && root.mouseX <= menu.x + menu.width + m && root.mouseY >= menu.y - m && root.mouseY <= menu.y + menu.height + m;
    }

    function updateHoverClose(): void {
        if (expanded && closeOnHoverExit && !pointerOverAnchor && !pointerOverPanel)
            expanded = false;
    }

    signal itemSelected(item: MenuItem)

    parent: {
        const win = QsWindow.window;
        const contentWin = win as DesktopWindow; // If inside the desktop window, keep menu hover within its interaction wrapper.
        return contentWin ? contentWin.interactionWrapper : (win as QsWindow).contentItem;
    }
    anchors.fill: parent

    enabled: expanded
    // Hide the full-window dismissal layer when collapsed. MouseArea.enabled
    // only disables this MouseArea's own handlers, so leaving the item visible
    // at opacity 0 keeps the menu's child input items in the hit-test tree and
    // lets collapsed menus swallow clicks elsewhere in the shell.
    visible: expanded || opacity > 0
    hoverEnabled: expanded
    cursorShape: expanded ? Qt.ArrowCursor : undefined
    onClicked: expanded = false
    onPositionChanged: updateHoverClose()

    opacity: expanded ? 1 : 0
    layer.enabled: opacity < 1

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    TransformWatcher {
        id: watcher

        a: root.parent
        b: root.attachTo
    }

    Elevation {
        id: menu

        x: {
            watcher.transform; // mapToItem is not reactive so this forces updates
            const item = root.attachTo;
            let off = root.attachSideX === Menu.Left ? 0 : item.width;
            if (root.thisSideX === Menu.Right)
                off -= width;
            return item.mapToItem(root.parent, off, 0).x + root.marginX;
        }
        y: {
            watcher.transform; // mapToItem is not reactive so this forces updates
            const item = root.attachTo;
            let off = root.attachSideY === Menu.Top ? 0 : item.height;
            if (root.thisSideY === Menu.Bottom)
                off -= height;
            return item.mapToItem(root.parent, 0, off).y + root.marginY;
        }

        radius: Tokens.rounding.large
        level: 2

        implicitWidth: Math.max(200, column.implicitWidth + column.anchors.margins * 2)
        implicitHeight: column.implicitHeight + column.anchors.margins * 2

        transform: Scale {
            xScale: root.expanded ? 1 : 0.94
            yScale: root.expanded ? 1 : 0.94
            origin.x: root.thisSideX === Menu.Right ? menu.width : 0
            origin.y: root.thisSideY === Menu.Bottom ? menu.height : 0

            Behavior on xScale {
                Anim {}
            }
            Behavior on yScale {
                Anim {}
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onWheel: e => e.accepted = true
        }

        StyledRect {
            anchors.fill: parent
            radius: parent.radius
            color: Colours.palette.m3surfaceContainerLow

            ColumnLayout {
                id: column

                anchors.fill: parent
                anchors.margins: Tokens.padding.extraSmall
                spacing: 0

                Repeater {
                    id: repeater

                    model: root.items

                    StyledRect {
                        id: item

                        required property int index
                        required property MenuItem modelData
                        readonly property bool active: modelData === root?.active

                        Layout.fillWidth: true
                        implicitWidth: menuOptionRow.implicitWidth + Tokens.padding.medium * 2
                        implicitHeight: menuOptionRow.implicitHeight + Tokens.padding.medium * 2

                        radius: active ? Tokens.rounding.medium : Tokens.rounding.extraSmall
                        topLeftRadius: index === 0 ? Tokens.rounding.medium : radius
                        topRightRadius: index === 0 ? Tokens.rounding.medium : radius
                        bottomLeftRadius: index === repeater?.count - 1 ? Tokens.rounding.medium : radius
                        bottomRightRadius: index === repeater?.count - 1 ? Tokens.rounding.medium : radius

                        color: Qt.alpha(Colours.palette.m3tertiaryContainer, active ? 1 : 0)

                        Behavior on radius {
                            Anim { type: Anim.DefaultEffects }
                        }

                        StateLayer {
                            topLeftRadius: parent.topLeftRadius
                            topRightRadius: parent.topRightRadius
                            bottomLeftRadius: parent.bottomLeftRadius
                            bottomRightRadius: parent.bottomRightRadius

                            color: item.active ? Colours.palette.m3onTertiaryContainer : Colours.palette.m3onSurface
                            disabled: !root.expanded
                            onClicked: {
                                // The selected item is owned by the caller's binding;
                                // assigning root.active here would break that binding
                                // and leave the trigger showing a stale label.
                                root.itemSelected(item.modelData);
                                item.modelData.clicked();
                                root.expanded = false;
                            }
                        }

                        RowLayout {
                            id: menuOptionRow

                            anchors.fill: parent
                            anchors.margins: Tokens.padding.medium
                            spacing: Tokens.spacing.small

                            MaterialIcon {
                                Layout.alignment: Qt.AlignVCenter
                                text: item.modelData?.icon ?? ""
                                color: item.active ? Colours.palette.m3onTertiaryContainer : Colours.palette.m3onSurfaceVariant
                            }

                            StyledText {
                                Layout.alignment: Qt.AlignVCenter
                                Layout.fillWidth: true
                                text: item.modelData?.text ?? ""
                                color: item.active ? Colours.palette.m3onTertiaryContainer : Colours.palette.m3onSurface
                            }

                            Loader {
                                asynchronous: true
                                Layout.alignment: Qt.AlignVCenter
                                active: item.modelData?.trailingIcon.length > 0
                                visible: active

                                sourceComponent: MaterialIcon {
                                    text: item.modelData.trailingIcon
                                    color: item.active ? Colours.palette.m3onTertiaryContainer : Colours.palette.m3onSurfaceVariant
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
