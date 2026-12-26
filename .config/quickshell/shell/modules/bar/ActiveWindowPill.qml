import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../common"
import "../../common/components"
import "../../services"

ExpressiveSurface {
    id: root

    readonly property bool hasSubmap: HyprlandService.currentSubmap !== ""
    readonly property string windowIcon: HyprlandService.iconForClass(HyprlandService.activeClass)
    readonly property bool menuOpen: ShellState.activeBarMenu === "windows"
        && QsWindow.window !== null && ShellState.activeMenuScreen === QsWindow.window.screen

    function _syncAnchor() {
        if (root.menuOpen)
            ShellState.activeWindowPillCenterX = root.mapToItem(null, root.width / 2, 0).x;
    }

    onWidthChanged: _syncAnchor()

    interactive: true
    active: root.menuOpen
    clip: true

    implicitHeight: Theme.spacing.pillHeight
    implicitWidth: Math.min(360, contentRow.implicitWidth + Theme.spacing.md * 2)

    baseRadius: Theme.shape.full
    activeRadius: Theme.components.button.xs.squareRadius
    pressedRadius: Theme.components.button.xs.pressedRadius
    surfaceColor: root.menuOpen
        ? Theme.color.primaryContainer
        : (root.hasSubmap ? Theme.color.tertiaryContainer : Theme.color.surfaceContainerLow)
    stateColor: root.menuOpen ? Theme.color.onPrimaryContainer : Theme.color.onSurface
    outlineColor: root.menuOpen ? "transparent" : Theme.withAlpha(Theme.color.outlineVariant, 0.45)
    outlineWidth: root.menuOpen ? 0 : 1

    onClicked: {
        const pos = root.mapToItem(null, root.width / 2, 0);
        ShellState.toggleBarMenu("windows", pos.x, QsWindow.window ? QsWindow.window.screen : null);
    }

    Behavior on implicitWidth {
        enabled: root.layoutReady && Theme.motion.enabled
        SpatialSpring { speed: "default" }
    }

    RowLayout {
        id: contentRow
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Theme.spacing.md
        anchors.rightMargin: Theme.spacing.md
        spacing: Theme.spacing.sm

        MaterialSymbol {
            Layout.alignment: Qt.AlignVCenter
            icon: root.hasSubmap ? "keyboard_command_key" : root.windowIcon
            iconSize: 17
            fill: 1.0
            color: root.menuOpen
                ? Theme.color.onPrimaryContainer
                : (root.hasSubmap ? Theme.color.onTertiaryContainer : Theme.color.primary)
        }

        // Submap badge if active
        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            visible: root.hasSubmap
            radius: Theme.shape.small
            color: Theme.color.tertiary
            implicitHeight: 20
            implicitWidth: submapText.implicitWidth + 10

            Text {
                id: submapText
                anchors.centerIn: parent
                text: HyprlandService.currentSubmap.toUpperCase()
                color: Theme.color.onTertiary
                font.family: Theme.typography.labelSmall.family
                font.pixelSize: Theme.typography.labelSmall.size
                font.weight: Font.Bold
            }
        }

        Text {
            Layout.fillWidth: true
            Layout.maximumWidth: 280
            Layout.alignment: Qt.AlignVCenter
            text: HyprlandService.activeTitle
            elide: Text.ElideRight
            maximumLineCount: 1
            verticalAlignment: Text.AlignVCenter
            color: root.menuOpen
                ? Theme.color.onPrimaryContainer
                : (root.hasSubmap ? Theme.color.onTertiaryContainer : Theme.color.onSurface)
            font.family: Theme.typography.labelLarge.family
            font.pixelSize: Theme.typography.labelLarge.size
            font.weight: Theme.typography.labelLarge.weight
        }
    }
}
