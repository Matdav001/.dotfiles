//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import "common"
import "services"
import "modules/bar"
import "modules/osd"
import "modules/notifications"
import "modules/settings"
import "modules/launcher"

ShellRoot {
    id: root

    // Helper that activates immediately on demand and unloads after exit animation settles
    component DeferredLazyLoader: LazyLoader {
        id: loader
        required property bool desiredActive
        property int unloadDelayMs: Theme.motion.enabled ? 320 : 0
        property bool _keepAlive: false

        active: loader.desiredActive || loader._keepAlive

        Component.onCompleted: {
            if (loader.desiredActive)
                loader._keepAlive = true;
        }

        onDesiredActiveChanged: {
            if (loader.desiredActive) {
                loader._unloadTimer.stop();
                loader._keepAlive = true;
            } else if (loader.unloadDelayMs > 0) {
                loader._keepAlive = true;
                loader._unloadTimer.restart();
            } else {
                loader._keepAlive = false;
            }
        }

        property Timer _unloadTimer: Timer {
            interval: loader.unloadDelayMs
            repeat: false
            onTriggered: loader._keepAlive = false
        }
    }

    // Multi-monitor TopBar using Quickshell Variants
    Variants {
        model: Quickshell.screens

        TopBar {}
    }

    // Lazy-loaded Top Bar Submenus (Control Center, Media, Calendar, Power, Network, Bluetooth, Audio, Battery, Sysinfo, Windows, Clipboard, Tools)
    DeferredLazyLoader {
        desiredActive: ShellState.activeBarMenu !== ""
        component: BarPopups {}
    }

    // Lazy-loaded Rofi-style Application Launcher Overlay
    DeferredLazyLoader {
        desiredActive: ShellState.launcherOpen
        component: AppLauncher {}
    }

    // Lazy-loaded Expressive Volume / Brightness OSD Overlay
    DeferredLazyLoader {
        desiredActive: ShellState.osdVisible
        component: OsdOverlay {}
    }

    // Lazy-loaded Stacked Toast Notification Popups
    DeferredLazyLoader {
        desiredActive: NotificationService.popupModel.count > 0 && !ShellState.controlCenterOpen
        unloadDelayMs: Theme.motion.enabled ? 240 : 0
        component: NotificationPopup {}
    }

    // Lazy-loaded Shell Settings Window
    LazyLoader {
        active: ShellState.settingsOpen
        component: SettingsWindow {}
    }

    // IPC endpoints for Hyprland keybindings (`qs -c shell ipc call shell ...`)
    IpcHandler {
        target: "shell"

        function toggleControlCenter(): void {
            ShellState.toggleControlCenter();
        }

        function toggleLauncher(): void {
            ShellState.toggleLauncher();
        }

        function toggleClipboard(): void {
            ShellState.toggleBarMenu("clipboard", -1, null);
        }

        function toggleTools(): void {
            ShellState.toggleBarMenu("tools", -1, null);
        }

        function toggleWindowSwitcher(): void {
            ShellState.toggleBarMenu("windows", -1, null);
        }

        function toggleSettings(): void {
            ShellState.toggleSettings();
        }

        function volumeUp(): void {
            AudioService.adjustVolume(0.05, true);
        }

        function volumeDown(): void {
            AudioService.adjustVolume(-0.05, true);
        }

        function volumeMute(): void {
            AudioService.toggleMute(true);
        }

        function brightnessUp(): void {
            BrightnessService.adjustBrightness(0.05, true);
        }

        function brightnessDown(): void {
            BrightnessService.adjustBrightness(-0.05, true);
        }

        function toggleDnd(): void {
            NotificationService.toggleDnd();
        }

        function toggleThemeMode(): void {
            ConfigService.setSetting("themeMode", Theme.mode === "dark" ? "light" : "dark");
        }
    }
}
