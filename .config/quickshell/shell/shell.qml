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

        onDesiredActiveChanged: {
            if (desiredActive) {
                loader._unloadTimer.stop();
                _keepAlive = true;
            } else if (unloadDelayMs > 0) {
                loader._unloadTimer.restart();
            } else {
                _keepAlive = false;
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
    LazyLoader {
        active: NotificationService.popupModel.count > 0 && !ShellState.controlCenterOpen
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

        function toggleControlCenter() {
            ShellState.toggleControlCenter();
        }

        function toggleLauncher() {
            ShellState.toggleLauncher();
        }

        function toggleClipboard() {
            ShellState.toggleBarMenu("clipboard", -1, null);
        }

        function toggleTools() {
            ShellState.toggleBarMenu("tools", -1, null);
        }

        function toggleWindowSwitcher() {
            ShellState.toggleBarMenu("windows", -1, null);
        }

        function toggleSettings() {
            ShellState.toggleSettings();
        }

        function volumeUp() {
            AudioService.adjustVolume(0.05, true);
        }

        function volumeDown() {
            AudioService.adjustVolume(-0.05, true);
        }

        function volumeMute() {
            AudioService.toggleMute(true);
        }

        function brightnessUp() {
            BrightnessService.adjustBrightness(0.05, true);
        }

        function brightnessDown() {
            BrightnessService.adjustBrightness(-0.05, true);
        }

        function toggleDnd() {
            NotificationService.toggleDnd();
        }

        function toggleThemeMode() {
            ConfigService.setSetting("themeMode", Theme.mode === "dark" ? "light" : "dark");
        }
    }
}
