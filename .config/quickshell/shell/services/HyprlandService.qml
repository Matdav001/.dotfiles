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
    property bool _hasActiveWindow: Hyprland.activeToplevel !== null

    readonly property var activeToplevel: {
        const tl = Hyprland.activeToplevel;
        if (!tl)
            return null;
        const ipc = tl.lastIpcObject || {};
        const isPinned = Boolean(ipc.pinned);
        if (!isPinned && !root._hasActiveWindow)
            return null;
        const fw = Hyprland.focusedWorkspace;
        const tlWsId = tl.workspace ? tl.workspace.id : (ipc.workspace ? ipc.workspace.id : 0);
        if (!isPinned && fw && tlWsId !== 0 && tlWsId !== fw.id)
            return null;
        return tl;
    }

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

    function _normalizeAddress(address) {
        if (!address)
            return "";
        const raw = String(address).trim();
        if (!/^(0x)?[0-9a-fA-F]+$/.test(raw))
            return "";
        return raw.startsWith("0x") ? raw : ("0x" + raw);
    }

    function switchToWorkspace(wsId) {
        if (!Number.isInteger(wsId) || wsId <= 0 || wsId === root.activeWorkspaceId)
            return;
        if (Hyprland.usingLua)
            Hyprland.dispatch("hl.dsp.focus({ workspace = " + wsId + " })");
        else
            Hyprland.dispatch("workspace " + wsId);
    }

    function switchRelativeWorkspace(delta) {
        if (!delta)
            return;
        const target = delta > 0 ? "e+1" : "e-1";
        if (Hyprland.usingLua)
            Hyprland.dispatch("hl.dsp.focus({ workspace = " + JSON.stringify(target) + " })");
        else
            Hyprland.dispatch("workspace " + target);
    }

    function monitorForScreen(screen) {
        if (!screen)
            return null;
        return Hyprland.monitorFor(screen);
    }

    function focusWindow(address) {
        const addr = root._normalizeAddress(address);
        if (!addr)
            return;
        if (Hyprland.usingLua)
            Hyprland.dispatch("hl.dsp.focus({ window = " + JSON.stringify("address:" + addr) + " })");
        else
            Hyprland.dispatch("focuswindow address:" + addr);
    }

    function closeWindow(address) {
        const addr = root._normalizeAddress(address);
        if (!addr)
            return;
        if (Hyprland.usingLua)
            Hyprland.dispatch("hl.dsp.window.close({ window = " + JSON.stringify("address:" + addr) + " })");
        else
            Hyprland.dispatch("closewindow address:" + addr);
    }

    function exitSession() {
        const cmd = Hyprland.usingLua
            ? "command -v hyprshutdown >/dev/null 2>&1 && exec hyprshutdown || exec hyprctl dispatch 'hl.dsp.exit()'"
            : "command -v hyprshutdown >/dev/null 2>&1 && exec hyprshutdown || exec hyprctl dispatch exit";
        Quickshell.execDetached(["sh", "-c", cmd]);
    }

    function refreshToplevels() {
        Hyprland.refreshToplevels();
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

        function onActiveToplevelChanged() {
            if (Hyprland.activeToplevel)
                root._hasActiveWindow = true;
        }

        function onRawEvent(event) {
            if (!event)
                return;
            if (event.name === "submap") {
                root.currentSubmap = event.data || "";
            } else if (event.name === "activewindowv2") {
                if ((event.data || "").trim() !== "")
                    root._hasActiveWindow = true;
                else if (ShellState.activeBarMenu === "" && !ShellState.launcherOpen)
                    root._hasActiveWindow = false;
            } else if (
                event.name === "activewindow"
                || event.name === "closewindow"
                || event.name === "openwindow"
                || event.name === "movewindow"
                || event.name === "movewindowv2"
                || event.name === "windowtitle"
                || event.name === "windowtitlev2"
            ) {
                toplevelRefreshDebounce.restart();
            }
        }
    }
}
