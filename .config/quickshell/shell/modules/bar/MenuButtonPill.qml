import QtQuick
import Quickshell
import "../../common"
import "../../common/components"
import "../../services"

ExpressiveSurface {
    id: root

    active: ShellState.controlCenterOpen
        && (!ShellState.activeControlCenterScreen || !QsWindow.window || ShellState.activeControlCenterScreen === QsWindow.window.screen)

    function _syncAnchor() {
        if (root.active)
            ShellState.statusPillCenterX = root.mapToItem(null, root.width / 2, 0).x;
    }

    onXChanged: _syncAnchor()
    onWidthChanged: _syncAnchor()

    interactive: true
    clip: true

    implicitHeight: Theme.spacing.pillHeight
    implicitWidth: Theme.spacing.pillHeight

    baseRadius: Theme.shape.full
    activeRadius: Theme.components.button.xs.squareRadius
    pressedRadius: Theme.components.button.xs.pressedRadius

    surfaceColor: root.active ? Theme.color.primary : Theme.color.surfaceContainerLow
    stateColor: root.active ? Theme.color.onPrimary : Theme.color.onSurface
    outlineColor: root.active ? "transparent" : Theme.withAlpha(Theme.color.outlineVariant, 0.45)
    outlineWidth: root.active ? 0 : 1

    onClicked: {
        const pos = root.mapToItem(null, root.width / 2, 0);
        ShellState.toggleControlCenter(pos.x, QsWindow.window ? QsWindow.window.screen : null);
    }

    MaterialSymbol {
        anchors.centerIn: parent
        icon: "arch"
        iconSize: 16
        color: root.active ? Theme.color.onPrimary : Theme.color.primary
    }

    // Unread notification badge dot (controlled by ConfigService.showUnreadBadge)
    Rectangle {
        visible: ConfigService.showUnreadBadge && NotificationService.unreadCount > 0 && !root.active
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 4
        anchors.rightMargin: 4
        width: 7
        height: 7
        radius: 3.5
        color: NotificationService.dnd ? Theme.color.tertiary : Theme.color.error
        border.width: 1
        border.color: Theme.color.surfaceContainerLow
    }
}
