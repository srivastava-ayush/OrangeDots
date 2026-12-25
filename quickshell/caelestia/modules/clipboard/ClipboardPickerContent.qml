pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

Item {
    id: root

    required property ScreenState screenState

    property string query

    readonly property var results: {
        const q = root.query.trim().toLowerCase();
        if (!q)
            return ClipboardHistory.entries;

        return ClipboardHistory.entries.filter(entry =>
            (entry.label || "").toLowerCase().includes(q));
    }

    // Selection copies the entry, closes the picker, and pastes it back into
    // the previously focused window via ClipboardHistory's wtype helper.
    function paste(entry: var): void {
        if (!entry || ClipboardHistory.busy)
            return;

        root.screenState.clipboard = false;
        ClipboardHistory.perform("paste", entry.id);
    }

    Component.onCompleted: {
        ClipboardHistory.retain();
        ClipboardHistory.refresh();
    }
    Component.onDestruction: ClipboardHistory.release()

    Connections {
        target: root.screenState

        function onClipboardChanged(): void {
            if (!root.screenState.clipboard)
                search.text = "";
            else
                search.forceActiveFocus();
        }
    }

    Connections {
        target: root

        function onResultsChanged(): void {
            history.currentIndex = root.results.length ? 0 : -1;
        }
    }

    SearchBar {
        id: search

        objectName: "clipboardSearch"

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right

        placeholderText: qsTr("Search clipboard history")
        font: Tokens.font.body.medium

        onTextChanged: root.query = text
        onAccepted: root.paste(root.results[0])

        Keys.onEscapePressed: root.screenState.clipboard = false
        Keys.onDownPressed: {
            if (root.results.length) {
                history.forceActiveFocus();
                if (history.currentIndex < 0)
                    history.currentIndex = 0;
            }
        }

        Component.onCompleted: forceActiveFocus()
    }

    ListView {
        id: history

        anchors.top: search.bottom
        anchors.topMargin: Tokens.spacing.medium
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom

        clip: true
        spacing: Tokens.spacing.small
        model: root.results
        boundsBehavior: Flickable.StopAtBounds
        currentIndex: root.results.length ? 0 : -1

        StyledScrollBar.vertical: StyledScrollBar {
            flickable: history
        }

        Keys.onEscapePressed: root.screenState.clipboard = false
        Keys.onReturnPressed: root.paste(root.results[currentIndex])
        Keys.onEnterPressed: root.paste(root.results[currentIndex])
        Keys.onUpPressed: {
            if (currentIndex > 0)
                currentIndex--;
            else
                search.forceActiveFocus();
        }
        Keys.onDownPressed: {
            if (currentIndex < count - 1)
                currentIndex++;
        }

        delegate: StyledRect {
            id: entry

            required property var modelData
            required property int index

            width: history.width
            height: rowContent.implicitHeight + Tokens.padding.medium * 2
            radius: Tokens.rounding.large
            color: ListView.isCurrentItem || rowHover.hovered ? Colours.tPalette.m3surfaceContainerHighest : Colours.tPalette.m3surfaceContainer

            RowLayout {
                id: rowContent

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Tokens.padding.medium
                spacing: Tokens.spacing.medium

                Image {
                    Layout.preferredWidth: 84
                    Layout.preferredHeight: 56
                    visible: !!entry.modelData.preview
                    source: entry.modelData.preview || ""
                    sourceSize.width: 336
                    sourceSize.height: 224
                    asynchronous: true
                    // Release decoded thumbnails when rows leave the viewport.
                    cache: false
                    fillMode: Image.PreserveAspectFit
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.extraSmall / 2

                    StyledText {
                        Layout.fillWidth: true
                        text: entry.modelData.label || qsTr("(empty)")
                        textFormat: Text.PlainText
                        color: Colours.palette.m3onSurface
                        font: Tokens.font.body.small
                        wrapMode: Text.WrapAnywhere
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }

                    RowLayout {
                        spacing: Tokens.spacing.extraSmall

                        MaterialIcon {
                            text: entry.modelData.pinned ? "keep" : entry.modelData.image ? "image" : "notes"
                            color: Colours.palette.m3onSurfaceVariant
                            fontStyle: Tokens.font.icon.small
                        }

                        StyledText {
                            text: entry.modelData.pinned ? qsTr("Pinned")
                                : entry.modelData.image ? qsTr("Image") : qsTr("Text")
                            color: Colours.palette.m3onSurfaceVariant
                            font: Tokens.font.label.small
                        }
                    }
                }

                MaterialIcon {
                    text: "content_paste_go"
                    color: Colours.palette.m3onSurfaceVariant
                    fontStyle: Tokens.font.icon.medium
                    opacity: rowHover.hovered ? 1 : 0.45
                }
            }

            HoverHandler {
                id: rowHover
            }

            TapHandler {
                onTapped: root.paste(entry.modelData)
            }
        }
    }

    StyledText {
        anchors.centerIn: history
        width: history.width - Tokens.padding.extraLarge * 2
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap

        visible: !root.results.length
        text: ClipboardHistory.error ? ClipboardHistory.error
            : ClipboardHistory.refreshing ? qsTr("Loading clipboard history…")
            : root.query ? qsTr("No matching entries")
            : qsTr("Nothing copied yet")
        color: ClipboardHistory.error ? Colours.palette.m3error : Colours.palette.m3onSurfaceVariant
        font: Tokens.font.body.small
    }
}
