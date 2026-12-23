import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../common"
import "../../common/components"
import "../../services"

ExpressiveSurface {
    id: root

    property bool showSeconds: ConfigService.clockShowSeconds
    readonly property bool menuOpen: ShellState.activeBarMenu === "calendar"
        && (!ShellState.activeMenuScreen || !QsWindow.window || ShellState.activeMenuScreen === QsWindow.window.screen)

    function _syncAnchor() {
        if (root.menuOpen)
            ShellState.clockPillCenterX = root.mapToItem(null, root.width / 2, 0).x;
    }

    onXChanged: _syncAnchor()
    onWidthChanged: _syncAnchor()

    Connections {
        target: ConfigService
        function onClockShowSecondsChanged() {
            root.showSeconds = ConfigService.clockShowSeconds;
        }
    }

    interactive: true
    active: root.menuOpen || root.showSeconds

    implicitHeight: Theme.spacing.pillHeight
    implicitWidth: clockRow.implicitWidth + Theme.spacing.md * 2

    // XS (32dp) spec from Theme.components.button.xs
    baseRadius: Theme.shape.full
    activeRadius: Theme.components.button.xs.squareRadius
    pressedRadius: Theme.components.button.xs.pressedRadius

    surfaceColor: root.menuOpen
        ? Theme.color.primaryContainer
        : (root.showSeconds ? Theme.color.secondaryContainer : Theme.color.surfaceContainerLow)
    stateColor: root.menuOpen
        ? Theme.color.onPrimaryContainer
        : (root.showSeconds ? Theme.color.onSecondaryContainer : Theme.color.onSurface)
    outlineColor: root.menuOpen ? "transparent" : Theme.withAlpha(Theme.color.outlineVariant, 0.45)
    outlineWidth: root.menuOpen ? 0 : 1

    onClicked: {
        const pos = root.mapToItem(null, root.width / 2, 0);
        ShellState.toggleBarMenu("calendar", pos.x, QsWindow.window ? QsWindow.window.screen : null);
    }
    onRightClicked: root.showSeconds = !root.showSeconds

    Behavior on implicitWidth {
        SpatialSpring { speed: "fast" }
    }

    SystemClock {
        id: sysClock
        precision: root.showSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    RowLayout {
        id: clockRow
        anchors.centerIn: parent
        spacing: Theme.spacing.sm

        MaterialSymbol {
            Layout.alignment: Qt.AlignVCenter
            icon: "schedule"
            iconSize: 16
            fill: 1.0
            color: root.menuOpen
                ? Theme.color.onPrimaryContainer
                : (root.showSeconds ? Theme.color.onSecondaryContainer : Theme.color.primary)
        }

        Text {
            Layout.alignment: Qt.AlignVCenter
            verticalAlignment: Text.AlignVCenter
            text: Qt.formatDateTime(sysClock.date, "ddd, MMM d")
            color: root.menuOpen
                ? Theme.color.onPrimaryContainer
                : (root.showSeconds ? Theme.color.onSecondaryContainer : Theme.color.onSurfaceVariant)
            font.family: Theme.typography.labelMedium.family
            font.pixelSize: Theme.typography.labelMedium.size
            font.weight: Theme.typography.labelMedium.weight
        }

        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 4
            implicitHeight: 4
            radius: 2
            color: root.menuOpen
                ? Theme.withAlpha(Theme.color.onPrimaryContainer, 0.65)
                : (root.showSeconds ? Theme.withAlpha(Theme.color.onSecondaryContainer, 0.65) : Theme.color.outline)
        }

        Text {
            Layout.alignment: Qt.AlignVCenter
            verticalAlignment: Text.AlignVCenter
            text: Qt.formatDateTime(sysClock.date,
                ConfigService.clockUse24Hour
                    ? (root.showSeconds ? "HH:mm:ss" : "HH:mm")
                    : (root.showSeconds ? "hh:mm:ss AP" : "hh:mm AP"))
            color: root.menuOpen
                ? Theme.color.onPrimaryContainer
                : (root.showSeconds ? Theme.color.onSecondaryContainer : Theme.color.onSurface)
            font.family: Theme.typography.labelLarge.family
            font.pixelSize: Theme.typography.labelLarge.size
            font.weight: Font.DemiBold
            font.features: Theme.typography.tabularNums
        }
    }
}
