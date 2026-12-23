pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

Singleton {
    id: root

    // Expose underlying Quickshell.Hyprland models & pointers
    readonly property var workspaces: Hyprland.workspaces
    readonly property var monitors: Hyprland.monitors
    readonly property var toplevels: Hyprland.toplevels
    readonly property var focusedWorkspace: Hyprland.focusedWorkspace
    readonly property var focusedMonitor: Hyprland.focusedMonitor
    readonly property var activeToplevel: Hyprland.activeToplevel

    readonly property int activeWorkspaceId: focusedWorkspace ? focusedWorkspace.id : 1
    readonly property string activeTitle: {
        if (!activeToplevel)
            return "Desktop";
        return activeToplevel.title || "Desktop";
    }
    readonly property string activeClass: {
        if (!activeToplevel || !activeToplevel.lastIpcObject)
            return "";
        return activeToplevel.lastIpcObject.class || activeToplevel.lastIpcObject.initialClass || "";
    }

    property string currentSubmap: ""
    property string keyboardLayout: "US"

    // Map common window classes to Material Symbols ligatures
    function iconForClass(cls) {
        const lower = (cls || "").toLowerCase();
        if (!lower)
            return "space_dashboard";
        if (lower.includes("kitty") || lower.includes("alacritty") || lower.includes("wezterm") || lower.includes("foot") || lower.includes("ghostty") || lower.includes("term"))
            return "terminal";
        if (lower.includes("firefox") || lower.includes("zen") || lower.includes("chrom") || lower.includes("brave") || lower.includes("browser"))
            return "language";
        if (lower.includes("code") || lower.includes("zed") || lower.includes("nvim") || lower.includes("neovide") || lower.includes("jetbrains"))
            return "code";
        if (lower.includes("discord") || lower.includes("vesktop") || lower.includes("telegram") || lower.includes("signal") || lower.includes("slack"))
            return "forum";
        if (lower.includes("spotify") || lower.includes("music") || lower.includes("amberol") || lower.includes("mpv") || lower.includes("vlc"))
            return "headphones";
        if (lower.includes("nautilus") || lower.includes("dolphin") || lower.includes("thunar") || lower.includes("nemo") || lower.includes("files"))
            return "folder_open";
        if (lower.includes("steam") || lower.includes("lutris") || lower.includes("heroic") || lower.includes("prism"))
            return "sports_esports";
        if (lower.includes("obs") || lower.includes("kdenlive") || lower.includes("gimp") || lower.includes("blender") || lower.includes("inkscape"))
            return "palette";
        return "web_asset";
    }

    function switchToWorkspace(wsId) {
        if (wsId > 0 && wsId !== root.activeWorkspaceId)
            Hyprland.dispatch("hl.dsp.focus({ workspace = " + wsId + " })");
    }

    function switchRelativeWorkspace(delta) {
        const target = delta > 0 ? '"e+1"' : '"e-1"';
        Hyprland.dispatch("hl.dsp.focus({ workspace = " + target + " })");
    }

    function monitorForScreen(screen) {
        return Hyprland.monitorFor(screen);
    }

    function focusWindow(address) {
        if (!address)
            return;
        const addr = String(address).startsWith("0x") ? String(address) : ("0x" + address);
        Hyprland.dispatch("hl.dsp.focus({ window = " + JSON.stringify("address:" + addr) + " })");
    }

    function closeWindow(address) {
        if (!address)
            return;
        const addr = String(address).startsWith("0x") ? String(address) : ("0x" + address);
        Hyprland.dispatch("hl.dsp.window.close({ window = " + JSON.stringify("address:" + addr) + " })");
    }

    Component.onCompleted: Hyprland.refreshToplevels()

    Timer {
        id: toplevelRefreshDebounce
        interval: 50
        repeat: false
        onTriggered: Hyprland.refreshToplevels()
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (!event)
                return;
            if (event.name === "submap") {
                root.currentSubmap = event.data || "";
            } else if (event.name === "activelayout") {
                const parts = (event.data || "").split(",");
                if (parts.length >= 2) {
                    const layoutName = parts[parts.length - 1].trim();
                    root.keyboardLayout = layoutName.substring(0, 2).toUpperCase();
                }
            } else if (event.name === "activewindow" || event.name === "closewindow" || event.name === "openwindow") {
                toplevelRefreshDebounce.restart();
            }
        }
    }
}
