import QtQuick
import QtQuick.Layouts
import "../../../common"
import "../../../common/components"
import "../../../services"
import "."

Item {
    id: root

    property bool isOpen: false
    readonly property int popupWidth: 350
    readonly property string anchorSection: ConfigService.moduleSection("status") || "right"
    readonly property real anchorX: ShellState.barMenuAnchorX

    implicitHeight: clipCol.implicitHeight + Theme.spacing.md * 2

    property int selectedIndex: 0

    onIsOpenChanged: {
        if (root.isOpen) {
            root.selectedIndex = 0;
            if (ClipboardService.items.length > 0)
                Qt.callLater(() => { if (root.isOpen && clipSearch) clipSearch.forceInputFocus(); });
        } else {
            clipSearch.clear();
            root.selectedIndex = 0;
        }
    }

    readonly property var filteredItems: {
        const q = clipSearch.text.trim().toLowerCase();
        if (!q)
            return ClipboardService.items;
        return ClipboardService.items.filter(it => it.text.toLowerCase().indexOf(q) !== -1);
    }

    onFilteredItemsChanged: {
        if (root.selectedIndex >= root.filteredItems.length)
            root.selectedIndex = Math.max(0, root.filteredItems.length - 1);
    }

    function activateSelected() {
        if (root.filteredItems.length === 0)
            return;
        const idx = Math.max(0, Math.min(root.filteredItems.length - 1, root.selectedIndex));
        ClipboardService.selectItem(root.filteredItems[idx].id);
        ShellState.closeAllPopups();
    }

    ColumnLayout {
        id: clipCol
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Theme.spacing.md
        spacing: Theme.spacing.sm

        // Header
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.spacing.xs
            spacing: Theme.spacing.xs

            MaterialSymbol {
                icon: "content_paste"
                iconSize: 18
                fill: 1.0
                color: Theme.color.primary
            }

            Text {
                Layout.fillWidth: true
                text: "Clipboard"
                color: Theme.color.onSurface
                font.family: Theme.typography.titleSmall.family
                font.pixelSize: Theme.typography.titleSmall.size
                font.weight: Font.Bold
            }

            ExpressiveButton {
                visible: ClipboardService.items.some(it => !it.pinned)
                sizeSpec: "xs"
                variant: "text"
                text: "Clear"
                onClicked: ClipboardService.clearUnpinned()
            }

            ExpressiveIconButton {
                size: 28
                iconSize: 16
                sizeSpec: "xs"
                variant: "standard"
                icon: "close"
                onClicked: ShellState.closeAllPopups()
            }
        }

        // Search box
        PopupSearchField {
            id: clipSearch
            visible: ClipboardService.items.length > 0
            placeholderText: "Filter clipboard history..."
            onAccepted: root.activateSelected()
            onMoveUp: {
                if (root.filteredItems.length > 0)
                    root.selectedIndex = Math.max(0, root.selectedIndex - 1);
            }
            onMoveDown: {
                if (root.filteredItems.length > 0)
                    root.selectedIndex = Math.min(root.filteredItems.length - 1, root.selectedIndex + 1);
            }
        }

        // Empty state
        ExpressiveSurface {
            visible: root.filteredItems.length === 0
            Layout.fillWidth: true
            implicitHeight: 72
            baseRadius: Theme.shape.large
            surfaceColor: Theme.color.surfaceContainerLow

            Text {
                anchors.centerIn: parent
                text: ClipboardService.items.length === 0
                    ? "Copy text to populate clipboard history"
                    : "No matching clipboard entries"
                color: Theme.color.onSurfaceVariant
                font.family: Theme.typography.bodySmall.family
                font.pixelSize: Theme.typography.bodySmall.size
            }
        }

        // History list
        Flickable {
            visible: root.filteredItems.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(300, clipListCol.implicitHeight)
            contentWidth: width
            contentHeight: clipListCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.DragOverBounds

            ColumnLayout {
                id: clipListCol
                width: parent.width
                spacing: Theme.spacing.xs

                Repeater {
                    model: root.filteredItems

                    delegate: ExpressiveSurface {
                        id: clipRow
                        required property var modelData
                        required property int index
                        readonly property bool isHighlighted: clipRow.modelData.pinned || clipRow.index === root.selectedIndex

                        Layout.fillWidth: true
                        implicitHeight: 52
                        interactive: true
                        active: clipRow.modelData.pinned
                        baseRadius: Theme.shape.medium
                        activeRadius: Theme.shape.medium
                        surfaceColor: clipRow.modelData.pinned
                            ? Theme.color.secondaryContainer
                            : (clipRow.index === root.selectedIndex ? Theme.color.surfaceContainerHigh : Theme.color.surfaceContainerLow)
                        stateColor: clipRow.modelData.pinned ? Theme.color.onSecondaryContainer : Theme.color.onSurface

                        onClicked: {
                            ClipboardService.selectItem(clipRow.modelData.id);
                            ShellState.closeAllPopups();
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theme.spacing.sm
                            anchors.rightMargin: Theme.spacing.xs
                            spacing: Theme.spacing.xs

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                spacing: 2

                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                    text: clipRow.modelData.preview
                                    color: clipRow.modelData.pinned ? Theme.color.onSecondaryContainer : Theme.color.onSurface
                                    font.family: Theme.typography.bodySmall.family
                                    font.pixelSize: Theme.typography.bodySmall.size
                                    font.weight: Font.Medium
                                }

                                Text {
                                    readonly property int len: clipRow.modelData.text.length
                                    text: clipRow.modelData.time + " • " + len + (len === 1 ? " char" : " chars")
                                    color: clipRow.modelData.pinned
                                        ? Theme.withAlpha(Theme.color.onSecondaryContainer, 0.75)
                                        : Theme.color.onSurfaceVariant
                                    font.family: Theme.typography.labelSmall.family
                                    font.pixelSize: Theme.typography.labelSmall.size
                                    font.features: Theme.typography.tabularNums
                                }
                            }

                            ExpressiveIconButton {
                                size: 26
                                iconSize: 14
                                sizeSpec: "xs"
                                variant: "standard"
                                icon: "push_pin"
                                contentColorOverride: clipRow.modelData.pinned ? Theme.color.primary : "transparent"
                                onClicked: ClipboardService.togglePin(clipRow.modelData.id)
                            }

                            ExpressiveIconButton {
                                size: 26
                                iconSize: 14
                                sizeSpec: "xs"
                                variant: "standard"
                                icon: "delete"
                                onClicked: ClipboardService.removeItem(clipRow.modelData.id)
                            }
                        }
                    }
                }
            }
        }
    }
}
