import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../common"
import "../../common/components"
import "../../services"

ExpressiveSurface {
    id: root

    readonly property int _btnSize: Math.max(22, Theme.spacing.pillHeight - 6)

    clip: true

    implicitHeight: Theme.spacing.pillHeight
    implicitWidth: visible ? (btnRow.implicitWidth + Theme.spacing.xs * 2 + 2) : 0

    baseRadius: Theme.shape.full
    surfaceColor: Theme.color.surfaceContainerLow
    outlineColor: Theme.withAlpha(Theme.color.outlineVariant, 0.45)
    outlineWidth: 1

    Behavior on implicitWidth {
        SpatialSpring { speed: "fast" }
    }

    RowLayout {
        id: btnRow
        anchors.centerIn: parent
        spacing: 2

        // Do Not Disturb quick toggle
        ExpressiveIconButton {
            Layout.alignment: Qt.AlignVCenter
            size: root._btnSize
            iconSize: 16
            sizeSpec: "xs"
            variant: NotificationService.dnd ? "tonal" : "standard"
            icon: NotificationService.dnd ? "do_not_disturb_on" : "notifications"
            active: NotificationService.dnd
            contentColorOverride: NotificationService.dnd ? Theme.color.tertiary : Theme.color.onSurfaceVariant
            onClicked: NotificationService.toggleDnd()
        }

        // Light / Dark Mode quick toggle
        ExpressiveIconButton {
            Layout.alignment: Qt.AlignVCenter
            size: root._btnSize
            iconSize: 16
            sizeSpec: "xs"
            variant: Theme.mode === "light" ? "tonal" : "standard"
            icon: Theme.mode === "dark" ? "dark_mode" : "light_mode"
            active: Theme.mode === "light"
            onClicked: ConfigService.setSetting("themeMode", Theme.mode === "dark" ? "light" : "dark")
        }

        // Shell Settings quick button
        ExpressiveIconButton {
            Layout.alignment: Qt.AlignVCenter
            size: root._btnSize
            iconSize: 16
            sizeSpec: "xs"
            variant: ShellState.settingsOpen ? "tonal" : "standard"
            icon: "tune"
            active: ShellState.settingsOpen
            onClicked: {
                ShellState.closeAllPopups();
                ShellState.toggleSettings();
            }
        }

        // Power & Session Submenu trigger
        ExpressiveIconButton {
            id: powerBtn
            readonly property bool menuOpen: ShellState.activeBarMenu === "power"
                && (!ShellState.activeMenuScreen || !QsWindow.window || ShellState.activeMenuScreen === QsWindow.window.screen)

            function _syncAnchor() {
                if (powerBtn.menuOpen)
                    ShellState.powerBtnCenterX = powerBtn.mapToItem(null, powerBtn.width / 2, 0).x;
            }
            onXChanged: _syncAnchor()
            onWidthChanged: _syncAnchor()

            Layout.alignment: Qt.AlignVCenter
            size: root._btnSize
            iconSize: 16
            sizeSpec: "xs"
            variant: powerBtn.menuOpen ? "filled" : "standard"
            icon: "power_settings_new"
            active: powerBtn.menuOpen
            contentColorOverride: powerBtn.menuOpen ? Theme.color.onPrimary : Theme.color.error
            onClicked: {
                const pos = powerBtn.mapToItem(null, powerBtn.width / 2, 0);
                ShellState.toggleBarMenu("power", pos.x, QsWindow.window ? QsWindow.window.screen : null);
            }
        }
    }

    function _syncAnchor() {
        powerBtn._syncAnchor();
    }
}
