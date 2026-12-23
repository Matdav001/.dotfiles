import QtQuick
import Quickshell
import "../../common"
import "../../common/components"
import "../../services"

ExpressiveSurface {
    id: root

    active: ShellState.launcherOpen
        && (!ShellState.activeLauncherScreen || !QsWindow.window || ShellState.activeLauncherScreen === QsWindow.window.screen)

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
        ShellState.toggleLauncher(QsWindow.window ? QsWindow.window.screen : null);
    }

    MaterialSymbol {
        anchors.centerIn: parent
        icon: "apps"
        iconSize: 16
        color: root.active ? Theme.color.onPrimary : Theme.color.primary
    }
}
