import QtQuick
import QtQuick.Layouts
import "../../../common"
import "../../../common/components"
import "../../../services"

Item {
    id: root

    property bool isOpen: true
    readonly property int popupWidth: 360
    readonly property string anchorSection: ConfigService.moduleSection("activeWindow") || "left"
    readonly property real anchorX: ShellState.activeWindowPillCenterX

    implicitHeight: winCol.implicitHeight + Theme.spacing.md * 2

    property string searchQuery: ""

    onIsOpenChanged: {
        if (!isOpen) {
            root.searchQuery = "";
            winSearch.text = "";
        }
    }

    readonly property var windowList: {
        const raw = (HyprlandService.toplevels && HyprlandService.toplevels.values)
            ? HyprlandService.toplevels.values
            : [];
        const q = root.searchQuery.trim().toLowerCase();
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
        out.sort((a, b) => (a.wsId - b.wsId) || (b.isActive - a.isActive));
        return out;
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
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 34
            radius: Theme.shape.full
            color: Theme.color.surfaceContainerLow
            border.width: winSearch.activeFocus ? 2 : 1
            border.color: winSearch.activeFocus ? Theme.color.primary : Theme.withAlpha(Theme.color.outlineVariant, 0.45)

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
                        visible: winSearch.text.length === 0
                        text: "Filter open windows..."
                        color: Theme.withAlpha(Theme.color.onSurfaceVariant, 0.65)
                        font.family: Theme.typography.bodySmall.family
                        font.pixelSize: Theme.typography.bodySmall.size
                    }

                    TextInput {
                        id: winSearch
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
            visible: root.windowList.length === 0
            Layout.fillWidth: true
            implicitHeight: 64
            baseRadius: Theme.shape.large
            surfaceColor: Theme.color.surfaceContainerLow

            Text {
                anchors.centerIn: parent
                text: "No open windows"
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
                        required property var modelData

                        Layout.fillWidth: true
                        implicitHeight: 46
                        interactive: true
                        active: modelData.isActive
                        baseRadius: Theme.shape.medium
                        activeRadius: Theme.shape.medium
                        surfaceColor: modelData.isActive ? Theme.color.secondaryContainer : Theme.color.surfaceContainerLow
                        stateColor: modelData.isActive ? Theme.color.onSecondaryContainer : Theme.color.onSurface

                        onClicked: {
                            HyprlandService.focusWindow(modelData.address);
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
                                color: modelData.isActive ? Theme.color.primary : Theme.color.surfaceContainerHigh

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.wsId > 0 ? String(modelData.wsId) : "•"
                                    color: modelData.isActive ? Theme.color.onPrimary : Theme.color.onSurfaceVariant
                                    font.family: Theme.typography.labelSmall.family
                                    font.pixelSize: Theme.typography.labelSmall.size
                                    font.weight: Font.Bold
                                    font.features: Theme.typography.tabularNums
                                }
                            }

                            MaterialSymbol {
                                icon: HyprlandService.iconForClass(modelData.cls)
                                iconSize: 16
                                fill: modelData.isActive ? 1.0 : 0.0
                                color: modelData.isActive ? Theme.color.onSecondaryContainer : Theme.color.primary
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                spacing: 1

                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                    text: modelData.title
                                    color: modelData.isActive ? Theme.color.onSecondaryContainer : Theme.color.onSurface
                                    font.family: Theme.typography.labelLarge.family
                                    font.pixelSize: Theme.typography.labelLarge.size
                                    font.weight: modelData.isActive ? Font.Bold : Font.Medium
                                }

                                Text {
                                    visible: modelData.cls !== ""
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                    text: modelData.cls
                                    color: modelData.isActive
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
                                contentColorOverride: modelData.isActive ? Theme.color.onSecondaryContainer : Theme.color.onSurfaceVariant
                                onClicked: HyprlandService.closeWindow(modelData.address)
                            }
                        }
                    }
                }
            }
        }
    }
}
