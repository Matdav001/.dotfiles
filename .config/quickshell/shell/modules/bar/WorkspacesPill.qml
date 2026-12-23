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
    readonly property int _maxOccupiedWsId: {
        const model = HyprlandService.workspaces;
        if (!model || !model.values)
            return 0;
        const list = model.values;
        let maxId = 0;
        for (let i = 0; i < list.length; ++i) {
            if (list[i] && list[i].id > maxId)
                maxId = list[i].id;
        }
        return maxId;
    }
    readonly property int _slotCount: Math.max(root.workspaceCount, root.currentWsId, root._maxOccupiedWsId)
    readonly property real _contentWidth: root._slotCount * root._dotSize
        + (root._activeWidth - root._dotSize)
        + Math.max(0, root._slotCount - 1) * root._slotSpacing

    // Helper to check if a workspace ID currently exists in Hyprland.workspaces
    function isWorkspaceOccupied(wsId) {
        const model = HyprlandService.workspaces;
        if (!model || !model.values)
            return false;
        const list = model.values;
        for (let i = 0; i < list.length; ++i) {
            if (list[i] && list[i].id === wsId)
                return true;
        }
        return false;
    }

    implicitHeight: Theme.spacing.pillHeight
    implicitWidth: root._contentWidth + Theme.spacing.md * 2
    clip: true
    baseRadius: Theme.shape.full
    surfaceColor: Theme.color.surfaceContainerLow
    outlineColor: Theme.withAlpha(Theme.color.outlineVariant, 0.45)
    outlineWidth: 1
    interactive: false

    Behavior on implicitWidth {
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
            model: root._slotCount

            delegate: Item {
                id: wsDelegate
                required property int index
                readonly property int wsId: index + 1
                readonly property bool isActive: root.currentWsId === wsId
                readonly property bool isOccupied: root.isWorkspaceOccupied(wsId)

                height: root._activeHeight
                width: isActive ? root._activeWidth : root._dotSize
                scale: pillMouse.pressed ? 0.9 : 1.0

                Behavior on width {
                    SpatialSpring { speed: "fast" }
                }

                Behavior on scale {
                    SpatialSpring { speed: "fast" }
                }

                Rectangle {
                    id: pillRect
                    anchors.centerIn: parent
                    width: parent.width
                    height: wsDelegate.isActive ? root._activeHeight : root._dotSize
                    radius: height / 2

                    Behavior on height {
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
