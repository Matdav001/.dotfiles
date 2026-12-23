import QtQuick
import QtQuick.Layouts
import "../../../common"
import "../../../common/components"
import "../../../services"

Item {
    id: root

    property bool isOpen: true
    readonly property int popupWidth: 350
    readonly property string anchorSection: ConfigService.moduleSection("status") || "right"
    readonly property real anchorX: ShellState.barMenuAnchorX

    implicitHeight: clipCol.implicitHeight + Theme.spacing.md * 2

    property string searchQuery: ""

    onIsOpenChanged: {
        if (!isOpen) {
            root.searchQuery = "";
            clipSearch.text = "";
        }
    }

    readonly property var filteredItems: {
        const q = root.searchQuery.trim().toLowerCase();
        if (!q)
            return ClipboardService.items;
        return ClipboardService.items.filter(it => it.text.toLowerCase().indexOf(q) !== -1);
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
                visible: ClipboardService.items.length > 0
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
        Rectangle {
            visible: ClipboardService.items.length > 0
            Layout.fillWidth: true
            implicitHeight: 34
            radius: Theme.shape.full
            color: Theme.color.surfaceContainerLow
            border.width: clipSearch.activeFocus ? 2 : 1
            border.color: clipSearch.activeFocus ? Theme.color.primary : Theme.withAlpha(Theme.color.outlineVariant, 0.45)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.spacing.sm
                anchors.rightMargin: Theme.spacing.xs
                spacing: Theme.spacing.xs

                MaterialSymbol {
                    icon: "search"
                    iconSize: 15
                    color: Theme.color.onSurfaceVariant
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: clipSearch.text.length === 0
                        text: "Filter clipboard history..."
                        color: Theme.withAlpha(Theme.color.onSurfaceVariant, 0.65)
                        font.family: Theme.typography.bodySmall.family
                        font.pixelSize: Theme.typography.bodySmall.size
                    }

                    TextInput {
                        id: clipSearch
                        anchors.fill: parent
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.color.onSurface
                        selectionColor: Theme.color.primaryContainer
                        selectedTextColor: Theme.color.onPrimaryContainer
                        font.family: Theme.typography.bodySmall.family
                        font.pixelSize: Theme.typography.bodySmall.size
                        clip: true
                        onTextChanged: root.searchQuery = text
                    }
                }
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
                        required property var modelData

                        Layout.fillWidth: true
                        implicitHeight: 52
                        interactive: true
                        active: modelData.pinned
                        baseRadius: Theme.shape.medium
                        activeRadius: Theme.shape.medium
                        surfaceColor: modelData.pinned ? Theme.color.secondaryContainer : Theme.color.surfaceContainerLow
                        stateColor: modelData.pinned ? Theme.color.onSecondaryContainer : Theme.color.onSurface

                        onClicked: {
                            ClipboardService.selectItem(modelData.id);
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
                                    text: modelData.preview
                                    color: modelData.pinned ? Theme.color.onSecondaryContainer : Theme.color.onSurface
                                    font.family: Theme.typography.bodySmall.family
                                    font.pixelSize: Theme.typography.bodySmall.size
                                    font.weight: Font.Medium
                                }

                                Text {
                                    text: modelData.time + " • " + modelData.text.length + " chars"
                                    color: modelData.pinned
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
                                contentColorOverride: modelData.pinned ? Theme.color.primary : Theme.color.onSurfaceVariant
                                onClicked: ClipboardService.togglePin(modelData.id)
                            }

                            ExpressiveIconButton {
                                size: 26
                                iconSize: 14
                                sizeSpec: "xs"
                                variant: "standard"
                                icon: "delete"
                                contentColorOverride: Theme.color.onSurfaceVariant
                                onClicked: ClipboardService.removeItem(modelData.id)
                            }
                        }
                    }
                }
            }
        }
    }
}
