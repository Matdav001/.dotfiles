import QtQuick
import "../../common"
import "../../common/components"
import "../../services"

ExpressiveSurface {
    id: root

    property var screen: null
    property int workspaceCount: ConfigService.workspaceCount

    readonly property int _dotSize: 10
    readonly property int _slotSpacing: 6
    readonly property int _activeWidth: _dotSize * 2 + _slotSpacing
    readonly property int _activeHeight: 20

    readonly property var hyprMonitor: HyprlandService.monitorForScreen(root.screen)
    readonly property int currentWsId: (hyprMonitor && hyprMonitor.activeWorkspace)
        ? hyprMonitor.activeWorkspace.id
        : HyprlandService.activeWorkspaceId

    readonly property var _occupiedMap: {
        const map = {};
        const model = HyprlandService.workspaces;
        if (!model || !model.values)
            return map;
        const list = model.values;
        for (let i = 0; i < list.length; ++i) {
            if (list[i] && list[i].id > 0)
                map[list[i].id] = true;
        }
        return map;
    }

    readonly property var _workspaceIds: {
        const seen = {};
        const ids = [];
        const baseCount = Math.max(1, Math.min(16, root.workspaceCount));
        for (let i = 1; i <= baseCount; ++i) {
            seen[i] = true;
            ids.push(i);
        }
        const occ = root._occupiedMap;
        for (const k in occ) {
            const id = parseInt(k, 10);
            if (Number.isInteger(id) && id > 0 && !seen[id]) {
                seen[id] = true;
                ids.push(id);
            }
        }
        if (root.currentWsId > 0 && !seen[root.currentWsId])
            ids.push(root.currentWsId);
        ids.sort((a, b) => a - b);
        return ids.slice(0, 16);
    }

    readonly property bool _hasActiveSlot: root._workspaceIds.indexOf(root.currentWsId) !== -1
    readonly property real _contentWidth: root._workspaceIds.length * root._dotSize
        + (root._hasActiveSlot ? (root._activeWidth - root._dotSize) : 0)
        + Math.max(0, root._workspaceIds.length - 1) * root._slotSpacing

    implicitHeight: Theme.spacing.pillHeight
    implicitWidth: root._contentWidth + Theme.spacing.md * 2
    clip: true
    baseRadius: Theme.shape.full
    surfaceColor: Theme.color.surfaceContainerLow
    outlineColor: Theme.withAlpha(Theme.color.outlineVariant, 0.45)
    outlineWidth: 1
    interactive: false

    Behavior on implicitWidth {
        enabled: root.layoutReady && Theme.motion.enabled
        SpatialSpring { speed: "fast" }
    }

    WheelHandler {
        onWheel: event => {
            if (event.angleDelta.y > 0)
                HyprlandService.switchRelativeWorkspace(-1);
            else if (event.angleDelta.y < 0)
                HyprlandService.switchRelativeWorkspace(1);
            event.accepted = true;
        }
    }

    Row {
        id: wsRow
        anchors.left: parent.left
        anchors.leftMargin: Theme.spacing.md
        anchors.verticalCenter: parent.verticalCenter
        spacing: root._slotSpacing

        Repeater {
            model: root._workspaceIds

            delegate: Item {
                id: wsDelegate
                required property int modelData
                readonly property int wsId: modelData
                readonly property bool isActive: root.currentWsId === wsId
                readonly property bool isOccupied: Boolean(root._occupiedMap[wsId])

                height: root._activeHeight
                width: isActive ? root._activeWidth : root._dotSize
                scale: pillMouse.pressed ? 0.9 : 1.0

                Behavior on width {
                    enabled: Theme.motion.enabled
                    SpatialSpring { speed: "fast" }
                }

                Behavior on scale {
                    enabled: Theme.motion.enabled
                    SpatialSpring { speed: "fast" }
                }

                Rectangle {
                    id: pillRect
                    anchors.centerIn: parent
                    width: parent.width
                    height: wsDelegate.isActive ? root._activeHeight : root._dotSize
                    radius: height / 2

                    Behavior on height {
                        enabled: Theme.motion.enabled
                        SpatialSpring { speed: "fast" }
                    }

                    color: {
                        if (wsDelegate.isActive)
                            return Theme.color.primary;
                        if (wsDelegate.isOccupied)
                            return Theme.color.secondaryContainer;
                        return Theme.color.surfaceContainerHighest;
                    }

                    Behavior on color {
                        ColorAnim { speed: "short" }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: opacity > 0.01
                        opacity: wsDelegate.isActive ? 1.0 : 0.0
                        text: wsDelegate.wsId.toString()
                        color: Theme.color.onPrimary
                        font.family: Theme.typography.labelSmall.family
                        font.pixelSize: Theme.typography.labelSmall.size
                        font.weight: Font.Bold
                        font.features: Theme.typography.tabularNums

                        Behavior on opacity {
                            enabled: Theme.motion.enabled
                            EffectsSpring { speed: "fast" }
                        }
                    }
                }

                MouseArea {
                    id: pillMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: HyprlandService.switchToWorkspace(wsDelegate.wsId)
                }
            }
        }
    }
}
