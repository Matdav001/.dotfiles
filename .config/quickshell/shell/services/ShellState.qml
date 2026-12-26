pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import "../common"

Singleton {
    id: root

    // Popup visibility states
    readonly property bool controlCenterOpen: root.activeBarMenu === "controlcenter"
    property bool launcherOpen: false
    property bool settingsOpen: false
    property string activeBarMenu: "" // "" | "controlcenter" | "media" | "calendar" | "power" | "network" | "bluetooth" | "audio" | "battery" | "sysinfo" | "windows" | "clipboard" | "tools" | "traymenu"
    property var activeTrayItem: null
    property real mediaPillCenterX: -1
    property real clockPillCenterX: -1
    property real powerBtnCenterX: -1
    property real menuButtonCenterX: -1
    property real activeWindowPillCenterX: -1
    property real barMenuAnchorX: -1
    property ShellScreen activeMenuScreen: null
    property ShellScreen activeLauncherScreen: null
    readonly property ShellScreen activeControlCenterScreen: root.controlCenterOpen ? root.activeMenuScreen : null

    // Remember the most recently active MPRIS player so pausing doesn't fall back to list[0]
    property MprisPlayer lastActivePlayer: null
    property string lastActiveIdentity: ""

    function _isIgnoredPlayer(p) {
        return !p || (p.dbusName && p.dbusName.indexOf("playerctld") !== -1);
    }

    function _resolveScreen(screen) {
        if (screen)
            return screen;
        const mon = HyprlandService.focusedMonitor;
        if (mon && mon.name) {
            for (let i = 0; i < Quickshell.screens.length; ++i) {
                if (Quickshell.screens[i] && Quickshell.screens[i].name === mon.name)
                    return Quickshell.screens[i];
            }
        }
        return Quickshell.screens.length > 0 ? Quickshell.screens[0] : null;
    }

    function selectMediaPlayer(player) {
        if (!player)
            return;
        root.lastActivePlayer = player;
        if (player.identity)
            root.lastActiveIdentity = player.identity;
    }

    Instantiator {
        model: Mpris.players
        delegate: QtObject {
            id: playerWatcher
            required property MprisPlayer modelData
            function _markActive() {
                if (!playerWatcher.modelData || !playerWatcher.modelData.isPlaying)
                    return;
                if (root._isIgnoredPlayer(playerWatcher.modelData))
                    return;
                root.selectMediaPlayer(playerWatcher.modelData);
            }
            property Connections _conn: Connections {
                target: playerWatcher.modelData
                function onIsPlayingChanged() { playerWatcher._markActive(); }
            }
            Component.onCompleted: playerWatcher._markActive()
        }
    }

    readonly property var mediaPlayers: {
        const list = Mpris.players ? Mpris.players.values : null;
        if (!list || list.length === 0)
            return [];
        const out = [];
        for (let i = 0; i < list.length; ++i) {
            const p = list[i];
            if (root._isIgnoredPlayer(p))
                continue;
            out.push(p);
        }
        return out;
    }

    readonly property MprisPlayer activeMediaPlayer: {
        const list = root.mediaPlayers;
        if (!list || list.length === 0)
            return null;
        // 1. Prefer lastActivePlayer if it is currently playing
        if (root.lastActivePlayer) {
            for (let i = 0; i < list.length; ++i) {
                if (list[i] === root.lastActivePlayer && list[i].isPlaying)
                    return list[i];
            }
        }
        // 2. Otherwise prefer any currently playing player
        for (let i = 0; i < list.length; ++i) {
            if (list[i] && list[i].isPlaying)
                return list[i];
        }
        // 3. Fall back to lastActivePlayer (even if paused)
        if (root.lastActivePlayer) {
            for (let i = 0; i < list.length; ++i) {
                if (list[i] === root.lastActivePlayer)
                    return list[i];
            }
        }
        // 4. Fall back to lastActiveIdentity match
        if (root.lastActiveIdentity !== "") {
            for (let i = 0; i < list.length; ++i) {
                if (list[i] && list[i].identity === root.lastActiveIdentity)
                    return list[i];
            }
        }
        // 5. Default to first available player
        return list[0];
    }

    // OSD overlay state ("volume" | "brightness" | "")
    property string osdType: ""
    property real osdValue: 0.0
    property string osdIcon: "volume_up"
    property string osdLabel: ""
    property bool osdMuted: false
    property bool osdVisible: false

    function toggleLauncher(screen) {
        const targetScreen = root._resolveScreen(screen);
        if (root.launcherOpen && root.activeLauncherScreen === targetScreen) {
            root.launcherOpen = false;
        } else {
            root.activeBarMenu = "";
            root.activeLauncherScreen = targetScreen;
            root.launcherOpen = true;
        }
    }

    function toggleControlCenter(anchorX, screen) {
        root.toggleBarMenu("controlcenter", anchorX, screen);
    }

    function toggleBarMenu(name, anchorX, screen) {
        const targetScreen = root._resolveScreen(screen);
        if (root.activeBarMenu === name && root.activeMenuScreen === targetScreen) {
            root.activeBarMenu = "";
        } else {
            root.launcherOpen = false;
            const x = (typeof anchorX === "number" && anchorX >= 0) ? anchorX : -1;
            if (name === "controlcenter")
                root.menuButtonCenterX = x;
            else if (name === "media")
                root.mediaPillCenterX = x;
            else if (name === "calendar")
                root.clockPillCenterX = x;
            else if (name === "power")
                root.powerBtnCenterX = x;
            else if (name === "windows")
                root.activeWindowPillCenterX = x;
            else
                root.barMenuAnchorX = x;
            root.activeMenuScreen = targetScreen;
            root.activeBarMenu = name;
        }
    }

    function toggleTrayMenu(trayItem, anchorX, screen) {
        const targetScreen = root._resolveScreen(screen);
        if (root.activeBarMenu === "traymenu" && root.activeTrayItem === trayItem && root.activeMenuScreen === targetScreen) {
            root.activeBarMenu = "";
        } else {
            root.launcherOpen = false;
            root.activeTrayItem = trayItem;
            root.barMenuAnchorX = (typeof anchorX === "number" && anchorX >= 0) ? anchorX : -1;
            root.activeMenuScreen = targetScreen;
            root.activeBarMenu = "traymenu";
        }
    }

    function toggleSettings() {
        root.settingsOpen = !root.settingsOpen;
    }

    function closeAllPopups() {
        root.activeBarMenu = "";
        root.launcherOpen = false;
    }

    function showOsd(type, value, icon, label, muted) {
        const num = (typeof value === "number" && Number.isFinite(value)) ? value : 0.0;
        root.osdType = type || "";
        root.osdValue = Math.max(0.0, Math.min(1.0, num));
        root.osdIcon = icon || "info";
        root.osdLabel = label || Math.round(root.osdValue * 100) + "%";
        root.osdMuted = Boolean(muted);
        root.osdVisible = true;
        osdHideTimer.restart();
    }

    function pauseOsdTimer() {
        osdHideTimer.stop();
    }

    function restartOsdTimer() {
        if (root.osdVisible)
            osdHideTimer.restart();
    }

    Timer {
        id: osdHideTimer
        interval: Math.max(300, ConfigService.osdTimeoutMs || 1800)
        repeat: false
        onTriggered: root.osdVisible = false
    }
}
