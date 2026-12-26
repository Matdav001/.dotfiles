import QtQuick
import QtQuick.Layouts
import "../../../common"
import "../../../common/components"
import "../../../services"
import "."

Item {
    id: root

    property bool isOpen: false
    readonly property int popupWidth: 360
    readonly property string anchorSection: ConfigService.moduleSection("activeWindow") || "left"
    readonly property real anchorX: ShellState.activeWindowPillCenterX

    implicitHeight: winCol.implicitHeight + Theme.spacing.md * 2

    property int selectedIndex: 0

    onIsOpenChanged: {
        if (root.isOpen) {
            HyprlandService.refreshToplevels();
            root.selectedIndex = 0;
            Qt.callLater(() => { if (root.isOpen && winSearch) winSearch.forceInputFocus(); });
        } else {
            winSearch.clear();
            root.selectedIndex = 0;
        }
    }

    readonly property var windowList: {
        const raw = (HyprlandService.toplevels && HyprlandService.toplevels.values)
            ? HyprlandService.toplevels.values
            : [];
        const q = winSearch.text.trim().toLowerCase();
        const out = [];
        for (let i = 0; i < raw.length; ++i) {
            const tl = raw[i];
            if (!tl)
                continue;
            const ipc = tl.lastIpcObject || {};
            const title = tl.title || ipc.title || "Untitled";
            const cls = ipc.class || ipc.initialClass || "";
            const wsId = (tl.workspace && tl.workspace.id) ? tl.workspace.id : (ipc.workspace ? ipc.workspace.id : 0);
            const addr = tl.address || ipc.address || "";
            const isActive = HyprlandService.activeToplevel === tl;
            if (q && title.toLowerCase().indexOf(q) === -1 && cls.toLowerCase().indexOf(q) === -1)
                continue;
            out.push({
                address: addr,
                title: title,
                cls: cls,
                wsId: wsId,
                isActive: isActive
            });
        }
        out.sort((a, b) => {
            const wa = a.wsId > 0 ? a.wsId : 99999;
            const wb = b.wsId > 0 ? b.wsId : 99999;
            return (wa - wb) || (b.isActive - a.isActive);
        });
        return out;
    }

    onWindowListChanged: {
        if (root.selectedIndex >= root.windowList.length)
            root.selectedIndex = Math.max(0, root.windowList.length - 1);
    }

    function activateSelected() {
        if (root.windowList.length === 0)
            return;
        const idx = Math.max(0, Math.min(root.windowList.length - 1, root.selectedIndex));
        HyprlandService.focusWindow(root.windowList[idx].address);
        ShellState.closeAllPopups();
    }

    ColumnLayout {
        id: winCol
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Theme.spacing.md
        spacing: Theme.spacing.sm

        // Header
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.spacing.xs
            spacing: Theme.spacing.sm

            MaterialSymbol {
                icon: "layers"
                iconSize: 18
                fill: 1.0
                color: Theme.color.primary
            }

            Text {
                Layout.fillWidth: true
                text: "Open Windows (" + root.windowList.length + ")"
                color: Theme.color.onSurface
                font.family: Theme.typography.titleSmall.family
                font.pixelSize: Theme.typography.titleSmall.size
                font.weight: Font.Bold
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

        // Search input
        PopupSearchField {
            id: winSearch
            placeholderText: "Filter open windows..."
            onAccepted: root.activateSelected()
            onMoveUp: {
                if (root.windowList.length > 0)
                    root.selectedIndex = Math.max(0, root.selectedIndex - 1);
            }
            onMoveDown: {
                if (root.windowList.length > 0)
                    root.selectedIndex = Math.min(root.windowList.length - 1, root.selectedIndex + 1);
            }
        }

        // Empty state
        ExpressiveSurface {
            visible: root.windowList.length === 0
            Layout.fillWidth: true
            implicitHeight: 64
            baseRadius: Theme.shape.large
            surfaceColor: Theme.color.surfaceContainerLow

            Text {
                anchors.centerIn: parent
                text: winSearch.text.trim() !== "" ? "No matching windows" : "No open windows"
                color: Theme.color.onSurfaceVariant
                font.family: Theme.typography.bodySmall.family
                font.pixelSize: Theme.typography.bodySmall.size
            }
        }

        // Window list
        Flickable {
            visible: root.windowList.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(300, winListCol.implicitHeight)
            contentWidth: width
            contentHeight: winListCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.DragOverBounds

            ColumnLayout {
                id: winListCol
                width: parent.width
                spacing: Theme.spacing.xs

                Repeater {
                    model: root.windowList

                    delegate: ExpressiveSurface {
                        id: winRow
                        required property var modelData
                        required property int index

                        Layout.fillWidth: true
                        implicitHeight: 46
                        interactive: true
                        active: winRow.modelData.isActive
                        baseRadius: Theme.shape.medium
                        activeRadius: Theme.shape.medium
                        surfaceColor: winRow.modelData.isActive
                            ? Theme.color.secondaryContainer
                            : (winRow.index === root.selectedIndex ? Theme.color.surfaceContainerHigh : Theme.color.surfaceContainerLow)
                        stateColor: winRow.modelData.isActive ? Theme.color.onSecondaryContainer : Theme.color.onSurface

                        onClicked: {
                            HyprlandService.focusWindow(winRow.modelData.address);
                            ShellState.closeAllPopups();
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theme.spacing.sm
                            anchors.rightMargin: Theme.spacing.xs
                            spacing: Theme.spacing.sm

                            // Workspace badge
                            Rectangle {
                                implicitWidth: 24
                                implicitHeight: 24
                                radius: Theme.shape.small
                                color: winRow.modelData.isActive ? Theme.color.primary : Theme.color.surfaceContainerHigh

                                Text {
                                    anchors.centerIn: parent
                                    text: winRow.modelData.wsId > 0 ? String(winRow.modelData.wsId) : "•"
                                    color: winRow.modelData.isActive ? Theme.color.onPrimary : Theme.color.onSurfaceVariant
                                    font.family: Theme.typography.labelSmall.family
                                    font.pixelSize: Theme.typography.labelSmall.size
                                    font.weight: Font.Bold
                                    font.features: Theme.typography.tabularNums
                                }
                            }

                            MaterialSymbol {
                                icon: HyprlandService.iconForClass(winRow.modelData.cls)
                                iconSize: 16
                                fill: winRow.modelData.isActive ? 1.0 : 0.0
                                color: winRow.modelData.isActive ? Theme.color.onSecondaryContainer : Theme.color.primary
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                spacing: 1

                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                    text: winRow.modelData.title
                                    color: winRow.modelData.isActive ? Theme.color.onSecondaryContainer : Theme.color.onSurface
                                    font.family: Theme.typography.labelLarge.family
                                    font.pixelSize: Theme.typography.labelLarge.size
                                    font.weight: winRow.modelData.isActive ? Font.Bold : Font.Medium
                                }

                                Text {
                                    visible: winRow.modelData.cls !== ""
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                    text: winRow.modelData.cls
                                    color: winRow.modelData.isActive
                                        ? Theme.withAlpha(Theme.color.onSecondaryContainer, 0.75)
                                        : Theme.color.onSurfaceVariant
                                    font.family: Theme.typography.labelSmall.family
                                    font.pixelSize: Theme.typography.labelSmall.size
                                }
                            }

                            ExpressiveIconButton {
                                size: 24
                                iconSize: 14
                                sizeSpec: "xs"
                                variant: "standard"
                                icon: "close"
                                contentColorOverride: winRow.modelData.isActive ? Theme.color.onSecondaryContainer : "transparent"
                                onClicked: HyprlandService.closeWindow(winRow.modelData.address)
                            }
                        }
                    }
                }
            }
        }
    }
}
